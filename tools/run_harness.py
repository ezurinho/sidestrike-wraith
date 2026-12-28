"""Run the real sidestrike.luau in a mock Roblox sandbox (offline harness).

Builds a temp Luau file with sidestrike.luau embedded and runs it with the
Luau CLI. The harness mocks the Roblox services and the game modules
(World, ClientState, NetBridge, Controls), then drives 3 seconds of a fake
1v1 match and checks that the bot moves the car, captures step errors and
re-hooks Controls.sample when it is replaced.

Usage: python tools/run_harness.py
Set LUAU_EXE to point at luau.exe if it is not on PATH.
"""
import io
import os
import re
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HARNESS = os.path.join(ROOT, "tools", "offline_harness.lua")
SCRIPT = os.path.join(ROOT, "sidestrike.luau")


def find_luau():
    cands = [
        os.environ.get("LUAU_EXE"),
        os.path.expanduser("~/.capy/work/luau_cli/luau.exe"),
        "luau",
        "luau.exe",
    ]
    for c in cands:
        if not c:
            continue
        if os.path.exists(c):
            return c
    return None


def main():
    h = io.open(HARNESS, encoding="utf-8").read()
    s = io.open(SCRIPT, encoding="utf-8").read()
    if "]====]" in s:
        print("sidestrike.luau contains the harness long-bracket close")
        return 2
    out = "local SRC = [====[\n" + s + "\n]====]\n" + h
    tmp = os.path.join(tempfile.gettempdir(), "sidestrike_harness_run.lua")
    io.open(tmp, "w", encoding="utf-8", newline="\n").write(out)
    exe = find_luau()
    if not exe:
        print("luau.exe not found; set LUAU_EXE")
        return 2
    r = subprocess.run([exe, tmp], capture_output=True, text=True)
    text = r.stdout or ""
    if r.stderr:
        text += r.stderr
    print(text)
    m = re.search(r"moved=(\d+)", text)
    moved = int(m.group(1)) if m else 0
    ok = (
        "RUN ok=true" in text
        and moved > 0
        and "last error none" in text
        and "hook ok true" in text
        and "re-hooked" in text
    )
    print("HARNESS OK moved=%d" % moved if ok else "HARNESS FAILED moved=%d" % moved)
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
