module tuner::analysis;
import std::math, tuner;

struct Settings
{
	sz window_size;
	float overlap;
	int smoothing_length;
	int max_outliers;
	float tolerance_in_cents;
	float max_noise;
	float min_harmonic_energy_content;
	<* 0 to 100: higher accepts quieter signals. *>
	float sensitivity;
}

const Settings DEFAULT_SETTINGS = {
	.window_size = 8192,
	.overlap = 0.75f,
	.smoothing_length = 5,
	.max_outliers = 3,
	.tolerance_in_cents = 5,
	.max_noise = 0.1f,
	.min_harmonic_energy_content = 0.1f,
	.sensitivity = 90,
};

<* What the user tunes against. *>
struct TuningConfig
{
	float reference_frequency;
	Instrument instrument;
	int locked_note;
}

const TuningConfig DEFAULT_TUNING = { .reference_frequency = 440, .locked_note = music::NO_NOTE };

enum TuningState
{
	UNKNOWN,
	IN_TUNE,
	TOO_LOW,
	TOO_HIGH,
}

struct Evaluation
{
	sz start_index;
	float raw_frequency;
	float frequency;
	int target_note;
	float target_frequency;
	float cents;
	TuningState state;
}

fn bool Evaluation.has_target(self) => self.target_note != music::NO_NOTE;

<* Smooths detected frequencies and assigns the target note. *>
struct FrequencyEvaluator
{
	Settings settings;
	Scale scale;
	Instrument instrument;
	int locked_note;
	OutlierRemovingSmoother smoother;
	int current_target;
}

fn void FrequencyEvaluator.init(&self, Settings settings, TuningConfig config)
{
	*self = { .settings = settings };
	self.smoother.init(
		settings.smoothing_length,
		dsp::FREQUENCY_MIN,
		dsp::FREQUENCY_MAX,
		relative_deviation_to_be_an_outlier: 0.1f,
		max_successive_outliers: settings.max_outliers,
		min_values_for_mean: 2
	);
	self.configure(config);
}

fn void FrequencyEvaluator.configure(&self, TuningConfig config)
{
	self.scale = { config.reference_frequency };
	self.instrument = config.instrument;
	self.locked_note = config.locked_note;
	self.current_target = music::NO_NOTE;
}

<* Signal level 0 to 100 on a log scale of the harmonic energy. *>
fn float energy_to_level(float energy) @local
{
	const float LOG10_MIN_ENERGY = -7.0f;
	const float LOG10_MAX_ENERGY = -2.0f;
	float level                  =  math::log10(max(energy, 1e-7f));
	return math::clamp(100 * (level - LOG10_MIN_ENERGY) / (LOG10_MAX_ENERGY - LOG10_MIN_ENERGY), 0.0f, 100.0f);
}

fn Evaluation FrequencyEvaluator.evaluate(&self, PitchResult* r)
{
	Evaluation e         = { .start_index = r.start_index, .raw_frequency = r.frequency(), .target_note = music::NO_NOTE };
	float required_level = 100 - self.settings.sensitivity - 0.0001f;
	bool clear_signal    = r.noise() < self.settings.max_noise && r.energy.relative >= self.settings.min_harmonic_energy_content && energy_to_level(
		r.energy.absolute
	) >= required_level;
	if (!clear_signal) return e;

	e.frequency = self.smoother.push(e.raw_frequency);
	if (!(e.frequency > 0)) return e;

	int target = self.locked_note != music::NO_NOTE
		? self.locked_note
		: analysis::target_note(&self.scale, e.frequency, self.current_target, self.settings.tolerance_in_cents, self.instrument.strings);
	self.current_target = target;
	e.target_note = target;
	e.target_frequency = self.scale.frequency((float)target);
	e.cents = music::ratio_to_cents(e.frequency / e.target_frequency);
	float tolerance = music::cents_to_ratio(self.settings.tolerance_in_cents);
	switch
	{
		case e.frequency < e.target_frequency / tolerance: e.state = TOO_LOW;
		case e.frequency > e.target_frequency * tolerance: e.state = TOO_HIGH;
		default: e.state = IN_TUNE;
	}
	return e;
}