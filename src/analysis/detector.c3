module tuner::analysis;
import std::math, std::collections::list, tuner;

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
	List{float} string_frequencies;
}

fn void Detector.init(&self, Settings settings, TuningConfig config, int sample_rate)
{
	sz n = settings.window_size;
	*self = {
		.hop = max(1, (sz)math::round((1 - settings.overlap) * n)),
		.window = mem::new_array(float, n),
	};
	self.finder.init(n, sample_rate);
	foreach (&r : self.results)
	{
		r.init(n);
	}
	self.evaluator.init(settings, config);
	self.string_frequencies.init(mem);
	self.configure(config);
}

fn void Detector.configure(&self, TuningConfig config)
{
	self.evaluator.configure(config);
	Scale scale = { config.reference_frequency };
	self.string_frequencies.clear();
	foreach (s : config.instrument.strings)
	{
		self.string_frequencies.push(scale.frequency(s.index()));
	}
}

fn void Detector.free(&self)
{
	mem::free(self.window);
	self.finder.free();
	foreach (&r : self.results)
	{
		r.free();
	}
	self.string_frequencies.free();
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
		self.finder.detect(self.window, self.next_sample_index - n, r, previous, self.string_frequencies.array_view());
		if (r.frequency() > 0) @on_pitch(self.evaluator.evaluate(r), r);
		self.window[:n - self.hop] = self.window[self.hop..];
		self.filled = n - self.hop;
	}
}