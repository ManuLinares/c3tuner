module tuner::audio @feat(ANDROID) @link("aaudio");
import std::io;

typedef AAudioStreamBuilder = void;
typedef AAudioStream = void;

const int AAUDIO_DIRECTION_INPUT                = 1;
const int AAUDIO_FORMAT_PCM_FLOAT               = 2;
const int AAUDIO_SHARING_MODE_SHARED            = 1;
const int AAUDIO_PERFORMANCE_MODE_LOW_LATENCY   = 12;
const int AAUDIO_INPUT_PRESET_VOICE_RECOGNITION = 6;
const long READ_TIMEOUT_NS                      = 500_000_000;
<* Holds the input that arrives while the reader analyses a window. *>
const int BUFFER_CAPACITY_FRAMES                = 32768;

extern fn int create_stream_builder(AAudioStreamBuilder** builder) @cname("AAudio_createStreamBuilder");
extern fn void builder_set_direction(AAudioStreamBuilder* builder, int direction) @cname("AAudioStreamBuilder_setDirection");
extern fn void builder_set_channel_count(AAudioStreamBuilder* builder, int channels) @cname("AAudioStreamBuilder_setChannelCount");
extern fn void builder_set_format(AAudioStreamBuilder* builder, int format) @cname("AAudioStreamBuilder_setFormat");
extern fn void builder_set_sharing_mode(AAudioStreamBuilder* builder, int mode) @cname("AAudioStreamBuilder_setSharingMode");
extern fn void builder_set_performance_mode(AAudioStreamBuilder* builder, int mode) @cname("AAudioStreamBuilder_setPerformanceMode");
extern fn void builder_set_buffer_capacity(AAudioStreamBuilder* builder, int frames) @cname("AAudioStreamBuilder_setBufferCapacityInFrames");
extern fn void builder_set_input_preset(AAudioStreamBuilder* builder, int preset) @cname("AAudioStreamBuilder_setInputPreset");
extern fn int builder_open_stream(AAudioStreamBuilder* builder, AAudioStream** stream) @cname("AAudioStreamBuilder_openStream");
extern fn int builder_delete(AAudioStreamBuilder* builder) @cname("AAudioStreamBuilder_delete");
extern fn int stream_request_start(AAudioStream* stream) @cname("AAudioStream_requestStart");
extern fn int stream_read(AAudioStream* stream, void* buffer, int frames, long timeout_ns) @cname("AAudioStream_read");
extern fn int stream_get_sample_rate(AAudioStream* stream) @cname("AAudioStream_getSampleRate");
extern fn int stream_close(AAudioStream* stream) @cname("AAudioStream_close");
extern fn ZString convert_result_to_text(int result) @cname("AAudio_convertResultToText");

excuse CAPTURE_OPEN_FAILED, CAPTURE_READ_FAILED;

struct Capture
{
	AAudioStream* stream;
	int rate;
}

fn void? check(int result, String what) @local
{
	if (result >= 0) return;
	io::eprintfn("AAudio %s: %s", what, convert_result_to_text(result));
	return CAPTURE_OPEN_FAILED~;
}

<* Opens at the device's native rate. *>
fn void? Capture.open(&self)
{
	AAudioStreamBuilder* builder;
	check(create_stream_builder(&builder), "create builder")!;
	defer builder_delete(builder);
	builder_set_direction(builder, AAUDIO_DIRECTION_INPUT);
	builder_set_channel_count(builder, 1);
	builder_set_format(builder, AAUDIO_FORMAT_PCM_FLOAT);
	builder_set_sharing_mode(builder, AAUDIO_SHARING_MODE_SHARED);
	builder_set_performance_mode(builder, AAUDIO_PERFORMANCE_MODE_LOW_LATENCY);
	builder_set_input_preset(builder, AAUDIO_INPUT_PRESET_VOICE_RECOGNITION);
	builder_set_buffer_capacity(builder, BUFFER_CAPACITY_FRAMES);
	check(builder_open_stream(builder, &self.stream), "open stream")!;
	defer catch self.close();
	check(stream_request_start(self.stream), "start")!;
	self.rate = stream_get_sample_rate(self.stream);
}

fn int Capture.sample_rate(&self) => self.rate;

fn void? Capture.read(&self, float[] buffer)
{
	while (buffer.len)
	{
		int got = stream_read(self.stream, buffer.ptr, (int)buffer.len, READ_TIMEOUT_NS);
		if (got < 0)
		{
			io::eprintfn("AAudio read: %s", convert_result_to_text(got));
			return CAPTURE_READ_FAILED~;
		}
		buffer = buffer[got..];
	}
}

fn void Capture.close(&self)
{
	if (self.stream) stream_close(self.stream);
	*self = {};
}