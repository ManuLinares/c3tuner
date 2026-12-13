module tuner::dsp_test;
import std::math, tuner;

<* Sawtooth-like tone with decaying harmonics. *>
fn void synth(float[] out, float f0, int rate, sz offset, int num_harmonics)
{
	foreach (i, &o : out)
	{
		double t = (double)(i + offset) / rate;
		double v = 0;
		for (int h = 1; h <= num_harmonics; h++)
		{
			v += math::sin(math::TAU * f0 * h * t) / h;
		}
		*o = (float)(0.3 * v);
	}
}

fn void rfft_roundtrip() @test
{
	Rfft fft;
	fft.init(64);
	defer fft.free();
	float[64] x;
	foreach (i, &v : x)
	{
		*v = (float)math::sin(math::TAU * 5 * i / 64.0) + 0.25f;
	}
	Complexf[33] spectrum;
	fft.forward(&x, &spectrum);
	assert(math::abs(spectrum[0].r - 0.25f) < 1e-5, "dc %f", spectrum[0].r);
	assert(math::abs(spectrum[5].v.length() - 0.5f) < 1e-4, "bin5 %f", spectrum[5].v.length());

	float[64] y;
	Complexf[] packed = dsp::as_complex(&y);
	packed[..] = spectrum[:32];
	packed[0] = { spectrum[0].r, spectrum[32].r };
	fft.inverse(&y);
	foreach (i, v : y)
	{
		assert(math::abs(v - x[i]) < 1e-4, "roundtrip %d: %f vs %f", i, v, x[i]);
	}
}

fn void detects_pure_and_harmonic_tones() @test
{
	const int RATE  = 44100;
	const sz WINDOW = 4096;
	float[] freqs   = { 82.41f, 110.0f, 196.0f, 440.0f, 1046.5f };
	foreach (f0 : freqs)
	{
		PitchFinder finder;
		finder.init(WINDOW, RATE);
		defer finder.free();
		PitchResult a;
		PitchResult b;
		a.init(WINDOW);
		b.init(WINDOW);
		defer
		{
			a.free();
			b.free();
		}

		float[] samples = mem::new_array(float, WINDOW);
		defer free(samples);
		PitchResult* current  = &a;
		PitchResult* previous = &b;
		for (sz k = 0; k < 4; k++)
		{
			sz offset = k * WINDOW / 4;
			synth(samples, f0, RATE, offset, 6);
			finder.detect(samples, offset, current, previous);
			@swap(current, previous);
		}
		float f     = previous.frequency();
		float cents = music::ratio_to_cents(f / f0);
		assert(math::abs(cents) < 1.0f, "f0=%f detected=%f (%f cents)", f0, f, cents);
		assert(previous.sequence_length >= 2, "sequence not locked: %d", previous.sequence_length);
	}
}