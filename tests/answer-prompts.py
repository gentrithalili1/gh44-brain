"""Runs a command in a terminal and answers its prompts in order. An answer that starts with "keys:" names keys
(up, down, space, enter), anything else is typed and followed by enter. Prints what the command showed.

usage: answer-prompts.py <command> [args] -- [<prompt> <answer>]...
Exits with the command's code, or 90 when a prompt does not come within the time limit.
"""
import os
import pty
import select
import signal
import sys
import time

TIME_LIMIT = 60
KEYS = {"up": "\x1b[A", "down": "\x1b[B", "space": " ", "enter": "\n"}


def typed(answer):
    if answer.startswith("keys:"):
        return "".join(KEYS[key] for key in answer[5:].split())
    return answer + "\n"


split = sys.argv.index("--")
command, rest = sys.argv[1:split], sys.argv[split + 1 :]
pending = list(zip(rest[::2], rest[1::2]))

pid, terminal = pty.fork()
if pid == 0:
    os.execvp(command[0], command)

shown, unread = b"", b""
deadline = time.time() + TIME_LIMIT
while True:
    ready, _, _ = select.select([terminal], [], [], max(0, deadline - time.time()))
    if not ready:
        os.kill(pid, signal.SIGKILL)
        break
    try:
        data = os.read(terminal, 4096)
    except OSError:  # Linux reports the closed terminal as an error.
        data = b""
    if not data:
        break
    shown += data
    unread += data
    if pending and pending[0][0].encode() in unread:
        prompt, answer = pending.pop(0)
        unread = unread.split(prompt.encode(), 1)[1]
        os.write(terminal, typed(answer).encode())
        deadline = time.time() + TIME_LIMIT

_, status = os.waitpid(pid, 0)
sys.stdout.write(shown.decode(errors="replace"))
if pending:
    print(f"\nnever asked: {pending[0][0]}")
sys.exit(90 if pending or os.WIFSIGNALED(status) else os.WEXITSTATUS(status))
