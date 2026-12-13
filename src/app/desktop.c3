module tuner::app @feat(LINUX) @link("GLESv2");
import std::io, std::gfx, std::math, tuner;

<* Runs the tuner in a window until it is closed. Returns the process exit code. *>
fn int run_desktop(float reference_frequency)
{
	if (catch err = gfx::init("c3tuner", { .init_opengl = true }))
	{
		io::eprintfn("Cannot initialise windowing: %s", err);
		return 1;
	}
	defer gfx::finalize();

	GfxGlHints* hints = gfx::get_global_opengl_hints();
	hints.profile = ES;
	hints.major = 3;
	hints.minor = 0;
	hints.depth = 0;
	GfxWindow*? created = gfx::create_window("c3tuner", 100, 100, 420, 760, { .focus, .open_gl });
	if (catch err = created)
	{
		io::eprintfn("Cannot create window: %s", err);
		return 1;
	}
	GfxWindow* win = created;
	defer win.destroy();
	gfx::set_current_opengl_window(win);
	win.set_opengl_swap_interval(1);

	App app;
	if (catch app.init(reference_frequency)) return 1;
	defer app.free();
	if (catch app.start_audio()) return 1;

	while (!win.should_close())
	{
		GfxPoint size   = win.get_size();
		GfxPoint pixels = win.get_size_in_pixels();
		while (try ev = gfx::poll(win))
		{
			switch (ev.type)
			{
				case KEY_PRESSED:
					GfxKey key = ev.key.value.to_mapped();
					switch (key)
					{
						case GfxKey.UP:                app.change_reference(1);
						case GfxKey.DOWN:              app.change_reference(-1);
						case GfxKey.ESCAPE:            win.set_should_close(true);
						case GfxKey.G:                 app.next_instrument();
						case GfxKey.NUM1..GfxKey.NUM9: app.toggle_string((sz)key - (sz)GfxKey.NUM1);
						default:                       break;
					}
				case MOUSE_BUTTON_PRESSED:
					if (ev.button.value != LEFT || !size.x || !size.y) break;
					app.tap((Vec2)win.get_mouse() * (Vec2)pixels / (Vec2)size);
				default:
					break;
			}
		}
		app.frame(pixels.x, pixels.y);
		win.swap_opengl_buffers();
	}
	return 0;
}