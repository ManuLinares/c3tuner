module tuner::analysis;
import tuner;

<* How far towards the next target a frequency must move before the target changes. *>
const float RELATIVE_DEVIATION_FOR_CHANGING_TARGET = 0.6f;
<* A target is kept within this many cents, unless that reaches into a neighbour's tolerance. *>
const float MINIMUM_CENT_DEVIATION_BEFORE_CHANGING_TARGET = 20.0f;

<*
 Frequency range in which `note` stays the target, given the neighbouring targets; a missing
 neighbour leaves that side open.
*>
fn float[2] keep_range(Scale* scale, int note, int lower, int upper, float tolerance_in_cents) @local
{
	const float R  = RELATIVE_DEVIATION_FOR_CHANGING_TARGET;
	float center   = scale.frequency((float)note);
	float[2] range = { 0, float::max };
	if (lower != music::NO_NOTE)
	{
		float cents_to_lower = music::ratio_to_cents(center / scale.frequency((float)lower)) - tolerance_in_cents;
		range[0] = min(
			scale.frequency((float)note + R * (float)(lower - note)),
			center / music::cents_to_ratio(min(MINIMUM_CENT_DEVIATION_BEFORE_CHANGING_TARGET, cents_to_lower))
		);
	}
	if (upper != music::NO_NOTE)
	{
		float cents_to_upper = music::ratio_to_cents(scale.frequency((float)upper) / center) - tolerance_in_cents;
		range[1] = max(
			scale.frequency((float)note + R * (float)(upper - note)),
			center * music::cents_to_ratio(min(MINIMUM_CENT_DEVIATION_BEFORE_CHANGING_TARGET, cents_to_upper))
		);
	}
	return range;
}

<*
 The note index to tune `frequency` to: any note if `strings` is empty, otherwise the closest of
 `strings` (ascending). `previous` is kept while the frequency stays near it.
*>
fn int target_note(Scale* scale, float frequency, int previous, float tolerance_in_cents, Note[] strings)
{
	if (!strings.len)
	{
		if (previous != music::NO_NOTE)
		{
			float[2] range = keep_range(scale, previous, previous - 1, previous + 1, tolerance_in_cents);
			if (frequency >= range[0] && frequency <= range[1]) return previous;
		}
		return scale.closest_note_index(frequency);
	}
	foreach (k, s : strings)
	{
		if (s.index() != previous) continue;
		int lower      = k > 0 ? strings[k - 1].index() : music::NO_NOTE;
		int upper      = k + 1 < strings.len ? strings[k + 1].index() : music::NO_NOTE;
		float[2] range = keep_range(scale, previous, lower, upper, tolerance_in_cents);
		if (frequency >= range[0] && frequency <= range[1]) return previous;
	}
	float exact = scale.note_index(frequency);
	sz i        = 0;
	while (i < strings.len && (float)strings[i].index() < exact) i++;
	if (i == 0) return strings[0].index();
	if (i == strings.len) return strings[^1].index();
	int below = strings[i - 1].index();
	int above = strings[i].index();
	return exact - (float)below < (float)above - exact ? below : above;
}