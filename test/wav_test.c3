module tuner::wav_test;
import tuner;

// A mono 16-bit file with two samples, 16384 and -16384.
const char[*] HEADER = x"52494646 00000000 57415645 666d7420 10000000 0100 0100 80bb0000 00770100 0200 1000 64617461 04000000";
const char[*] SAMPLES = x"0040 00c0";
const sz RATE_OFFSET = 24;
const sz DATA_SIZE_OFFSET = 40;

fn Wav? decode_patched(sz offset, char[4] value)
{
	char[HEADER.len + SAMPLES.len] file;
	file[:HEADER.len] = HEADER[..];
	file[HEADER.len..] = SAMPLES[..];
	file[offset:4] = value[..];
	return audio::decode_wav(&file, tmem);
}

fn void decodes_pcm16() @test
{
	Wav w = decode_patched(DATA_SIZE_OFFSET, { 4, 0, 0, 0 })!!;
	assert(w.sample_rate == 48000);
	assert(w.samples == { 0.5f, -0.5f });
}

// Streamed files have 0xFFFFFFFF as size. The others overflow a 32-bit position.
fn void size_past_the_end_is_clamped() @test
{
	char[4][*] sizes = { { 0xFF, 0xFF, 0xFF, 0xFF }, { 0xFE, 0xFF, 0xFF, 0xFF }, { 0, 0, 0, 0x80 }, { 0xFF, 0xFF, 0xFF, 0x7F }, { 5, 0, 0, 0 } };
	foreach (size : sizes)
	{
		Wav w = decode_patched(DATA_SIZE_OFFSET, size)!!;
		assert(w.samples == { 0.5f, -0.5f });
	}
}

fn void invalid_sample_rate() @test
{
	assert(@catch(decode_patched(RATE_OFFSET, { 0, 0, 0, 0 })) == audio::INVALID_WAV);
	assert(@catch(decode_patched(RATE_OFFSET, { 0xFF, 0xFF, 0xFF, 0xFF })) == audio::INVALID_WAV);
}
