module tuner::analysis;
import std::math, tuner;

<* Runs pitch detection on overlapping windows of a sample stream. *>
struct Detector
{
	sz hop;
	float[] window;
	sz filled;
	sz next_sample_index;
	PitchFinder finder;
	PitchResult[2] results;
	int current;
	FrequencyEvaluator evaluator;
}

fn void Detector.init(&self, Settings settings, TuningConfig config, int sample_rate)
{
	sz n = settings.window_size;
	*self = {
		.hop = max((sz)1, (sz)math::round((1 - settings.overlap) * (float)n)),
		.window = mem::new_array(float, n),
	};
	self.finder.init(n, sample_rate);
	foreach (&r : self.results) r.init(n);
	self.evaluator.init(settings, config);
}

fn void Detector.free(&self)
{
	mem::free(self.window);
	self.finder.free();
	foreach (&r : self.results) r.free();
	*self = {};
}

<*
 Feed samples; runs `@on_pitch` for each window with a detected pitch.
*>
macro void Detector.@feed(&self, float[] samples; @on_pitch(Evaluation e, PitchResult* r))
{
	sz n = self.window.len;
	while (samples.len > 0)
	{
		sz take = min(samples.len, n - self.filled);
		self.window[self.filled:take] = samples[:take];
		self.filled += take;
		self.next_sample_index += take;
		samples = samples[take..];
		if (self.filled < n) break;

		PitchResult* previous = &self.results[self.current];
		self.current ^= 1;
		PitchResult* r = &self.results[self.current];
		self.finder.detect(self.window, self.next_sample_index - n, r, previous);
		if (r.frequency() > 0) @on_pitch(self.evaluator.evaluate(r), r);
		mem::move(self.window.ptr, self.window.ptr + self.hop, (n - self.hop) * float::size);
		self.filled = n - self.hop;
	}
}