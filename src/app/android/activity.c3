// NativeActivity front end. Android calls the callbacks on its UI thread; the tuner runs on its
// own thread with an ALooper, and the callbacks hand window, input and lifecycle changes over to it.
module tuner::app::android @feat(ANDROID);
import std::io, std::math, std::thread, tuner;

<* Changes the UI thread hands to the tuner thread, under `lock`. *>
struct Handoff
{
	ANativeActivity* activity;
	Mutex lock;
	ConditionVariable cond;
	ALooper* looper;
	ANativeWindow* window;
	AInputQueue* queue;
	bool window_changed;
	bool queue_changed;
	bool destroy_requested;
	bool done;
	bool resumed;
	bool mic_allowed;
	bool mic_requested;
	float[<4>] insets;
}

Handoff handoff @local;

<* The tuner thread's copy of the handoff state. *>
struct TunerThread
{
	Egl egl;
	ANativeWindow* window;
	AInputQueue* queue;
	bool resumed;
	bool mic_allowed;
	float[<4>] insets;
}

TunerThread tuner_thread @local;

fn void wake() @local
{
	if (handoff.looper) looper_wake(handoff.looper);
}

<* Take over the handed-off changes; returns false once the activity is being destroyed. *>
fn bool TunerThread.take_handoff(&self)
{
	bool keep_running;
	handoff.lock.@in_lock()
	{
		if (handoff.queue_changed)
		{
			if (self.queue) queue_detach_looper(self.queue);
			self.queue = handoff.queue;
			if (self.queue) queue_attach_looper(self.queue, handoff.looper, LOOPER_ID_INPUT, null, null);
			handoff.queue_changed = false;
			handoff.cond.broadcast();
		}
		if (handoff.window_changed)
		{
			self.window = handoff.window;
			self.egl.set_window(self.window);
			handoff.window_changed = false;
			handoff.cond.broadcast();
		}
		self.resumed = handoff.resumed;
		self.mic_allowed = handoff.mic_allowed;
		self.insets = handoff.insets;
		keep_running = !handoff.destroy_requested;
	};
	return keep_running;
}

<* Returns false when the user asked to leave. *>
fn bool TunerThread.handle_input(&self, App* app)
{
	if (!self.queue) return true;
	bool keep_running = true;
	AInputEvent* event;
	while (queue_get_event(self.queue, &event) >= 0)
	{
		if (queue_pre_dispatch_event(self.queue, event)) continue;
		bool handled;
		switch (event_get_type(event))
		{
			case AINPUT_EVENT_TYPE_MOTION:
				if (app && (motion_event_get_action(event) & AMOTION_EVENT_ACTION_MASK) == AMOTION_EVENT_ACTION_UP)
				{
					app.tap({ motion_event_get_x(event, 0), motion_event_get_y(event, 0) });
				}
				handled = true;
			case AINPUT_EVENT_TYPE_KEY:
				if (key_event_get_action(event) != AKEY_EVENT_ACTION_UP) break;
				switch (key_event_get_key_code(event))
				{
					case AKEYCODE_BACK:
						keep_running = false;
						handled = true;
					case AKEYCODE_DPAD_UP:
						if (app) app.change_reference(1);
						handled = true;
					case AKEYCODE_DPAD_DOWN:
						if (app) app.change_reference(-1);
						handled = true;
				}
		}
		queue_finish_event(self.queue, event, handled ? 1 : 0);
	}
	return keep_running;
}

fn bool TunerThread.can_draw(&self) => self.egl.surface && self.resumed;

<* Wait for events: block while nothing can be drawn, otherwise just drain them. *>
fn bool TunerThread.pump(&self, App* app)
{
	looper_poll_once(self.can_draw() ? 0 : -1, null, null, null);
	return self.take_handoff() && self.handle_input(app);
}

fn void TunerThread.run(&self)
{
	if (catch self.egl.init())
	{
		io::eprintn("Cannot initialise EGL.");
		return;
	}
	defer self.egl.free();
	while (!self.egl.surface)
	{
		if (!self.pump(null)) return;
	}
	App app;
	if (catch app.init(analysis::DEFAULT_TUNING.reference_frequency)) return;
	defer app.free();
	bool wanted_audio;
	while (self.pump(&app))
	{
		bool want_audio = self.resumed && self.mic_allowed;
		if (want_audio != wanted_audio)
		{
			wanted_audio = want_audio;
			if (want_audio)
			{
				(void)app.start_audio();
			}
			else
			{
				app.stop_audio();
			}
		}
		if (!self.can_draw()) continue;
		app.frame(window_get_width(self.window), window_get_height(self.window), self.insets);
		self.egl.swap();
	}
}

fn int tuner_thread_main(void* arg) @local
{
	allocators::auto_create_temp = true;
	handoff.lock.@in_lock()
	{
		handoff.looper = looper_prepare(ALOOPER_PREPARE_ALLOW_NON_CALLBACKS);
		handoff.cond.broadcast();
	};
	tuner_thread.run();
	handoff.lock.@in_lock()
	{
		if (tuner_thread.queue) queue_detach_looper(tuner_thread.queue);
		tuner_thread = {};
		handoff.looper = null;
		handoff.done = true;
		handoff.cond.broadcast();
		if (!handoff.destroy_requested) activity_finish(handoff.activity);
	};
	allocators::destroy_temp_allocators();
	return 0;
}

/* UI thread callbacks */

<* Block until the tuner thread has taken the change: Android may free the window or queue after the callback returns. *>
macro void @wait_taken(#pending_flag) @local
{
	while (#pending_flag && !handoff.done) handoff.cond.wait(&handoff.lock);
}

fn void on_native_window_created(ANativeActivity* activity, ANativeWindow* window) @local
{
	handoff.lock.@in_lock()
	{
		handoff.window = window;
		handoff.window_changed = true;
		wake();
	};
}

fn void on_native_window_destroyed(ANativeActivity* activity, ANativeWindow* window) @local
{
	handoff.lock.@in_lock()
	{
		handoff.window = null;
		handoff.window_changed = true;
		wake();
		@wait_taken(handoff.window_changed);
	};
}

fn void on_input_queue_created(ANativeActivity* activity, AInputQueue* queue) @local
{
	handoff.lock.@in_lock()
	{
		handoff.queue = queue;
		handoff.queue_changed = true;
		wake();
		@wait_taken(handoff.queue_changed);
	};
}

fn void on_input_queue_destroyed(ANativeActivity* activity, AInputQueue* queue) @local
{
	handoff.lock.@in_lock()
	{
		handoff.queue = null;
		handoff.queue_changed = true;
		wake();
		@wait_taken(handoff.queue_changed);
	};
}

<* Ask for the microphone once per activity; the permission dialog pauses and resumes the activity. *>
fn void on_resume(ANativeActivity* activity) @local
{
	bool allowed = has_mic_permission(activity);
	bool request;
	handoff.lock.@in_lock()
	{
		handoff.resumed = true;
		handoff.mic_allowed = allowed;
		request = !allowed && !handoff.mic_requested;
		handoff.mic_requested |= request;
		wake();
	};
	if (request) request_mic_permission(activity);
}

fn void on_pause(ANativeActivity* activity) @local
{
	handoff.lock.@in_lock()
	{
		handoff.resumed = false;
		wake();
	};
}

fn void on_content_rect_changed(ANativeActivity* activity, void* rect) @local
{
	float[<4>] insets = system_bar_insets(activity);
	handoff.lock.@in_lock()
	{
		handoff.insets = insets;
		wake();
	};
}

<* Wait for the tuner thread to end, so a recreated activity starts from a clean state. *>
fn void on_destroy(ANativeActivity* activity) @local
{
	handoff.lock.@in_lock()
	{
		handoff.destroy_requested = true;
		wake();
		while (!handoff.done) handoff.cond.wait(&handoff.lock);
	};
	handoff.cond.destroy();
	handoff.lock.destroy();
	handoff = {};
}

fn void on_create(ANativeActivity* activity, void* saved_state, sz saved_state_size) @export("ANativeActivity_onCreate")
{
	redirect_stdio_to_log();
	handoff = { .activity = activity };
	handoff.lock.init()!!;
	handoff.cond.init()!!;
	ANativeActivityCallbacks* cb = activity.callbacks;
	cb.on_destroy = &on_destroy;
	cb.on_resume = &on_resume;
	cb.on_pause = &on_pause;
	cb.on_content_rect_changed = &on_content_rect_changed;
	cb.on_native_window_created = &on_native_window_created;
	cb.on_native_window_destroyed = &on_native_window_destroyed;
	cb.on_input_queue_created = &on_input_queue_created;
	cb.on_input_queue_destroyed = &on_input_queue_destroyed;
	Thread thread;
	thread.create(&tuner_thread_main, null)!!;
	(void)thread.detach();
	handoff.lock.@in_lock()
	{
		while (!handoff.looper) handoff.cond.wait(&handoff.lock);
	};
}