module tuner::ui;
import std::math, tuner;

<* Screen areas, shared by drawing and tap handling. *>
struct Layout
{
	float unit;
	float pad;
	Rect history;
	Rect note;
	float note_scale;
	float info_y;
	float info_scale;
	Rect gauge;
	Rect strings;
	Rect mode;
	float footer_scale;
}

<*
 `safe` is the window area not covered by system bars. Portrait stacks the history above the
 readings; landscape puts the history on the left and the readings on the right.
*>
fn Layout layout(Rect safe)
{
	float unit     = math::max(1.0f, math::min(safe.width, safe.height) / 320);
	float pad      = 12 * unit;
	Layout l       = { .unit = unit, .pad = pad };
	bool landscape = safe.width > safe.height;
	Rect column    = safe;
	float top;
	if (landscape)
	{
		column = { safe.x + safe.width / 2, safe.y, safe.width / 2, safe.height };
		l.history = { safe.x + pad, safe.y + pad, column.x - safe.x - 1.5f * pad, safe.height - 2 * pad };
		top = safe.y + pad;
	}
	else
	{
		l.history = { safe.x + pad, safe.y + pad, safe.width - 2 * pad, safe.height * 0.36f };
		top = l.history.y + l.history.height + pad;
	}
	float x = column.x + pad;
	float w = column.width - 2 * pad;
	l.note_scale = math::max(4.0f, math::min(column.width / 40, safe.height / (landscape ? 36 : 24)));
	l.note = { column.x, top, column.width, GLYPH_HEIGHT * l.note_scale };
	l.info_scale = 2 * l.unit;
	l.info_y = l.note.y + (GLYPH_HEIGHT + 3) * l.note_scale;
	l.gauge = { x + pad, l.info_y + 34 * l.info_scale, w - 2 * pad, 18 * l.unit };
	l.strings = { x, l.gauge.y + l.gauge.height + 22 * l.unit, w, 36 * l.unit };
	l.footer_scale = 1.5f * l.unit;
	float label_width = 0;
	foreach (i : Instrument::values) label_width = math::max(label_width, text_width(i.name, l.footer_scale));
	float button_w = label_width + 8 * l.footer_scale;
	float button_h = (GLYPH_HEIGHT + 8) * l.footer_scale;
	l.mode = { safe.x + safe.width - pad - button_w, safe.y + safe.height - pad - button_h, button_w, button_h };
	return l;
}

<*
 Button `k` of a row of `count` equal string buttons.
 @require k >= 0 && k < count
*>
fn Rect Layout.string_button(&self, sz k, sz count)
{
	float gap = 6 * self.unit;
	float w   = (self.strings.width - gap * (float)(count - 1)) / (float)count;
	return { self.strings.x + (float)k * (w + gap), self.strings.y, w, self.strings.height };
}