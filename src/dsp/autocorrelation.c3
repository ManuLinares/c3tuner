module tuner::dsp;
import std::math;

struct Extremum
{
	float position;
	float value;
}

<* Extremum of the parabola through (t1 - dt, y0), (t1, y1), (t1 + dt, y2). *>
fn Extremum polyfit_extremum(float y0, float y1, float y2, float t1, float dt) @local
{
	float ry0 = y0 - y1;
	float ry2 = y2 - y1;
	if (ry0 == -ry2) return { t1, y1 };
	float a    =  ry2 + ry0;
	float b    =  ry2 - ry0;
	float trel = -0.5f * b / a;
	return { dt * trel + t1, 0.5f * trel * (a * trel + b) + y1 };
}

<* Undo the decay of an autocorrelation of finite input, which shrinks with the lag. *>
fn float compensate_lag_loss(sz lag, sz num_input, float value) @local
{
	return ((float)num_input * value) / (float)(num_input - lag);
}

fn Extremum lag_compensated_maximum(float[] ac, sz c) @local
{
	if (c == 0 || c == ac.len - 1 || ac.len < 3) return { (float)c, ac[c] };
	return polyfit_extremum(
		compensate_lag_loss(c - 1, ac.len, ac[c - 1]),
		compensate_lag_loss(c, ac.len, ac[c]),
		compensate_lag_loss(c + 1, ac.len, ac[c + 1]),
		(float)c,
		1.0f
	);
}

<*
 Autocorrelation of `samples`, normalised so `out[0] == 1`, from an FFT zero-padded to twice
 the length of `samples`.
 @require out.len == samples.len
*>
fn void PitchFinder.autocorrelate(&self, float[] samples, float[] out)
{
	sz n = samples.len;
	self.padded[:n] = samples[..];
	self.padded[n..] = 0;
	Complexf[] spectrum = self.padded_spectrum;
	self.padded_fft.forward(self.padded, spectrum);

	Complexf[] power = as_complex(self.padded);
	float s0         = spectrum[0].r;
	float sn         = spectrum[^1].r;
	power[0] = { s0 * s0, sn * sn };
	for (sz i = 1; i < spectrum.len - 1; i++)
	{
		Complexf v = spectrum[i];
		power[i] = { v.r * v.r + v.c * v.c, 0 };
	}
	self.padded_fft.inverse(self.padded);

	float ac0 = self.padded[0];
	if (ac0 == 0)
	{
		out[..] = self.padded[:n];
		return;
	}
	float f = 1.0f / ac0;
	foreach (i, &o : out) *o = self.padded[i] * f;
}

<* Frequency of the highest autocorrelation peak between the lags of FREQUENCY_MAX and FREQUENCY_MIN. *>
fn float? autocorrelation_pitch(float[] ac, float dt)
{
	sz end                 = min(ac.len - 1, (sz)math::ceil(1.0 / (double)(dt * FREQUENCY_MIN)));
	sz first_local_minimum = 0;
	if (ac.len > 4)
	{
		for (sz i = 2; i < ac.len - 2; i++)
		{
			float d = ac[i];
			if (d < ac[i - 1] && d < ac[i - 2] && d < ac[i + 1] && d < ac[i + 2])
			{
				first_local_minimum = i;
				break;
			}
		}
	}
	sz begin = max(max((sz)2, first_local_minimum), (sz)math::ceil(1.0 / (double)(dt * FREQUENCY_MAX)));
	if (begin >= end) return NOT_FOUND~;

	float maximum    = 0;
	sz maximum_index = 0;
	for (sz i = begin; i < end; i++)
	{
		if (ac[i] >= ac[i - 1] && ac[i] >= ac[i + 1])
		{
			Extremum e = polyfit_extremum(ac[i - 1], ac[i], ac[i + 1], (float)i, 1.0f);
			if (e.value > maximum)
			{
				maximum = e.value;
				maximum_index = i;
			}
		}
	}
	if (maximum_index == 0) return NOT_FOUND~;
	return 1 / (dt * lag_compensated_maximum(ac, maximum_index).position);
}

<* Frequency of the autocorrelation peak nearest the lag of `previous_frequency`, if it moved little. *>
fn float? similar_autocorrelation_pitch(float[] ac, float previous_frequency, float dt, float max_relative_change)
{
	if (previous_frequency == 0 || dt == 0) return NOT_FOUND~;

	sz start     = (sz)math::round(1.0f / (previous_frequency * dt));
	sz index_min = max((sz)1, (sz)math::floor(1.0f / (FREQUENCY_MAX * dt)));
	sz index_max = min(ac.len - 2, (sz)math::ceil(1.0f / (FREQUENCY_MIN * dt)));

	sz maximum_index = 0;
	float at_start   = (float)(ac.len - start);
	if ((ac[start - 1] - ac[start]) * at_start < ac[start] && (ac[start] - ac[start + 1]) * at_start > ac[start]) maximum_index = start;
	if (maximum_index == 0)
	{
		for (sz i = start; i <= index_max; i++)
		{
			if ((ac[i] - ac[i + 1]) * (float)(ac.len - i) > ac[i])
			{
				if (i != start) maximum_index = i;
				break;
			}
		}
	}
	if (maximum_index == 0)
	{
		for (sz i = start; i >= index_min; i--)
		{
			if ((ac[i - 1] - ac[i]) * (float)(ac.len - i) < ac[i])
			{
				if (i != start) maximum_index = i;
				break;
			}
		}
	}
	if (maximum_index == 0) return NOT_FOUND~;

	float frequency = 1 / (dt * lag_compensated_maximum(ac, maximum_index).position);
	if (frequency < FREQUENCY_MIN || frequency > FREQUENCY_MAX || math::abs(frequency - previous_frequency) / previous_frequency > max_relative_change) return NOT_FOUND~;
	return frequency;
}