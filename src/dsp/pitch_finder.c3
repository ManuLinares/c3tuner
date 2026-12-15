module tuner::dsp;
import std::math, std::collections::list, tuner;

const float FREQUENCY_MIN = 16;
const float FREQUENCY_MAX = 16000;

<* When a window continues the previous one's pitch, the search starts from that pitch. *>
struct SequenceParas
{
	float required_autocorrelation_similarity;
	float allowed_frequency_change;
	sz lockin_length;
}

const SequenceParas SEQUENCE = {
	.required_autocorrelation_similarity = 0.5f,
	.allowed_frequency_change = 0.1f,
	.lockin_length = 2,
};

<* Base divisors tried to correct a series found one or more harmonics too high. *>
const int[*] SUBHARMONIC_DIVISORS = { 2, 3, 4 };
<* How many times more spectrum energy a subharmonic series must explain to replace the found one. *>
const float SUBHARMONIC_MIN_ENERGY_GAIN = 1.5f;
<* How close a subharmonic must be to an expected fundamental to be tried. *>
const float SUBHARMONIC_CAPTURE_CENTS = 100;

const HarmonicFinderParas HARMONIC_SEARCH = {
	.allowed_tolerance = 0.1f,
	.mean_radius_limit = 5.7f,
	.max_gap = 3,
	.required_peak_to_noise_ratio = 5,
	.required_relative_threshold = 0.0001f,
	.check_range = { -4, 4 },
};

<* The pitch of one window of samples. Buffers are sized once and reused. *>
struct PitchResult
{
	sz start_index;
	float autocorrelation_frequency;
	float harmonics_frequency;
	HarmonicList harmonics;
	HarmonicsEnergy energy;
	sz sequence_length;
	Complexf[] spectrum;
	float[] spectrum_squared;
	float[] autocorrelation;
}

fn void PitchResult.init(&self, sz window_size)
{
	*self = {
		.spectrum = mem::new_array(Complexf, window_size / 2 + 1),
		.spectrum_squared = mem::new_array(float, window_size / 2 + 1),
		.autocorrelation = mem::new_array(float, window_size),
	};
	self.harmonics.init(mem);
}

fn void PitchResult.free(&self)
{
	mem::free(self.spectrum);
	mem::free(self.spectrum_squared);
	mem::free(self.autocorrelation);
	self.harmonics.free();
	*self = {};
}

<* The detected frequency, or 0. *>
fn float PitchResult.frequency(&self)
{
	if (self.harmonics_frequency > 0) return self.harmonics_frequency;
	if (self.autocorrelation_frequency > 0) return self.autocorrelation_frequency;
	return 0;
}

<* 0 for a clean periodic signal, approaching 1 for noise. *>
fn float PitchResult.noise(&self) => 1 - self.autocorrelation[1] / self.autocorrelation[0];

<*
 Whether `result` continues `previous`: a detected pitch and a similar autocorrelation (cosine
 similarity).
 @param [&in] result
 @param [&in] previous
*>
fn bool continues(PitchResult* result, PitchResult* previous) @local
{
	if (previous.frequency() == 0) return false;
	float coef = 0;
	float sqr1 = 0;
	float sqr2 = 0;
	foreach (i, a1 : result.autocorrelation)
	{
		float a2 = previous.autocorrelation[i];
		sqr1 += a1 * a1;
		sqr2 += a2 * a2;
		coef += a1 * a2;
	}
	if (sqr1 == 0 || sqr2 == 0) return false;
	return coef / math::sqrt(sqr1 * sqr2) >= SEQUENCE.required_autocorrelation_similarity;
}

<* Pitch detection: an autocorrelation estimate refined by fitting a harmonic series to the spectrum. *>
struct PitchFinder
{
	float dt;
	float df;
	Rfft fft;
	Rfft padded_fft;
	float[] padded;
	Complexf[] padded_spectrum;
	HarmonicList candidates;
	HarmonicList subharmonics;
}

<*
 @require window_size >= 4 && math::is_power_of_2(window_size) : "The window size must be a power of 2"
*>
fn void PitchFinder.init(&self, sz window_size, int sample_rate)
{
	*self = {
		.dt = 1.0f / sample_rate,
		.padded = mem::new_array(float, 2 * window_size),
		.padded_spectrum = mem::new_array(Complexf, window_size + 1),
	};
	self.df = 1.0f / (window_size * self.dt);
	self.fft.init(window_size);
	self.padded_fft.init(2 * window_size);
	self.candidates.init(mem);
	self.subharmonics.init(mem);
}

fn void PitchFinder.free(&self)
{
	self.fft.free();
	self.padded_fft.free();
	mem::free(self.padded);
	mem::free(self.padded_spectrum);
	self.candidates.free();
	self.subharmonics.free();
	*self = {};
}

<*
 Detect the pitch of `samples`, starting at stream sample `start_index`.
 @param [&inout] result
 @param [&in] previous : "Result of the preceding window"
 @param fundamentals : "Expected fundamentals, e.g. open strings; harmonics of them are corrected down"
 @require samples.len * 2 == self.padded.len
*>
fn void PitchFinder.detect(&self, float[] samples, sz start_index, PitchResult* result, PitchResult* previous, float[] fundamentals = {})
{
	result.start_index = start_index;
	result.autocorrelation_frequency = 0;
	result.harmonics_frequency = 0;
	result.harmonics.clear();
	result.energy = {};
	result.sequence_length = 0;

	self.autocorrelate(samples, result.autocorrelation);
	bool continued = continues(result, previous);
	if (continued)
	{
		result.autocorrelation_frequency = similar_autocorrelation_pitch(result.autocorrelation, previous.frequency(), self.dt, SEQUENCE.allowed_frequency_change) ?? 0;
	}
	if (result.autocorrelation_frequency == 0) result.autocorrelation_frequency = autocorrelation_pitch(result.autocorrelation, self.dt) ?? 0;

	self.fft.forward(samples, result.spectrum);
	foreach (i, v : result.spectrum)
	{
		result.spectrum_squared[i] = v.v.length_sq();
	}

	HarmonicFinder finder;
	float time_shift = self.dt * (float)(result.start_index - previous.start_index);
	finder.init(result.spectrum, result.spectrum_squared, previous.spectrum, time_shift, self.df);

	float previous_frequency = previous.frequency();
	float proposal           = finder.global_maximum_frequency;
	if (result.autocorrelation_frequency > 0)
	{
		proposal = result.autocorrelation_frequency;
	}
	else if (continued)
	{
		proposal = previous_frequency;
	}

	int[2] check_range = HARMONIC_SEARCH.check_range;
	bool locked_in     = continued && previous.sequence_length >= SEQUENCE.lockin_length;
	if (locked_in)
	{
		int check = previous_frequency < proposal ? (int)math::round(1 - proposal / previous_frequency) : (int)math::round(previous_frequency / proposal - 1);
		check_range = { check, check };
	}
	finder.best_matching_harmonics(proposal, check_range, &result.harmonics, &self.candidates);
	if (locked_in && result.harmonics.is_empty())
	{
		finder.best_matching_harmonics(proposal, HARMONIC_SEARCH.check_range, &result.harmonics, &self.candidates);
	}

	result.energy = harmonics_energy(result.harmonics.array_view(), result.spectrum_squared);
	if (fundamentals.len && !result.harmonics.is_empty())
	{
		float found_base = weighted_base_frequency(result.harmonics.array_view(), result.spectrum_squared);
		foreach (divisor : SUBHARMONIC_DIVISORS)
		{
			float base = found_base / divisor;
			float fundamental = 0;
			foreach (f : fundamentals)
			{
				if (math::abs(music::ratio_to_cents(base / f)) <= SUBHARMONIC_CAPTURE_CENTS) fundamental = f;
			}
			if (fundamental == 0) continue;
			Harmonic? initial = finder.initial_harmonic(base);
			if (catch initial) continue;
			self.subharmonics.clear();
			finder.complete_harmonics(initial, &self.subharmonics);
			float series_base = weighted_base_frequency(self.subharmonics.array_view(), result.spectrum_squared);
			if (math::abs(music::ratio_to_cents(series_base / fundamental)) > SUBHARMONIC_CAPTURE_CENTS) continue;
			HarmonicsEnergy energy = harmonics_energy(self.subharmonics.array_view(), result.spectrum_squared);
			if (energy.relative < SUBHARMONIC_MIN_ENERGY_GAIN * result.energy.relative) continue;
			result.harmonics.clear();
			result.harmonics.add_all(&self.subharmonics);
			result.energy = energy;
		}
	}
	result.harmonics_frequency = weighted_base_frequency(result.harmonics.array_view(), result.spectrum_squared);

	float frequency = result.frequency();
	if (continued && previous_frequency > 0 && math::abs(frequency - previous_frequency) / previous_frequency < SEQUENCE.allowed_frequency_change)
	{
		result.sequence_length = previous.sequence_length + 1;
	}
}