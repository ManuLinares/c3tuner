module tuner::ui;
import std::collections::ringbuffer, tuner;

const int HISTORY_LENGTH        = 32;
const float STALE_AFTER_SECONDS = 1.0f;

struct HistoryPoint
{
	float frequency;
	TuningState state;
}

<* What the screen shows: the tuning choice and the recent evaluations. *>
struct TunerView
{
	TuningConfig config;
	Scale scale;
	float tolerance_in_cents;
	bool listening;
	Evaluation last;
	double seconds_since_update;
	RingBuffer{HistoryPoint, HISTORY_LENGTH + 1} history;
}

fn void TunerView.init(&self, float tolerance_in_cents, TuningConfig config)
{
	*self = { .tolerance_in_cents = tolerance_in_cents };
	self.set_config(config);
}

<* Starts over: earlier readings refer to the previous targets. *>
fn void TunerView.set_config(&self, TuningConfig config)
{
	self.config = config;
	self.scale = { config.reference_frequency };
	self.last = { .target_note = music::NO_NOTE };
	self.history.clear();
}

fn void TunerView.push(&self, Evaluation e)
{
	if (!e.has_target()) return;
	self.last = e;
	self.seconds_since_update = 0;
	self.history.push({ e.frequency, e.state });
}

fn bool TunerView.has_reading(&self) => self.last.has_target();
fn bool TunerView.is_stale(&self) => self.seconds_since_update > STALE_AFTER_SECONDS;
fn bool TunerView.is_locked(&self) => self.config.locked_note != music::NO_NOTE;

<* The note being tuned to: the locked one, else the last detected one. *>
fn int TunerView.target_note(&self) => self.is_locked() ? self.config.locked_note : self.last.target_note;
