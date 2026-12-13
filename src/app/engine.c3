module tuner::app;
import std::thread, std::collections::list, tuner;

const int SAMPLE_RATE = 44100;

<* Captures audio and runs the detector on its own thread; the UI thread takes the evaluations. *>
struct Engine
{
	Capture capture;
	Detector detector;
	Thread thread;
	Mutex lock;
	bool running;
	List{Evaluation} pending;
	TuningConfig requested;
	bool config_changed;
}

fn int capture_loop(void* arg) @local
{
	Engine* self  = arg;
	float[] block = mem::new_array(float, self.detector.hop);
	defer free(block);
	while (true)
	{
		bool running;
		bool config_changed;
		TuningConfig config;
		self.lock.@in_lock()
		{
			running = self.running;
			config_changed = self.config_changed;
			config = self.requested;
			self.config_changed = false;
		};
		if (!running) break;
		if (config_changed) self.detector.evaluator.configure(config);
		if (catch self.capture.read(block)) break;
		self.detector.@feed(block; Evaluation e, PitchResult* r)
		{
			self.lock.@in_lock()
			{
				self.pending.push(e);
			};
		};
	}
	return 0;
}

fn void? Engine.start(&self, Settings settings, TuningConfig config)
{
	*self = {};
	self.capture.open(SAMPLE_RATE)!;
	defer catch self.capture.close();
	self.lock.init()!;
	defer catch self.lock.destroy();
	self.detector.init(settings, config, self.capture.sample_rate());
	defer catch self.detector.free();
	self.pending.init(mem, 64);
	defer catch self.pending.free();
	self.running = true;
	self.thread.create(&capture_loop, self)!;
}

fn void Engine.stop(&self)
{
	self.lock.@in_lock()
	{
		self.running = false;
	};
	(void)self.thread.join();
	self.capture.close();
	self.detector.free();
	self.pending.free();
	self.lock.destroy();
}

fn void Engine.configure(&self, TuningConfig config)
{
	self.lock.@in_lock()
	{
		self.requested = config;
		self.config_changed = true;
	};
}

<* Move queued evaluations into `out`, oldest first. *>
fn void Engine.take(&self, List{Evaluation}* out)
{
	self.lock.@in_lock()
	{
		out.add_all(&self.pending);
		self.pending.clear();
	};
}