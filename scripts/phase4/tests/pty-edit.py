# SPDX-License-Identifier: 0BSD
#
# Drive an interactive /bin/sh on a pseudo-terminal and use the line editor in
# emacs mode and in vi mode, with a clear-screen key in the middle of a line.
# oksh is built without curses, so the redraw writes a newline instead of the
# terminal's clear-screen string (patch 0001); the edited line must still run.
# Prints "ok:" and "FAIL:" lines and exits with the number of failures.
import os
import pty
import select
import sys
import time

fails = 0


def session(keys):
    """Run /bin/sh -i, send the key strings in order, return everything read."""
    pid, fd = pty.fork()
    if pid == 0:
        os.environ["TERM"] = "xterm"
        os.environ["PS1"] = "P$ "
        os.environ.pop("ENV", None)
        os.execv("/bin/sh", ["sh", "-i"])
    out = b""

    def drain(t):
        nonlocal out
        end = time.time() + t
        while time.time() < end:
            r, _, _ = select.select([fd], [], [], 0.1)
            if r:
                try:
                    d = os.read(fd, 4096)
                except OSError:
                    return
                if not d:
                    return
                out += d

    drain(0.5)
    for k in keys:
        os.write(fd, k.encode())
        drain(0.4)
    os.write(fd, b"exit\r")
    drain(0.5)
    try:
        os.waitpid(pid, 0)
    except OSError:
        pass
    return out.decode("latin-1")


def check(name, keys, want):
    global fails
    out = session(keys)
    # The result of the command is a line of its own that starts after "\r\n".
    lines = [x.strip("\r") for x in out.split("\n")]
    if want in lines:
        print("ok: " + name)
    else:
        print("FAIL: " + name)
        print("    got: " + repr(out))
        fails += 1


check("emacs mode: line edited after ^L", ["set -o emacs\r", "echo a", "\x0c", "b\r"], "ab")
check("emacs mode: ^A and ^E move", ["set -o emacs\r", "echo b", "\x01", "\x06\x06\x06\x06\x06", "\x05", "c\r"], "bc")
check("vi mode: line edited after ^L", ["set -o vi\r", "echo x", "\x1b", "\x0c", "A y\r"], "x y")
check("vi mode: x deletes a character", ["set -o vi\r", "echo xyz", "\x1b", "x", "\r"], "xy")
check("history: the previous command is found (emacs ^P)", ["set -o emacs\r", "echo h1\r", "\x10", "\r"], "h1")
check("a command that fails does not end the shell", ["false\r", "echo alive\r"], "alive")
sys.exit(fails)
