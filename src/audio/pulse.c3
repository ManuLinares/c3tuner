module tuner::audio @feat(LINUX) @link("pulse-simple", "pulse");
import std::io;

typedef PaSimple = void;

struct PaSampleSpec
{
	CInt format;
	uint rate;
	char channels;
}

struct PaBufferAttr
{
	uint maxlength;
	uint tlength;
	uint prebuf;
	uint minreq;
	uint fragsize;
}

const CInt PA_STREAM_RECORD    = 2;
const CInt PA_SAMPLE_FLOAT32LE = 5;
const int SAMPLE_RATE          = 48000;

extern fn PaSimple* pa_simple_new(ZString server, ZString name, CInt dir, ZString dev, ZString stream_name, PaSampleSpec* ss, void* map, PaBufferAttr* attr, CInt* error);
extern fn void pa_simple_free(PaSimple* s);
extern fn CInt pa_simple_read(PaSimple* s, void* data, sz bytes, CInt* error);
extern fn ZString pa_strerror(CInt error);

excuse CAPTURE_OPEN_FAILED, CAPTURE_READ_FAILED;

struct Capture
{
	PaSimple* stream;
	int rate;
}

fn void? Capture.open(&self)
{
	PaSampleSpec spec = { PA_SAMPLE_FLOAT32LE, SAMPLE_RATE, 1 };
	uint fragment     = (uint)(SAMPLE_RATE / 50) * float::size;
	PaBufferAttr attr = { uint::max, uint::max, uint::max, uint::max, fragment };
	CInt error;
	self.stream = pa_simple_new(null, "c3tuner", PA_STREAM_RECORD, null, "Tuner input", &spec, null, &attr, &error);
	if (!self.stream)
	{
		io::eprintfn("PulseAudio: %s", pa_strerror(error));
		return CAPTURE_OPEN_FAILED~;
	}
	self.rate = SAMPLE_RATE;
}

fn int Capture.sample_rate(&self) => self.rate;

fn void? Capture.read(&self, float[] buffer)
{
	CInt error;
	if (pa_simple_read(self.stream, buffer.ptr, buffer.len * float::size, &error) < 0)
	{
		io::eprintfn("PulseAudio: %s", pa_strerror(error));
		return CAPTURE_READ_FAILED~;
	}
}

fn void Capture.close(&self)
{
	if (self.stream) pa_simple_free(self.stream);
	*self = {};
}