module tuner::ui;
import std::io, std::math, std::collections::list;

alias Rgba = char[<4>];

struct Vertex
{
	Vec2 pos;
	Vec2 uv;
	Rgba color;
}

enum Align
{
	LEFT,
	CENTER,
	RIGHT,
}

const ZString SHADER_HEADER = "#version 300 es\nprecision mediump float;\n";

const ZString VERTEX_SHADER = `
layout(location = 0) in vec2 a_pos;
layout(location = 1) in vec2 a_uv;
layout(location = 2) in vec4 a_color;
uniform vec2 u_size;
out vec2 v_uv;
out vec4 v_color;
void main() {
	v_uv = a_uv;
	v_color = a_color;
	gl_Position = vec4(a_pos.x / u_size.x * 2.0 - 1.0, 1.0 - a_pos.y / u_size.y * 2.0, 0.0, 1.0);
}`;

const ZString FRAGMENT_SHADER = `
in vec2 v_uv;
in vec4 v_color;
uniform sampler2D u_tex;
out vec4 frag_color;
void main() {
	frag_color = vec4(v_color.rgb, v_color.a * texture(u_tex, v_uv).a);
}`;

excuse SHADER_FAILED;

<* Batches textured triangles in pixel coordinates (origin top left) into one draw call per frame. *>
struct Renderer
{
	uint program;
	uint vao;
	uint vbo;
	uint texture;
	int u_size;
	List{Vertex} vertices;
	float width;
	float height;
}

fn uint? compile_shader(uint kind, ZString body) @local
{
	uint shader        = gl::create_shader(kind);
	ZString[2] sources = { SHADER_HEADER, body };
	gl::shader_source(shader, 2, &sources, null);
	gl::compile_shader(shader);
	int ok;
	gl::get_shaderiv(shader, gl::COMPILE_STATUS, &ok);
	if (ok) return shader;
	char[1024] log;
	int len;
	gl::get_shader_info_log(shader, log.len, &len, &log);
	io::eprintfn("Shader compile error: %s", (String)log[:len]);
	return SHADER_FAILED~;
}

<* Needs a current OpenGL ES 3 context. *>
fn void? Renderer.init(&self)
{
	*self = {};
	uint vs = compile_shader(gl::VERTEX_SHADER, VERTEX_SHADER)!;
	uint fs = compile_shader(gl::FRAGMENT_SHADER, FRAGMENT_SHADER)!;
	self.program = gl::create_program();
	gl::attach_shader(self.program, vs);
	gl::attach_shader(self.program, fs);
	gl::link_program(self.program);
	gl::delete_shader(vs);
	gl::delete_shader(fs);
	int ok;
	gl::get_programiv(self.program, gl::LINK_STATUS, &ok);
	if (!ok) return SHADER_FAILED~;
	self.u_size = gl::get_uniform_location(self.program, "u_size");

	@pool()
	{
		gl::gen_textures(1, &self.texture);
		gl::bind_texture(gl::TEXTURE_2D, self.texture);
		gl::tex_image_2d(gl::TEXTURE_2D, 0, (int)gl::RGBA, ATLAS_SIZE, ATLAS_SIZE, 0, gl::RGBA, gl::UNSIGNED_BYTE, font_atlas(tmem).ptr);
	};
	gl::tex_parameteri(gl::TEXTURE_2D, gl::TEXTURE_MIN_FILTER, (int)gl::NEAREST);
	gl::tex_parameteri(gl::TEXTURE_2D, gl::TEXTURE_MAG_FILTER, (int)gl::NEAREST);
	gl::tex_parameteri(gl::TEXTURE_2D, gl::TEXTURE_WRAP_S, (int)gl::CLAMP_TO_EDGE);
	gl::tex_parameteri(gl::TEXTURE_2D, gl::TEXTURE_WRAP_T, (int)gl::CLAMP_TO_EDGE);

	gl::gen_vertex_arrays(1, &self.vao);
	gl::gen_buffers(1, &self.vbo);
	gl::bind_vertex_array(self.vao);
	gl::bind_buffer(gl::ARRAY_BUFFER, self.vbo);
	gl::enable_vertex_attrib_array(0);
	gl::vertex_attrib_pointer(0, 2, gl::FLOAT, false, Vertex::size, (void*)(uptr)$reflect(Vertex.pos).offset);
	gl::enable_vertex_attrib_array(1);
	gl::vertex_attrib_pointer(1, 2, gl::FLOAT, false, Vertex::size, (void*)(uptr)$reflect(Vertex.uv).offset);
	gl::enable_vertex_attrib_array(2);
	gl::vertex_attrib_pointer(2, 4, gl::UNSIGNED_BYTE, true, Vertex::size, (void*)(uptr)$reflect(Vertex.color).offset);
	gl::bind_vertex_array(0);
	self.vertices.init(mem, 4096);
}

fn void Renderer.free(&self) => self.vertices.free();

fn void Renderer.begin(&self, int width, int height, Rgba background)
{
	self.width = (float)width;
	self.height = (float)height;
	gl::viewport(0, 0, width, height);
	gl::clear_color(background.r / 255.0f, background.g / 255.0f, background.b / 255.0f, 1);
	gl::clear(gl::COLOR_BUFFER_BIT);
	self.vertices.clear();
}

fn void Renderer.flush(&self)
{
	if (!self.vertices.len()) return;
	gl::enable(gl::BLEND);
	gl::blend_func(gl::SRC_ALPHA, gl::ONE_MINUS_SRC_ALPHA);
	gl::use_program(self.program);
	gl::uniform2f(self.u_size, self.width, self.height);
	gl::active_texture(gl::TEXTURE0);
	gl::bind_texture(gl::TEXTURE_2D, self.texture);
	gl::bind_vertex_array(self.vao);
	gl::bind_buffer(gl::ARRAY_BUFFER, self.vbo);
	Vertex[] v = self.vertices.array_view();
	gl::buffer_data(gl::ARRAY_BUFFER, v.len * Vertex::size, v.ptr, gl::STREAM_DRAW);
	gl::draw_arrays(gl::TRIANGLES, 0, (int)v.len);
	gl::bind_vertex_array(0);
	self.vertices.clear();
	uint err = gl::get_error();
	if (err) io::eprintfn("GL error 0x%x", err);
}

fn void Renderer.quad(&self, Vec2 a, Vec2 b, Vec2 c, Vec2 d, Rgba color, Vec2 uv_a = WHITE_UV, Vec2 uv_c = WHITE_UV)
{
	Vec2 uv_b = { uv_c.x, uv_a.y };
	Vec2 uv_d = { uv_a.x, uv_c.y };
	self.vertices.push({ a, uv_a, color });
	self.vertices.push({ b, uv_b, color });
	self.vertices.push({ c, uv_c, color });
	self.vertices.push({ a, uv_a, color });
	self.vertices.push({ c, uv_c, color });
	self.vertices.push({ d, uv_d, color });
}

fn void Renderer.rect(&self, Rect r, Rgba color)
{
	Vec2 end = r.origin + r.size;
	self.quad(r.origin, { end.x, r.y }, end, { r.x, end.y }, color);
}

fn void Renderer.line(&self, Vec2 from, Vec2 to, float thickness, Rgba color)
{
	Vec2 d    = to - from;
	float len = d.length();
	if (len == 0) return;
	Vec2 n = (Vec2){ -d.y, d.x } / len * thickness * 0.5f;
	self.quad(from + n, to + n, to - n, from - n, color);
}

fn void Renderer.disc(&self, Vec2 center, float radius, Rgba color)
{
	const int SEGMENTS = 32;
	Vec2 prev          = { center.x + radius, center.y };
	for (int i = 1; i <= SEGMENTS; i++)
	{
		float a = (float)i / SEGMENTS * 2 * (float)math::PI;
		Vec2 p  = center + (Vec2){ math::cos(a), math::sin(a) } * radius;
		self.vertices.push({ center, WHITE_UV, color });
		self.vertices.push({ prev, WHITE_UV, color });
		self.vertices.push({ p, WHITE_UV, color });
		prev = p;
	}
}

fn float text_width(String text, float scale) => text.len ? ((float)text.len * GLYPH_ADVANCE - 1) * scale : 0;

<* Draws `text` with its top edge at `y`; `scale` is pixels per font pixel. *>
fn void Renderer.text(&self, String text, float x, float y, float scale, Rgba color, Align align = LEFT)
{
	scale = math::max(1.0f, math::round(scale));
	switch (align)
	{
		case LEFT:   break;
		case CENTER: x -= math::round(text_width(text, scale) / 2);
		case RIGHT:  x -= text_width(text, scale);
	}
	Vec2 pos  = { math::round(x), math::round(y) };
	Vec2 size = { GLYPH_WIDTH, GLYPH_HEIGHT };
	foreach (ch : text)
	{
		if (ch > ' ')
		{
			Vec2 uv  = glyph_uv(ch);
			Vec2 end = pos + size * scale;
			self.quad(pos, { end.x, pos.y }, end, { pos.x, end.y }, color, uv, uv + size / ATLAS_SIZE);
		}
		pos.x += GLYPH_ADVANCE * scale;
	}
}