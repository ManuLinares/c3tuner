module tuner::app;
import std::io, std::math, std::time, std::collections::list, tuner;

<* The platform-independent tuner: audio engine, view and renderer. *>
struct App
{
	Renderer renderer;
	Engine engine;
	bool listening;
	TunerView view;
	List{Evaluation} incoming;
	Clock last_frame;
	Rect safe;
}

<*
 Needs a current OpenGL ES 3 context. Audio starts with start_audio().
*>
fn void? App.init(&self, float reference_frequency)
{
	*self = {};
	if (catch err = self.renderer.init())
	{
		io::eprintfn("OpenGL setup failed: %s", err);
		return err~;
	}
	TuningConfig config = analysis::DEFAULT_TUNING;
	config.reference_frequency = reference_frequency;
	self.view.init(analysis::DEFAULT_SETTINGS.tolerance_in_cents, config);
	self.incoming.init(mem, 64);
	self.last_frame = clock::now();
}

fn void App.free(&self)
{
	self.stop_audio();
	self.incoming.free();
	self.renderer.free();
}

fn void? App.start_audio(&self)
{
	if (self.listening) return;
	if (catch err = self.engine.start(analysis::DEFAULT_SETTINGS, self.view.config))
	{
		io::eprintfn("Cannot start audio capture: %s", err);
		return err~;
	}
	self.listening = self.view.listening = true;
}

fn void App.stop_audio(&self)
{
	if (!self.listening) return;
	self.engine.stop();
	self.listening = self.view.listening = false;
}

fn void App.configure(&self, TuningConfig config)
{
	self.view.set_config(config);
	if (self.listening) self.engine.configure(config);
}

fn void App.change_reference(&self, float delta)
{
	TuningConfig config = self.view.config;
	config.reference_frequency += delta;
	self.configure(config);
}

fn void App.next_instrument(&self)
{
	TuningConfig config = self.view.config;
	config.instrument = config.instrument.next();
	config.locked_note = music::NO_NOTE;
	self.configure(config);
}

<* Lock the tuner to `note`, or unlock if it is already locked to it. *>
fn void App.toggle_lock(&self, int note)
{
	TuningConfig config = self.view.config;
	config.locked_note = config.locked_note == note ? music::NO_NOTE : note;
	self.configure(config);
}

<* Lock or unlock string `k` of the instrument; ignored if it has no such string. *>
fn void App.toggle_string(&self, sz k)
{
	Note[] strings = self.view.config.instrument.strings;
	if (k < strings.len) self.toggle_lock(strings[k].index());
}

<* Tapping the note locks the current target, tapping it again unlocks. *>
fn void App.tap(&self, Vec2 at)
{
	Layout l = ui::layout(self.safe);
	if (l.mode.contains_point(at))
	{
		self.next_instrument();
		return;
	}
	if (l.note.contains_point(at))
	{
		int target = self.view.target_note();
		if (target != music::NO_NOTE) self.toggle_lock(target);
		return;
	}
	Note[] strings = self.view.config.instrument.strings;
	foreach (k, s : strings)
	{
		if (l.string_button(k, strings.len).contains_point(at)) self.toggle_lock(s.index());
	}
}

<* `insets` are the left, top, right and bottom pixels covered by system bars. *>
fn void App.frame(&self, int width, int height, float[4] insets = {})
{
	self.safe = { insets[0], insets[1], (float)width - insets[0] - insets[2], (float)height - insets[1] - insets[3] };
	self.view.seconds_since_update += self.last_frame.mark().to_sec();
	if (self.listening) self.engine.take(&self.incoming);
	foreach (e : self.incoming) self.view.push(e);
	self.incoming.clear();
	self.renderer.begin(width, height, ui::BACKGROUND);
	ui::draw_tuner(&self.renderer, &self.view, self.safe);
}