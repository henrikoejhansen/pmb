"""Run a command in a pseudo-terminal, type keys into it, and print what it drew.

    python3 -I pty_drive.py COLS ROWS KEYS -- COMMAND [ARG...]

KEYS is a sequence of steps separated by spaces. Each step is sent after a
short pause, so the program has drawn its screen before the next key arrives:

    j  k  q  ?  3     the key itself
    ENTER  UP  DOWN   special keys (also ESC, BS and CTRL-C)
    TYPE:text         "text" as typed, without Enter
    LINE:text         "text" followed by Enter (for line-based screens)
    WAIT              an extra pause

In TYPE and LINE, %20 is a space (any %XX is decoded), since steps are
separated by spaces.

Prints everything the program wrote, then a last line "EXIT <status>".
Used by tests/tui.sh; skipped when python3 is missing.
"""

import fcntl
import os
import pty
import select
import struct
import sys
import termios
import time
import urllib.parse

SPECIAL = {"ENTER": b"\r", "UP": b"\x1b[A", "DOWN": b"\x1b[B", "ESC": b"\x1b", "BS": b"\x7f", "CTRL-C": b"\x03"}


def main():
    cols, rows, keys = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3]
    command = sys.argv[sys.argv.index("--") + 1:]

    pid, fd = pty.fork()
    if pid == 0:
        os.execvp(command[0], command)

    fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack("HHHH", rows, cols, 0, 0))
    out = bytearray()

    def drain(seconds):
        end = time.time() + seconds
        while time.time() < end:
            ready, _, _ = select.select([fd], [], [], 0.05)
            if ready:
                try:
                    data = os.read(fd, 65536)
                except OSError:
                    return
                if not data:
                    return
                out.extend(data)

    drain(1.0)
    for step in keys.split():
        if step == "WAIT":
            drain(1.0)
            continue
        if step.startswith("LINE:"):
            data = urllib.parse.unquote(step[5:]).encode() + b"\r"
        elif step.startswith("TYPE:"):
            data = urllib.parse.unquote(step[5:]).encode()
        else:
            data = SPECIAL.get(step, step.encode())
        os.write(fd, data)
        drain(0.4)
    drain(1.0)

    status = None
    for _ in range(50):
        done, status = os.waitpid(pid, os.WNOHANG)
        if done:
            break
        drain(0.1)
    else:
        os.kill(pid, 9)
        _, status = os.waitpid(pid, 0)

    sys.stdout.write(out.decode("utf-8", "replace"))
    code = os.waitstatus_to_exitcode(status) if status is not None else -1
    sys.stdout.write("\nEXIT %d\n" % code)


main()
