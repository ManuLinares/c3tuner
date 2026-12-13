module tuner::eval_test;
import tuner;

const Note E2 = { E, 2 };
const Note A2 = { A, 2 };

fn void string_target_is_nearest_string() @test
{
	Scale scale    = { 440 };
	Note[] strings = Instrument.GUITAR.strings;
	int e2         = E2.index();
	int a2         = A2.index();
	float midpoint = (float)(e2 + a2) / 2;
	assert(analysis::target_note(&scale, 82.4f, music::NO_NOTE, 5, strings) == e2);
	assert(analysis::target_note(&scale, 30.0f, music::NO_NOTE, 5, strings) == e2);
	assert(analysis::target_note(&scale, 1000.0f, music::NO_NOTE, 5, strings) == strings[^1].index());
	assert(analysis::target_note(&scale, scale.frequency(midpoint - 0.1f), music::NO_NOTE, 5, strings) == e2);
	assert(analysis::target_note(&scale, scale.frequency(midpoint + 0.1f), music::NO_NOTE, 5, strings) == a2);
}

fn void string_target_keeps_previous_within_hysteresis() @test
{
	Scale scale         = { 440 };
	Note[] strings      = Instrument.GUITAR.strings;
	int e2              = E2.index();
	int a2              = A2.index();
	float switch_point  = (float)e2 + analysis::RELATIVE_DEVIATION_FOR_CHANGING_TARGET * (float)(a2 - e2);
	float past_midpoint = (float)(e2 + a2) / 2 + 0.1f;
	assert(analysis::target_note(&scale, scale.frequency(past_midpoint), e2, 5, strings) == e2);
	assert(analysis::target_note(&scale, scale.frequency(switch_point + 0.1f), e2, 5, strings) == a2);
	assert(analysis::target_note(&scale, 20.0f, e2, 5, strings) == e2);
}

fn void chromatic_target_is_nearest_note() @test
{
	Scale scale  = { 440 };
	int g_sharp3 = ((Note){ G_SHARP, 3 }).index();
	assert(analysis::target_note(&scale, scale.frequency((float)g_sharp3), music::NO_NOTE, 5, {}) == g_sharp3);
}

fn void note_names_round_trip() @test
{
	for (int i = -48; i <= 48; i++) assert(music::note_at(i).index() == i, "note %d", i);
	assert(string::tformat("%s", music::note_at(1)) == "A#4");
	assert(string::tformat("%s", music::note_at(-29)) == "E2");
}

fn void instruments_cycle() @test
{
	assert(Instrument.CHROMATIC.next() == GUITAR);
	assert(Instrument.GUITAR.next() == CHROMATIC);
}