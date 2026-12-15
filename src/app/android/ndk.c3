module tuner::app::android @feat(ANDROID) @link("android", "log", "EGL", "GLESv3");

typedef ANativeWindow = void;
typedef AInputQueue = void;
typedef AInputEvent = void;
typedef ALooper = void;

struct ANativeActivity
{
	ANativeActivityCallbacks* callbacks;
	JavaVm* vm;
	JniEnv* env;
	JObject* clazz;
	ZString internal_data_path;
	ZString external_data_path;
	int sdk_version;
	void* instance;
	void* asset_manager;
	ZString obb_path;
}

alias ActivityFn = fn void(ANativeActivity* activity);
alias SaveStateFn = fn void* (ANativeActivity* activity, sz* out_size);
alias FocusFn = fn void(ANativeActivity* activity, CInt has_focus);
alias NativeWindowFn = fn void(ANativeActivity* activity, ANativeWindow* window);
alias InputQueueFn = fn void(ANativeActivity* activity, AInputQueue* queue);
alias ContentRectFn = fn void(ANativeActivity* activity, void* rect);

struct ANativeActivityCallbacks
{
	ActivityFn on_start;
	ActivityFn on_resume;
	SaveStateFn on_save_instance_state;
	ActivityFn on_pause;
	ActivityFn on_stop;
	ActivityFn on_destroy;
	FocusFn on_window_focus_changed;
	NativeWindowFn on_native_window_created;
	NativeWindowFn on_native_window_resized;
	NativeWindowFn on_native_window_redraw_needed;
	NativeWindowFn on_native_window_destroyed;
	InputQueueFn on_input_queue_created;
	InputQueueFn on_input_queue_destroyed;
	ContentRectFn on_content_rect_changed;
	ActivityFn on_configuration_changed;
	ActivityFn on_low_memory;
}

const CInt ALOOPER_PREPARE_ALLOW_NON_CALLBACKS = 1;
const CInt LOOPER_ID_INPUT                     = 1;
const int AINPUT_EVENT_TYPE_KEY                = 1;
const int AINPUT_EVENT_TYPE_MOTION             = 2;
const int AKEY_EVENT_ACTION_UP                 = 1;
const int AKEYCODE_BACK                        = 4;
const int AKEYCODE_DPAD_UP                     = 19;
const int AKEYCODE_DPAD_DOWN                   = 20;
const int AMOTION_EVENT_ACTION_MASK            = 0xff;
const int AMOTION_EVENT_ACTION_UP              = 1;

extern fn void activity_finish(ANativeActivity* activity) @cname("ANativeActivity_finish");
extern fn int window_get_width(ANativeWindow* window) @cname("ANativeWindow_getWidth");
extern fn int window_get_height(ANativeWindow* window) @cname("ANativeWindow_getHeight");
extern fn ALooper* looper_prepare(CInt opts) @cname("ALooper_prepare");
extern fn CInt looper_poll_once(CInt timeout_ms, CInt* out_fd, CInt* out_events, void** out_data) @cname("ALooper_pollOnce");
extern fn void looper_wake(ALooper* looper) @cname("ALooper_wake");
extern fn void queue_attach_looper(AInputQueue* queue, ALooper* looper, CInt ident, void* callback, void* data) @cname("AInputQueue_attachLooper");
extern fn void queue_detach_looper(AInputQueue* queue) @cname("AInputQueue_detachLooper");
extern fn int queue_get_event(AInputQueue* queue, AInputEvent** out_event) @cname("AInputQueue_getEvent");
extern fn int queue_pre_dispatch_event(AInputQueue* queue, AInputEvent* event) @cname("AInputQueue_preDispatchEvent");
extern fn void queue_finish_event(AInputQueue* queue, AInputEvent* event, CInt handled) @cname("AInputQueue_finishEvent");
extern fn int event_get_type(AInputEvent* event) @cname("AInputEvent_getType");
extern fn int key_event_get_action(AInputEvent* event) @cname("AKeyEvent_getAction");
extern fn int key_event_get_key_code(AInputEvent* event) @cname("AKeyEvent_getKeyCode");
extern fn int motion_event_get_action(AInputEvent* event) @cname("AMotionEvent_getAction");
extern fn float motion_event_get_x(AInputEvent* event, sz pointer_index) @cname("AMotionEvent_getX");
extern fn float motion_event_get_y(AInputEvent* event, sz pointer_index) @cname("AMotionEvent_getY");
