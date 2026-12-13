module tuner::audio;
import std::io, std::core::bitorder;

excuse INVALID_WAV, UNSUPPORTED_WAV;

struct Wav
{
	int sample_rate;
	float[] samples;
}

fn void Wav.free(&self, Allocator allocator = mem) => alloc::free(allocator, self.samples);

<* Decode RIFF/WAVE PCM (8/16/24/32 bit) or IEEE float (32/64 bit), channel 0. *>
fn Wav? decode_wav(char[] data, Allocator allocator = mem)
{
	if (data.len < 12 || data[0:4] != "RIFF" || data[8:4] != "WAVE") return INVALID_WAV~;
	int format = -1;
	int channels;
	int sample_rate;
	int bits;
	char[] payload;
	sz pos     =  12;
	while (pos + 8 <= data.len)
	{
		char[] id = data[pos:4];
		sz size   = bitorder::read(data[pos + 4:4], UIntLE);
		pos += 8;
		if (pos + size > data.len) size = data.len - pos;
		if (id == "fmt ")
		{
			if (size < 16) return INVALID_WAV~;
			format = bitorder::read(data[pos:2], UShortLE);
			channels = bitorder::read(data[pos + 2:2], UShortLE);
			sample_rate = (int)bitorder::read(data[pos + 4:4], UIntLE);
			bits = bitorder::read(data[pos + 14:2], UShortLE);
			if (format == 0xFFFE && size >= 26) format = bitorder::read(data[pos + 24:2], UShortLE);
		}
		else if (id == "data")
		{
			payload = data[pos:size];
		}
		pos += size + (size & 1);
	}
	if (format < 0 || channels <= 0 || !payload.len) return INVALID_WAV~;
	if (!(format == 1 && (bits == 8 || bits == 16 || bits == 24 || bits == 32)) && !(format == 3 && (bits == 32 || bits == 64))) return UNSUPPORTED_WAV~;

	sz bytes    = bits / 8;
	sz frame    = bytes * channels;
	sz count    = payload.len / frame;
	float[] out = alloc::new_array(allocator, float, count);
	for (sz i = 0; i < count; i++)
	{
		char[] p = payload[i * frame:bytes];
		switch
		{
			case format == 3 && bits == 32: out[i] = bitcast(bitorder::read(p, UIntLE), float);
			case format == 3:               out[i] = (float)bitcast(bitorder::read(p, ULongLE), double);
			case bits == 8:                 out[i] = ((float)p[0] - 128) / 128.0f;
			case bits == 16:                out[i] = (float)bitorder::read(p, ShortLE) / 32768.0f;
			case bits == 24:                out[i] = (float)(((int)p[0] << 8 | (int)p[1] << 16 | (int)p[2] << 24) >> 8) / 8388608.0f;
			default:                        out[i] = (float)((double)bitorder::read(p, IntLE) / 2147483648.0);
		}
	}
	return { sample_rate, out };
}

fn Wav? load_wav(String path, Allocator allocator = mem)
{
	char[] data = file::load(allocator, path)!;
	defer alloc::free(allocator, data);
	return decode_wav(data, allocator);
}