module tuner::app::android @feat(ANDROID);
import std::io;

const CInt EGL_NONE                   = 0x3038;
const CInt EGL_RED_SIZE               = 0x3024;
const CInt EGL_GREEN_SIZE             = 0x3023;
const CInt EGL_BLUE_SIZE              = 0x3022;
const CInt EGL_SURFACE_TYPE           = 0x3033;
const CInt EGL_WINDOW_BIT             = 0x0004;
const CInt EGL_RENDERABLE_TYPE        = 0x3040;
const CInt EGL_OPENGL_ES3_BIT         = 0x0040;
const CInt EGL_CONTEXT_CLIENT_VERSION = 0x3098;

extern fn void* egl_get_display(void* native_display) @cname("eglGetDisplay");
extern fn CUInt egl_initialize(void* display, CInt* major, CInt* minor) @cname("eglInitialize");
extern fn CUInt egl_terminate(void* display) @cname("eglTerminate");
extern fn CUInt egl_choose_config(void* display, CInt* attribs, void** configs, CInt size, CInt* count) @cname("eglChooseConfig");
extern fn void* egl_create_context(void* display, void* config, void* share, CInt* attribs) @cname("eglCreateContext");
extern fn CUInt egl_destroy_context(void* display, void* context) @cname("eglDestroyContext");
extern fn void* egl_create_window_surface(void* display, void* config, void* window, CInt* attribs) @cname("eglCreateWindowSurface");
extern fn CUInt egl_destroy_surface(void* display, void* surface) @cname("eglDestroySurface");
extern fn CUInt egl_make_current(void* display, void* draw, void* read, void* context) @cname("eglMakeCurrent");
extern fn CUInt egl_swap_buffers(void* display, void* surface) @cname("eglSwapBuffers");
extern fn CUInt egl_swap_interval(void* display, CInt interval) @cname("eglSwapInterval");

excuse EGL_FAILED;

<* An OpenGL ES 3 context and the window surface it draws to, if any. *>
struct Egl
{
	void* display;
	void* config;
	void* context;
	void* surface;
}

fn void? Egl.init(&self)
{
	*self = { .display = egl_get_display(null) };
	if (!self.display || !egl_initialize(self.display, null, null)) return EGL_FAILED~;
	defer catch self.free();
	CInt[*] config_attribs = {
		EGL_RENDERABLE_TYPE, EGL_OPENGL_ES3_BIT, EGL_SURFACE_TYPE, EGL_WINDOW_BIT, EGL_RED_SIZE, 8, EGL_GREEN_SIZE, 8, EGL_BLUE_SIZE, 8, EGL_NONE
	};
	CInt count;
	if (!egl_choose_config(self.display, &config_attribs, &self.config, 1, &count) || count < 1) return EGL_FAILED~;
	CInt[*] context_attribs = { EGL_CONTEXT_CLIENT_VERSION, 3, EGL_NONE };
	self.context = egl_create_context(self.display, self.config, null, &context_attribs);
	if (!self.context) return EGL_FAILED~;
}

fn void Egl.free(&self)
{
	self.set_window(null);
	if (self.context) egl_destroy_context(self.display, self.context);
	if (self.display) egl_terminate(self.display);
	*self = {};
}

<* Drop the current surface and, for a non-null window, make one for it current. *>
fn void Egl.set_window(&self, ANativeWindow* window)
{
	if (!self.display) return;
	egl_make_current(self.display, null, null, null);
	if (self.surface) egl_destroy_surface(self.display, self.surface);
	self.surface = null;
	if (!window) return;
	self.surface = egl_create_window_surface(self.display, self.config, window, null);
	if (!self.surface || !egl_make_current(self.display, self.surface, self.surface, self.context))
	{
		io::eprintn("Cannot create the EGL window surface.");
		return;
	}
	egl_swap_interval(self.display, 1);
}

fn void Egl.swap(&self)
{
	egl_swap_buffers(self.display, self.surface);
}