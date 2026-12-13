module tuner @feat(LINUX);
import std::io;

const String USAGE = `Usage: c3tuner [options]
  -h, --help         Show this help
  -w, --wav FILE     Analyse a WAV file and print detections (no GUI)
      --a4 HZ        Reference frequency for A4 (default 440)
  -v, --verbose      Print rejected analysis windows too`;

struct Options
{
	String wav_path;
	float reference_frequency;
	bool verbose;
}

excuse HELP_REQUESTED, BAD_ARGUMENT;

fn Options? parse_options(String[] args)
{
	Options o = { .reference_frequency = analysis::DEFAULT_TUNING.reference_frequency };
	for (sz i = 1; i < args.len; i++)
	{
		switch (args[i])
		{
			case "-h":
			case "--help":
				io::printn(USAGE);
				return HELP_REQUESTED~;
			case "-v":
			case "--verbose":
				o.verbose = true;
			case "-w":
			case "--wav":
				if (++i == args.len) return BAD_ARGUMENT~;
				o.wav_path = args[i];
			case "--a4":
				if (++i == args.len) return BAD_ARGUMENT~;
				o.reference_frequency = args[i].to_float() ?? BAD_ARGUMENT~!;
			default:
				return BAD_ARGUMENT~;
		}
	}
	return o;
}

fn int analyse_wav(Options* o)
{
	Wav? w = audio::load_wav(o.wav_path);
	if (catch err = w)
	{
		io::eprintfn("Cannot read '%s': %s", o.wav_path, err);
		return 1;
	}
	defer w.free();
	io::printfn("%s: %d Hz, %d samples (%.2f s)", o.wav_path, w.sample_rate, w.samples.len, (double)w.samples.len / w.sample_rate);

	TuningConfig config = analysis::DEFAULT_TUNING;
	config.reference_frequency = o.reference_frequency;
	Detector detector;
	detector.init(analysis::DEFAULT_SETTINGS, config, w.sample_rate);
	defer detector.free();

	int count;
	detector.@feed(w.samples; Evaluation e, PitchResult* r)
	{
		count++;
		double t = (double)e.start_index / w.sample_rate;
		if (e.has_target())
		{
			io::printfn(
				"%7.3fs  raw %9.3f Hz  smooth %9.3f Hz  %-4s %+6.1f ct  %s",
				t,
				e.raw_frequency,
				e.frequency,
				string::tformat("%s", music::note_at(e.target_note)),
				e.cents,
				e.state
			);
		}
		else if (o.verbose)
		{
			io::printfn("%7.3fs  raw %9.3f Hz  (rejected: noise %.3f, harmonic energy %.3f)", t, e.raw_frequency, r.noise(), r.energy.relative);
		}
	};
	io::printfn("%d evaluations", count);
	return 0;
}

fn int main(String[] args)
{
	Options? o = parse_options(args);
	if (catch err = o)
	{
		if (err == HELP_REQUESTED) return 0;
		io::eprintfn("Invalid arguments.\n%s", USAGE);
		return 1;
	}
	if (o.wav_path) return analyse_wav(&o);
	return app::run_desktop(o.reference_frequency);
}