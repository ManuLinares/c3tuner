module tuner::music;
import std::io, std::math;

fn float ratio_to_cents(float ratio) => 1200.0f * math::log2(ratio);
fn float cents_to_ratio(float cents) => math::pow(2.0f, cents / 1200.0f);

<* The ordinal is the number of semitones above C. *>
enum PitchClass : (String base, bool sharp)
{
	C       { "C", false },
	C_SHARP { "C", true },
	D       { "D", false },
	D_SHARP { "D", true },
	E       { "E", false },
	F       { "F", false },
	F_SHARP { "F", true },
	G       { "G", false },
	G_SHARP { "G", true },
	A       { "A", false },
	A_SHARP { "A", true },
	B       { "B", false },
}

<* Note index 0 is A4, the note the scale's reference frequency belongs to. *>
struct Note (Printable)
{
	PitchClass pitch;
	int octave;
}

const int NOTES_PER_OCTAVE = 12;
const Note REFERENCE_NOTE  = { A, 4 };

fn Note note_at(int index)
{
	int absolute = index + (int)REFERENCE_NOTE.pitch.ordinal;
	int octave   = REFERENCE_NOTE.octave + (int)math::floor((float)absolute / (float)NOTES_PER_OCTAVE);
	return { PitchClass::from_ordinal(absolute - (octave - REFERENCE_NOTE.octave) * NOTES_PER_OCTAVE), octave };
}

fn int Note.index(self)
{
	return (self.octave - REFERENCE_NOTE.octave) * NOTES_PER_OCTAVE + (int)self.pitch.ordinal - (int)REFERENCE_NOTE.pitch.ordinal;
}

fn String Note.modifier(self) => self.pitch.sharp ? "#" : "";

fn sz? Note.to_format(&self, Formatter* f) @dynamic => f.printf("%s%s%d", self.pitch.base, self.modifier(), self.octave);

<* `strings` lowest first; without strings any note is a target. *>
enum Instrument : (String name, Note[] strings)
{
	CHROMATIC { "CHROMATIC", {} },
	GUITAR    { "GUITAR", { { E, 2 }, { A, 2 }, { D, 3 }, { G, 3 }, { B, 3 }, { E, 4 } } },
}

fn Instrument Instrument.next(self) => Instrument::from_ordinal(((sz)self.ordinal + 1) % Instrument::values.len);

const int NO_NOTE = int::min;

<* Twelve-tone equal temperament. *>
struct Scale
{
	float reference_frequency;
}

fn float Scale.frequency(&self, float note_index)
{
	return self.reference_frequency * math::pow(2.0f, note_index / (float)NOTES_PER_OCTAVE);
}

fn float Scale.note_index(&self, float frequency)
{
	return (float)NOTES_PER_OCTAVE * math::log2(frequency / self.reference_frequency);
}

fn int Scale.closest_note_index(&self, float frequency) => (int)math::round(self.note_index(frequency));
