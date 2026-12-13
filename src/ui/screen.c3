module tuner::ui;
import std::math, tuner;

const Rgba BACKGROUND     = { 0x12, 0x14, 0x17, 255 };
const Rgba PANEL          = { 0x1b, 0x1e, 0x23, 255 };
const Rgba GRID           = { 0x2d, 0x32, 0x3b, 255 };
const Rgba TEXT           = { 0xe8, 0xe8, 0xe8, 255 };
const Rgba MUTED          = { 0x8a, 0x91, 0x9c, 255 };
const Rgba IN_TUNE        = { 0x3d, 0xdc, 0x84, 255 };
const Rgba OUT_OF_TUNE    = { 0xff, 0x6b, 0x5b, 255 };
const Rgba TOLERANCE_BAND = { 0x3d, 0xdc, 0x84, 40 };
const Rgba LOCKED         = { 0x3a, 0x41, 0x4c, 255 };

const float HISTORY_RANGE_CENTS = 150;
const float GAUGE_RANGE_CENTS   = 50;

fn Rgba state_color(TuningState state) => state == IN_TUNE ? IN_TUNE : OUT_OF_TUNE;

fn void draw_history(Renderer* r, TunerView* v, Rect area, float unit) @local
{
	r.rect(area, PANEL);
	float cy          = area.y + area.height / 2;
	float cents_to_px = (area.height / 2) / HISTORY_RANGE_CENTS;
	float band        = v.tolerance_in_cents * cents_to_px;
	r.rect({ area.x, cy - band, area.width, 2 * band }, TOLERANCE_BAND);
	for (int c = -100; c <= 100; c += 50) r.rect({ area.x, cy - (float)c * cents_to_px, area.width, 1 }, GRID);
	r.rect({ area.x, cy, area.width, 1 }, MUTED);
	if (!v.has_reading()) return;

	float step = area.width / (HISTORY_LENGTH - 1);
	sz count   = v.history.len();
	Vec2 prev;
	foreach (i, p : v.history)
	{
		float cents = math::clamp(music::ratio_to_cents(p.frequency / v.last.target_frequency), -HISTORY_RANGE_CENTS, HISTORY_RANGE_CENTS);
		Vec2 pos    = { area.x + area.width - (float)(count - 1 - i) * step, cy - cents * cents_to_px };
		if (i > 0) r.line(prev, pos, 1.5f * unit, state_color(p.state));
		prev = pos;
	}
	r.disc(prev, 3.75f * unit, state_color(v.last.state));
}

fn void draw_gauge(Renderer* r, TunerView* v, Rect area, float scale) @local
{
	float cx          = area.x + area.width / 2;
	float bottom      = area.y + area.height;
	float cents_to_px = (area.width / 2) / GAUGE_RANGE_CENTS;
	float band        = v.tolerance_in_cents * cents_to_px;
	r.rect({ area.x, area.y + area.height / 2 - 1, area.width, 2 }, GRID);
	r.rect({ cx - band, area.y, 2 * band, area.height }, TOLERANCE_BAND);
	for (int c = -50; c <= 50; c += 10)
	{
		float tick = c % 50 == 0 ? area.height : area.height / 2;
		r.rect({ cx + (float)c * cents_to_px - 1, area.y + (area.height - tick) / 2, 2, tick }, c == 0 ? TEXT : MUTED);
	}
	r.text("-50", area.x, bottom + 4 * scale, scale, MUTED);
	r.text("+50", area.x + area.width, bottom + 4 * scale, scale, MUTED, RIGHT);
	if (!v.has_reading()) return;
	float cents = math::clamp(v.last.cents, -GAUGE_RANGE_CENTS, GAUGE_RANGE_CENTS);
	Rgba color  = v.is_stale() ? MUTED : state_color(v.last.state);
	float nx    = cx + cents * cents_to_px;
	r.rect({ nx - 2 * scale, area.y - 4 * scale, 4 * scale, area.height + 8 * scale }, color);
}

fn void draw_strings(Renderer* r, TunerView* v, Layout* l) @local
{
	Note[] strings = v.config.instrument.strings;
	float scale    = 2 * l.unit;
	foreach (k, s : strings)
	{
		Rect b      = l.string_button(k, strings.len);
		int note    = s.index();
		bool locked = v.config.locked_note == note;
		bool active = v.has_reading() && !v.is_stale() && v.last.target_note == note;
		r.rect(b, locked ? LOCKED : PANEL);
		Rgba color = active ? state_color(v.last.state) : locked ? TEXT : MUTED;
		r.text(string::tformat("%s", s), b.x + b.width / 2, b.y + (b.height - GLYPH_HEIGHT * scale) / 2, scale, color, CENTER);
		if (active) r.rect({ b.x, b.y + b.height - 3 * l.unit, b.width, 3 * l.unit }, color);
	}
}

<* `safe` is the window area not covered by system bars. *>
fn void draw_tuner(Renderer* r, TunerView* v, Rect safe) => @pool()
{
	Layout l   = layout(safe);
	bool stale = v.is_stale();
	draw_history(r, v, l.history, l.unit);

	int target       = v.target_note();
	float cx         = l.note.x + l.note.width / 2;
	float note_y     = l.note.y;
	float note_scale = l.note_scale;
	if (target != music::NO_NOTE)
	{
		Note n       = music::note_at(target);
		Rgba color   = stale || !v.has_reading() ? MUTED : state_color(v.last.state);
		String label = string::tformat("%s%s", n.pitch.base, n.modifier());
		r.text(label, cx, note_y, note_scale, color, CENTER);
		float right = cx + text_width(label, note_scale) / 2;
		r.text(string::tformat("%d", n.octave), right + note_scale, note_y + GLYPH_HEIGHT * note_scale * 0.6f, note_scale * 0.4f, color);
	}
	else
	{
		r.text("-", cx, note_y, note_scale, MUTED, CENTER);
	}

	float info_y     = l.info_y;
	float info_scale = l.info_scale;
	if (!v.listening)
	{
		r.text("Microphone off", cx, info_y, info_scale, MUTED, CENTER);
	}
	else if (v.has_reading())
	{
		r.text(string::tformat("%+.1f cents", v.last.cents), cx, info_y, info_scale, stale ? MUTED : TEXT, CENTER);
		r.text(string::tformat("%.2f Hz", v.last.frequency), cx, info_y + 12 * info_scale, info_scale, MUTED, CENTER);
	}
	if (target != music::NO_NOTE)
	{
		bool locked = v.is_locked();
		r.text(
			string::tformat("%s %.2f Hz", locked ? "locked to" : "target", v.scale.frequency((float)target)),
			cx,
			info_y + 22 * info_scale,
			info_scale * 0.5f,
			locked ? TEXT : MUTED,
			CENTER
		);
	}

	draw_gauge(r, v, l.gauge, info_scale * 0.75f);
	if (v.config.instrument.strings.len) draw_strings(r, v, &l);

	float footer_text_y = l.mode.y + 4 * l.footer_scale;
	r.text(string::tformat("A4 = %.1f Hz", v.scale.reference_frequency), l.note.x + l.pad, footer_text_y, l.footer_scale, MUTED);
	r.rect(l.mode, PANEL);
	r.text(v.config.instrument.name, l.mode.x + l.mode.width / 2, footer_text_y, l.footer_scale, TEXT, CENTER);
	r.flush();
}