"""Tiny local checks for Sidestrike Wraith. Run: python tests/check.py"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def main():
    try:
        from luaparser import ast
    except ImportError:
        print("skip: pip install luaparser")
        return 0
    ok = True
    for name in ("loader.luau", "sidestrike.luau"):
        src = open(os.path.join(ROOT, name), encoding="utf-8").read()
        try:
            ast.parse(src)
            print("parse ok:", name, len(src), "bytes")
        except Exception as exc:
            ok = False
            print("parse fail:", name, exc)
    script = open(os.path.join(ROOT, "sidestrike.luau"), encoding="utf-8").read()
    readme = open(os.path.join(ROOT, "README.md"), encoding="utf-8").read()
    m = re.search(r'local VERSION = "([0-9.]+)"', script)
    version = m.group(1) if m else None
    if not version or ("v" + version) not in readme:
        ok = False
        print("version mismatch:", version)
    else:
        print("version ok:", version)
    for needle in ("Stats.record", "Stats.summary", "updateStats", "notify = function", "LeftShift", "Stats.data.history", "humanize(", "RANK_PRESETS", "applyRankPreset", "lowPower", "histBars", "Humanizer", "STALL", "LADDER STALL", "360 STALL", "GOLD SHOT", "FLIP SHOT", "WHITE SHOT", "PURPLE SHOT", "CEILING SHOT", "BOUNCE SHOT", "BACKBOARD", "WALL PINCH", "CEILING PINCH", "GROUND PINCH", "DRIBBLE FLICK", "PANCAKE KICKOFF", "FAKE KICKOFF", "GOLD KICKOFF", "DASH", "SETUP"):
        if needle not in script:
            ok = False
            print("missing feature:", needle)
    print("OK" if ok else "FAILED")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
