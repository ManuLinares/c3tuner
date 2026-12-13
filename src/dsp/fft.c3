module tuner::dsp;
import std::math, std::bits;

macro Complexf[] as_complex(float[] f) => ((Complexf*)f.ptr)[:f.len / 2];

<*
 FFT of real input with a power-of-two size, computed as a complex FFT of half that size.
 The forward transform is normalised so bin 0 is the mean; the inverse undoes it.
*>
struct Rfft
{
	sz half;
	int stages;
	float forward_scale;
	sz[] bit_reversed;
	Complexf[] twiddle;
	Complexf[] twiddle_real;
}

<*
 @require size >= 4 && (size & (size - 1)) == 0 : "The size must be a power of 2 and at least 4"
*>
fn void Rfft.init(&self, sz size)
{
	sz half    = size / 2;
	int stages = half.ctz();
	*self = {
		.half = half,
		.stages = stages,
		.forward_scale = 1.0f / (float)(2 * size),
		.bit_reversed = mem::new_array(sz, half),
		.twiddle = mem::new_array(Complexf, half / 2),
		.twiddle_real = mem::new_array(Complexf, size / 4),
	};
	foreach (i, &r : self.bit_reversed) *r = (sz)(bits::reverse((ulong)i) >> (64 - stages));
	double fac = -2.0 * math::PI / (double)half;
	foreach (i, &t : self.twiddle) *t = { (float)math::cos((double)i * fac), (float)math::sin((double)i * fac) };
	double fac_real = -math::PI / (double)half;
	foreach (i, &t : self.twiddle_real)
	{
		double a = (double)(i + 1) * fac_real;
		*t = { (float)-math::sin(a), (float)-math::cos(a) };
	}
}

fn void Rfft.free(&self)
{
	mem::free(self.bit_reversed);
	mem::free(self.twiddle);
	mem::free(self.twiddle_real);
	*self = {};
}

macro Complexf twiddle_mul(Complexf t, Complexf v, bool $inverse) @local
{
	$if $inverse:
		return t.conjugate() * v;
	$else
		return t * v;
	$endif
}

<* Radix-2 decimation in time over bit-reversed `v`. *>
macro void Rfft.butterflies(&self, Complexf[] v, bool $inverse, float scale)
{
	Complexf t0 = self.twiddle[0];
	for (sz j = 0; j < self.half; j += 2)
	{
		Complexf b  = twiddle_mul(t0, v[j + 1], $inverse) * scale;
		Complexf vj = v[j] * scale;
		v[j] = vj + b;
		v[j + 1] = vj - b;
	}
	sz stride = (sz)1 << (self.stages - 1);
	sz step   = 1;
	for (int stage = 1; stage < self.stages; stage++)
	{
		step <<= 1;
		stride >>= 1;
		for (sz j = 0; j < self.half; j += 2 * step)
		{
			for (sz i = 0; i < step; i++)
			{
				Complexf b = twiddle_mul(self.twiddle[i * stride], v[i + j + step], $inverse);
				v[i + j + step] = v[i + j] - b;
				v[i + j] = v[i + j] + b;
			}
		}
	}
}

<*
 @require input.len == 2 * self.half
 @require spectrum.len == self.half + 1
*>
fn void Rfft.forward(&self, float[] input, Complexf[] spectrum)
{
	Complexf[] packed = as_complex(input);
	foreach (i, r : self.bit_reversed) spectrum[i] = packed[r];
	self.butterflies(spectrum[:self.half], false, self.forward_scale);

	foreach (i, t : self.twiddle_real)
	{
		sz k1       = i + 1;
		sz k2       = self.half - 1 - i;
		Complexf fr = spectrum[k1] + spectrum[k2].conjugate();
		Complexf gr = spectrum[k2] - spectrum[k1].conjugate();
		Complexf p  = t * gr;
		spectrum[k1] = fr + p.conjugate();
		spectrum[k2] = fr.conjugate() - p;
	}
	Complexf v0 = spectrum[0];
	spectrum[self.half] = { 2 * (v0.r - v0.c), 0 };
	spectrum[0] = { 2 * (v0.r + v0.c), 0 };
}

<*
 In place: `data` holds the spectrum without its Nyquist bin, with the Nyquist value as the
 imaginary part of bin 0, and receives the real signal.
 @require data.len == 2 * self.half
*>
fn void Rfft.inverse(&self, float[] data)
{
	Complexf[] v = as_complex(data);
	foreach (i, t : self.twiddle_real)
	{
		sz k1       = i + 1;
		sz k2       = self.half - 1 - i;
		Complexf fr = v[k1] + v[k2].conjugate();
		Complexf gr = v[k2] - v[k1].conjugate();
		Complexf p  = t.conjugate() * gr;
		v[k1] = fr + p.conjugate();
		v[k2] = fr.conjugate() - p;
	}
	Complexf v0 = v[0];
	v[0] = { v0.r + v0.c, v0.r - v0.c };
	foreach (i, r : self.bit_reversed)
	{
		if (i >= r) continue;
		Complexf tmp = v[i];
		v[i] = v[r];
		v[r] = tmp;
	}
	self.butterflies(v, true, 1.0f);
}