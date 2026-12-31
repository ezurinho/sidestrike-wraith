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
    mt = re.search(r"ACTION (\S+) oneshotBad=(\d+)", text)
    action = mt.group(1) if mt else ""
    oneshot_bad = int(mt.group(2)) if mt else 1

    def ratio(label):
        mm = re.search(label + r" (\d+)/(\d+)", text)
        if not mm:
            return 0, 0
        return int(mm.group(1)), int(mm.group(2))

    atk_hit, atk_n = ratio("ATTACKDIR")
    def_hit, def_n = ratio("DEFENDDIR")
    dir_ok = atk_n > 0 and atk_hit * 2 >= atk_n and def_n > 0 and def_hit * 2 >= def_n

    def num(label):
        mm = re.search(label + r" moved=(\d+)", text)
        return int(mm.group(1)) if mm else -1

    off_moved = num("OFF")
    on_moved = num("ON")
    goal_moved = num("GOAL")
    back_moved = num("BACK")
    queue_ok = "QUEUE act=playPublic" in text
    queue_bad_ok = "QUEUEBAD act=none" in text
    ranked_ok = "RANKEDBAD act=none" in text and "RANKED act=playRanked" in text
    ready_ok = "READYBAD act=none" in text and "READY act=playPublic" in text
    guard_ok = "GUARDOFF paused=true cleared=true off=none" in text and "GUARDBACK act=playPublic" in text
    kick_ok = "KICKOFF won=true" in text and "KICKOFFLOSS won=true" in text
    human_ok = "HUMANIZER moved=true err=true" in text
    force_ok = "KICKOFFFORCE gold=true" in text
    tilt_ok = "TILT act=none paused=true status=true sess=true" in text and "TILTRESUME act=playPublic" in text and "TILT2 act=none tilts=true" in text and "TILTEND act=playPublic unpaused=true" in text
    rankbadge_ok = "RANKBADGE nitro=true" in text and "RANKBADGE over=true" in text
    starterbadge_ok = "STARTERBADGE text=true" in text
    robust_lines = [l for l in text.splitlines() if l.startswith("ROBUST ")]
    robust_ok = len(robust_lines) >= 10 and all(l.endswith("err=none") for l in robust_lines)
    stop_ok = "STOP restored=true" in text
    ok = (
        "RUN ok=true" in text
        and moved > 0
        and "last error none" in text
        and "hook ok true" in text
        and "re-hooked" in text
        and dir_ok
        and oneshot_bad == 0
        and off_moved == 0
        and on_moved > 0
        and goal_moved == 0
        and back_moved > 0
        and queue_ok
        and queue_bad_ok
        and ranked_ok
        and ready_ok
        and guard_ok
        and kick_ok
        and human_ok
        and force_ok
        and tilt_ok
        and rankbadge_ok
        and starterbadge_ok
        and robust_ok
        and stop_ok
    )
    summary = (
        "moved=%d attack=%d/%d defend=%d/%d action=%s off=%d on=%d goal=%d back=%d queue=%s queuebad=%s ranked=%s ready=%s guard=%s kick=%s human=%s force=%s tilt=%s robust=%d stop=%s"
        % (moved, atk_hit, atk_n, def_hit, def_n, action, off_moved, on_moved, goal_moved, back_moved, queue_ok, queue_bad_ok, ranked_ok, ready_ok, guard_ok, kick_ok, human_ok, force_ok, tilt_ok, len(robust_lines), stop_ok)
        + " rankbadge=%s starterbadge=%s" % (rankbadge_ok, starterbadge_ok)
    )
    print(("HARNESS OK " if ok else "HARNESS FAILED ") + summary)
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
