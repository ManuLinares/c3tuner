module tuner::app::android @feat(ANDROID);
import libc, std::os, std::os::android, std::thread;

extern fn CInt dup2(CInt fd, CInt fd2) @cname("dup2") @local;

fn int forward_lines_to_log(void* arg) @local
{
	Fd fd = (Fd)(iptr)arg;
	char[1024] line;
	sz len;
	char[256] chunk;
	while (true)
	{
		sz n = libc::read(fd, &chunk, chunk.len);
		if (n <= 0) return 0;
		foreach (c : chunk[:n])
		{
			if (c != '\n' && len < line.len - 1)
			{
				line[len++] = c;
				continue;
			}
			line[len] = 0;
			android::log_write(ANDROID_LOG_INFO, "c3tuner", (ZString)&line);
			len = 0;
			if (c != '\n') line[len++] = c;
		}
	}
}

bool stdio_redirected @local;

<* Send stdout and stderr to logcat (`adb logcat -s c3tuner`). *>
fn void redirect_stdio_to_log()
{
	if (stdio_redirected) return;
	CInt[2] fds;
	if (posix::pipe(&fds) != 0) return;
	libc::setvbuf(libc::stdout(), null, libc::_IOLBF, 0);
	libc::setvbuf(libc::stderr(), null, libc::_IONBF, 0);
	dup2(fds[1], 1);
	dup2(fds[1], 2);
	Thread reader;
	if (catch reader.create(&forward_lines_to_log, (void*)(iptr)fds[0])) return;
	(void)reader.detach();
	stdio_redirected = true;
}