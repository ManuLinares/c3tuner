module tuner::dsp;
import std::math, std::collections::list, std::sort;

struct Harmonic
{
	int number;
	float frequency;
	sz spectrum_index;
}

alias HarmonicList = List{Harmonic};

fn float Harmonic.base_frequency(self) => self.frequency / (float)self.number;

<* Least-squares fit of f(h) = f1 h (1 + beta h) to the harmonics added so far. *>
struct HarmonicPredictor
{
	float sum_fh, sum_fh2, sum_h2, sum_h3, sum_h4;
	float alpha, beta, f1;
}

fn void HarmonicPredictor.add(&self, int number, float frequency)
{
	int h_sqr  = number * number;
	int h_cub  = number * h_sqr;
	int h_quad = h_sqr * h_sqr;
	self.sum_fh += frequency * (float)number;
	self.sum_fh2 += frequency * (float)h_sqr;
	self.sum_h2 += (float)h_sqr;
	self.sum_h3 += (float)h_cub;
	self.sum_h4 += (float)h_quad;
	if (self.f1 == 0)
	{
		self.f1 = frequency / (float)number;
		return;
	}
	self.alpha = (self.sum_fh2 * self.sum_h2 - self.sum_fh * self.sum_h3) / (self.sum_h4 * self.sum_h2 - self.sum_h3 * self.sum_h3);
	self.f1 = (self.sum_fh - self.alpha * self.sum_h3) / self.sum_h2;
	self.beta = self.f1 == 0 ? 0 : self.alpha / self.f1;
}

fn float HarmonicPredictor.predict(&self, int number)
{
	float h = (float)number;
	return self.f1 * h * (1 + self.beta * h);
}

struct HarmonicFinderParas
{
	float allowed_tolerance;
	float mean_radius_limit;
	sz max_gap;
	float required_peak_to_noise_ratio;
	float required_relative_threshold;
	int[2] check_range;
}

struct LocalMaximum
{
	sz index;
	float frequency;
}

<* Finds the harmonic series that best explains a spectrum. *>
struct HarmonicFinder
{
	Complexf[] spectrum;
	float[] spectrum_squared;
	Complexf[] previous_spectrum;
	float time_shift;
	float df;
	sz global_maximum_index;
	float global_maximum_frequency;
}

fn void HarmonicFinder.init(&self, Complexf[] spectrum, float[] spectrum_squared, Complexf[] previous_spectrum, float time_shift, float df)
{
	*self = {
		.spectrum = spectrum,
		.spectrum_squared = spectrum_squared,
		.previous_spectrum = previous_spectrum,
		.time_shift = time_shift,
		.df = df,
	};
	self.global_maximum_index = self.global_maximum();
	self.global_maximum_frequency = self.frequency_at(self.global_maximum_index);
}

<* Frequency of spectrum bin `index`, refined by its phase advance since the previous spectrum. *>
fn float HarmonicFinder.frequency_at(&self, sz index)
{
	float freq_low = (float)index * self.df;
	if (index == 0 || self.previous_spectrum.len == 0 || self.spectrum.len == 0 || self.time_shift == 0) return freq_low;
	const float PI2INV = 1.0f / (2.0f * (float)math::PI);
	Complexf s1        = self.previous_spectrum[index];
	Complexf s2        = self.spectrum[index];
	float dphase       = math::atan2(s2.c, s2.r) - math::atan2(s1.c, s1.r);
	float num_waves    = math::round(self.time_shift * freq_low - PI2INV * dphase);
	float freq_high    = (num_waves + PI2INV * dphase) / self.time_shift;
	if (math::abs(freq_high / self.df - (float)index) > 0.6f) return freq_low;
	return freq_high;
}

<* The frequency at `index` if it is a local maximum within [fmin, fmax], else 0. *>
fn float HarmonicFinder.local_maximum_frequency(&self, sz index, float fmin, float fmax)
{
	float[] s = self.spectrum_squared;
	if (index == 0 || index >= self.spectrum.len - 1) return 0;
	if (s[index - 1] >= s[index] || s[index + 1] >= s[index]) return 0;
	float f = self.frequency_at(index);
	return f >= fmin && f <= fmax ? f : 0;
}

fn sz HarmonicFinder.global_maximum(&self)
{
	float[] s = self.spectrum_squared;
	sz begin  = max((sz)1, (sz)math::ceil(FREQUENCY_MIN / self.df));
	sz end    = min(s.len - 1, (sz)math::floor(FREQUENCY_MAX / self.df) + 1);
	if (end <= begin) return 0;

	sz index = begin;
	for (sz i = begin + 1; i < end; i++)
	{
		if (s[i] > s[index]) index = i;
	}
	if (self.local_maximum_frequency(index, FREQUENCY_MIN, FREQUENCY_MAX) > 0) return index;
	if (s[index] == 0) return 0;

	float mvalue = 0;
	sz mindex    = 0;
	for (sz i = begin + 1; i < end - 1; i++)
	{
		if (s[i - 1] < s[i] && s[i + 1] < s[i] && s[i] > mvalue)
		{
			mvalue = s[i];
			mindex = i;
		}
	}
	if (s[begin] > mvalue && self.local_maximum_frequency(begin, FREQUENCY_MIN, FREQUENCY_MAX) > 0)
	{
		mvalue = s[begin];
		mindex = begin;
	}
	if (s[end - 1] > mvalue && self.local_maximum_frequency(end - 1, FREQUENCY_MIN, FREQUENCY_MAX) > 0)
	{
		mindex = end - 1;
	}
	return mindex;
}

<* Highest local maximum within `search_radius` bins of `center_index`; index 0 if there is none. *>
fn LocalMaximum HarmonicFinder.local_maximum_near(&self, float center_index, float search_radius)
{
	float[] s         = self.spectrum_squared;
	float fmin        = self.df * (center_index - search_radius);
	float fmax        = self.df * (center_index + search_radius);
	float safe_radius = search_radius - 0.5f;
	sz index_first    = (sz)max(math::ceil(center_index - safe_radius), 1.0f);
	sz index_last     = min((sz)math::floor(center_index + safe_radius), s.len - 2);

	float inner_max = -(float)math::FLOAT_MAX;
	sz inner_index  =  0;
	for (sz i = index_first; i <= index_last; i++)
	{
		if (s[i] > s[i - 1] && s[i] > s[i + 1] && s[i] > inner_max)
		{
			inner_max = s[i];
			inner_index = i;
		}
	}
	float ssqr_max = inner_index == 0 ? 0 : s[inner_index];

	sz front  = index_first - 1;
	sz back   = index_last + 1;
	sz higher = s[back] > s[front] ? back : front;
	sz lower  = higher == back ? front : back;
	if (s[higher] > ssqr_max)
	{
		float f = self.local_maximum_frequency(higher, fmin, fmax);
		if (f > 0) return { higher, f };
	}
	if (s[lower] > ssqr_max)
	{
		float f = self.local_maximum_frequency(lower, fmin, fmax);
		if (f > 0) return { lower, f };
	}
	if (inner_index > 0)
	{
		float f = self.local_maximum_frequency(inner_index, fmin, fmax);
		if (f > 0) return { inner_index, f };
	}
	return { 0, 0 };
}

fn float HarmonicFinder.peak_to_noise_ratio(&self, float peak_index, float mean_radius)
{
	float[] s = self.spectrum_squared;
	if (s.len == 0) return 0;
	sz n              = s.len;
	sz noise_begin    = (sz)math::ceil(peak_index - mean_radius);
	sz noise_end      = (sz)math::floor(peak_index + mean_radius) + 1;
	sz num_noise_half = (noise_end - noise_begin - 1) / 2;
	sz left0          = max(noise_begin, (sz)0);
	sz left1          = min(noise_begin + num_noise_half, n);
	sz right0         = max(noise_end - num_noise_half, (sz)0);
	sz right1         = min(noise_end, n);

	float peak     = 0;
	sz peak_index1 = noise_begin + num_noise_half;
	sz peak_index2 = noise_end - num_noise_half - 1;
	if (peak_index1 >= 0 && peak_index1 < n) peak = s[peak_index1];
	if (peak_index2 >= 0 && peak_index2 < n) peak = max(peak, s[peak_index2]);
	if (peak == 0) return 0;

	float sum = 0;
	for (sz i = left0; i < left1; i++) sum += s[i];
	for (sz i = right0; i < right1; i++) sum += s[i];
	sz num_noise = max(left1 - left0, (sz)0) + max(right1 - right0, (sz)0);
	if (num_noise == 0) return 0;
	if (sum == 0) return (float)math::FLOAT_MAX;
	return (float)num_noise * peak / sum;
}

fn Harmonic? HarmonicFinder.initial_harmonic(&self, float base_frequency)
{
	const int MAX_HARMONIC = 5;
	float harmonic_float   = self.global_maximum_frequency / base_frequency;
	float harmonic         = math::round(harmonic_float);
	if (harmonic > 0 && math::abs(harmonic - harmonic_float) <= HARMONIC_SEARCH.allowed_tolerance)
	{
		return { (int)harmonic, self.global_maximum_frequency, self.global_maximum_index };
	}
	float df_inv        = 1.0f / self.df;
	float search_radius = HARMONIC_SEARCH.allowed_tolerance * base_frequency * df_inv;
	for (int h = 1; h <= MAX_HARMONIC; h++)
	{
		float frequency = base_frequency * (float)h;
		if (frequency > FREQUENCY_MAX) break;
		LocalMaximum m = self.local_maximum_near(frequency * df_inv, search_radius);
		if (m.index > 0) return { h, m.frequency, m.index };
	}
	return NOT_FOUND~;
}

<*
 Collects the series around `initial` into `out`, sorted by harmonic number.
 @param [&inout] out
*>
fn void HarmonicFinder.complete_harmonics(&self, Harmonic initial, HarmonicList* out)
{
	float df_inv    = 1.0f / self.df;
	float fbase     = initial.base_frequency();
	float threshold = HARMONIC_SEARCH.required_relative_threshold * self.spectrum_squared[self.global_maximum_index];
	out.push(initial);

	float search_radius = (HARMONIC_SEARCH.allowed_tolerance * fbase) * df_inv;
	float mean_radius   = min(max(1.55f, fbase / (2 * self.df)), HARMONIC_SEARCH.mean_radius_limit);

	HarmonicPredictor predictor;
	predictor.add(initial.number, initial.frequency);

	for (int increment = -1; increment <= 1; increment += 2)
	{
		Harmonic previous = initial;
		int probable      = previous.number + increment;
		sz gap            = 0;
		while (gap <= HARMONIC_SEARCH.max_gap && probable > 0)
		{
			float predicted = predictor.predict(probable);
			float center    = predicted * df_inv;
			if (center > (float)self.spectrum_squared.len || center < 0.5f || predicted < FREQUENCY_MIN || predicted > FREQUENCY_MAX) break;

			LocalMaximum m = self.local_maximum_near(center, search_radius);
			if (m.index != 0 && m.index != previous.spectrum_index && self.spectrum_squared[m.index] > threshold && self.peak_to_noise_ratio(
				m.frequency * df_inv,
				mean_radius
			) >= HARMONIC_SEARCH.required_peak_to_noise_ratio)
			{
				predictor.add(probable, m.frequency);
				previous = { probable, m.frequency, m.index };
				out.push(previous);
				gap = 0;
			}
			else
			{
				gap++;
			}
			probable += increment;
		}
	}
	insertionsort(out.array_view(), fn int(Harmonic a, Harmonic b) => a.number - b.number);
}

fn float HarmonicFinder.rating(&self, Harmonic[] harmonics)
{
	if (harmonics.len == 0) return 0;
	const float EXPONENT                = 0.4f;
	const float ADDITIONAL_CONTRIBUTION = 0.05f;
	float harmonic_sum                  = 0;
	float frequency_sum                 = 0;
	float amp_max                       = 0;
	foreach (h : harmonics)
	{
		float amp_sqr = self.spectrum_squared[h.spectrum_index];
		harmonic_sum += math::pow(amp_sqr, 0.25f);
		amp_max = max(amp_max, amp_sqr);
		frequency_sum += h.frequency / (float)h.number;
	}
	float n = (float)harmonics.len;
	harmonic_sum += n * math::pow(amp_max, 0.25f) * ADDITIONAL_CONTRIBUTION;
	return math::pow(frequency_sum / n, EXPONENT) * harmonic_sum;
}

fn bool all_multiples_of(Harmonic[] harmonics, int d) @local
{
	foreach (h : harmonics) if (h.number % d != 0) return false;
	return true;
}

<*
 Keeps in `best` the best rated harmonic series over the base frequencies `check_range` selects
 around `frequency` (the global maximum if 0): check i < 0 tries frequency / (1 - i), i >= 0 tries
 frequency * (1 + i). `candidates` is scratch space.
 @param [&inout] best
 @param [&inout] candidates
*>
fn void HarmonicFinder.best_matching_harmonics(&self, float frequency, int[2] check_range, HarmonicList* best, HarmonicList* candidates)
{
	best.clear();
	float best_rating = 0;
	float proposal    = frequency == 0 ? self.global_maximum_frequency : frequency;
	int check_min     = FREQUENCY_MIN < proposal ? (int)math::ceil(1 - proposal / FREQUENCY_MIN) : (int)math::ceil(FREQUENCY_MIN / proposal - 1);
	int check_max     = FREQUENCY_MAX < proposal ? (int)math::floor(1 - proposal / FREQUENCY_MAX) : (int)math::floor(FREQUENCY_MAX / proposal - 1);

	for (int check = max(check_min, check_range[0]); check <= min(check_max, check_range[1]); check++)
	{
		float base        = check < 0 ? proposal / (float)(1 - check) : proposal * (float)(1 + check);
		Harmonic? initial = self.initial_harmonic(base);
		if (catch initial) continue;

		candidates.clear();
		self.complete_harmonics(initial, candidates);
		Harmonic[] found    = candidates.array_view();
		float rating        = self.rating(found);
		bool common_divisor = (found.len == 1 && found[0].number > 1) || all_multiples_of(found, 2) || all_multiples_of(found, 3);
		if (!best.is_empty() && !((rating > best_rating && !common_divisor) || (best_rating == 0 && common_divisor))) continue;
		if (!common_divisor) best_rating = rating;
		best.clear();
		best.add_all(candidates);
	}
}

<* A-weighting (IEC 61672) of an amplitude, relative to 1 kHz. *>
fn float a_weighting(float f) @local
{
	const float C1_SQR = 12194.0f * 12194.0f;
	const float C2_SQR = 20.6f * 20.6f;
	const float C3_SQR = 107.7f * 107.7f;
	const float C4_SQR = 737.9f * 737.9f;
	float fsqr         = f * f;
	return (C1_SQR * fsqr * fsqr) / ((fsqr + C2_SQR) * math::sqrt((fsqr + C3_SQR) * (fsqr + C4_SQR)) * (fsqr + C1_SQR));
}

<* Mean base frequency of the harmonics, weighted by their A-weighted amplitudes. *>
fn float weighted_base_frequency(Harmonic[] harmonics, float[] spectrum_squared)
{
	float mean       = 0;
	float weight_sum = 0;
	foreach (h : harmonics)
	{
		float weight = math::sqrt(spectrum_squared[h.spectrum_index]) * a_weighting(h.frequency) / a_weighting(1000.0f);
		weight_sum += weight;
		mean += (weight / weight_sum) * (h.base_frequency() - mean);
	}
	return mean;
}

struct HarmonicsEnergy
{
	float absolute;
	float relative;
}

<* Spectrum energy in the bins around the harmonics, absolute and as a share of the total. *>
fn HarmonicsEnergy harmonics_energy(Harmonic[] harmonics, float[] spectrum_squared)
{
	float sum = 0;
	foreach (v : spectrum_squared) sum += v;
	if (sum <= 0) return {};
	float harmonic_sum = 0;
	foreach (h : harmonics)
	{
		sz begin = max(h.spectrum_index, (sz)1) - 1;
		sz end   = min(h.spectrum_index + 2, spectrum_squared.len);
		for (sz i = begin; i < end; i++) harmonic_sum += spectrum_squared[i];
	}
	return { harmonic_sum, harmonic_sum / sum };
}