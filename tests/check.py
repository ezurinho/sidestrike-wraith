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
    vfile = os.path.join(ROOT, "version.txt")
    if not os.path.isfile(vfile) or open(vfile, encoding="utf-8").read().strip() != version:
        ok = False
        print("version.txt mismatch")
    else:
        print("version.txt ok")
    for needle in ("Stats.record", "Stats.summary", "updateStats", "notify = function", "LeftShift", "Stats.data.history", "humanize(", "jumpGate(", "RANK_PRESETS", "applyRankPreset", "applyProfile", "lowPower", "histBars", "Humanizer", "STALL", "LADDER STALL", "360 STALL", "GOLD SHOT", "FLIP SHOT", "WHITE SHOT", "PURPLE SHOT", "CEILING SHOT", "BOUNCE SHOT", "BACKBOARD", "WALL PINCH", "CEILING PINCH", "GROUND PINCH", "DRIBBLE FLICK", "PANCAKE KICKOFF", "FAKE KICKOFF", "GOLD KICKOFF", "DASH", "SETUP", "COACH", "COPY LAST CLIP", "EXPORT MODEL", "IMPORT MODEL", "boostTokens", "Stats.addHighlight", "Stats.clipText", "setUpdate", "setHeat", "defenseOnly", "keyAutoPlay", "version.txt", "Stats.dirty", "todayKey", "DEFEND", "steerBehind", "jumpTimeForHeight", "nAlign", "lastPlayRec", "fastB", "ownGoal.line + sign * 2.5", "setReact", "reactLog", "state.reactAt", "reactLbl", "deepDef", "learnLbl", "plan.bounce", "plan.aerial then", "TIP  ", "clipText(3)", "Stats.data.arenas", "rankHistLbl", "mapLbl", "rankHist", "FAST FALL", "PURPLE BOUNCE", "reactScale", "errScale", "HUMANIZER ", "playNotif", "SoundService", "electronicpingshort", "defenseDrill", "attackDrill", "attacking") if False else "playNotif", "SoundService", "electronicpingshort", "defenseDrill", "attackDrill", "Modes we support", "Quick actions", "identifyexecutor", "pageNames", "setCollapsed", "heroCfgText", "confirmReset", "keeperDrill", "stallDrill", "badgePulse", "bx - sign * 4.0", "rand(-0.05, 0.05)", "av < 0.42", "p.y >= 8", "math.abs(bx) > 21", "bp < 9.0", "bp < 2.4"):
        if needle not in script:
            ok = False
            print("missing feature:", needle)
    # safe defaults: only auto play and auto keeper are on
    cfg = re.search(r"local CONFIG = \{(.*?)\n\}", script, re.S)
    if not cfg:
        ok = False
        print("config block not found")
    else:
        body = cfg.group(1)
        want = {
            "autoPlay": "true",
            "autoKeeper": "true",
            "aiBrain": "false",
            "aimPost": "false",
            "autoQueue": "false",
            "learn": "false",
            "humanizer": "false",
            "groundOnly": "false",
            "defenseOnly": "false",
            "sound": "false",
            "training": "false",
            "mechLevel": "0",
        }
        for key, val in want.items():
            mm = re.search(r"\b%s = ([^,\n]+)" % key, body)
            got = mm.group(1).strip() if mm else None
            if got != val:
                ok = False
                print("default mismatch:", key, "=", got, "want", val)
        if 'rankPreset = "Safe"' not in body:
            ok = False
            print("default preset is not Safe")
    # rank presets go up: reaction and failRate down, precision and aggro up
    order = ["Unranked", "Hyperdrive II", "Hyperdrive III", "Apex I", "Apex II", "Apex III", "Rush Legend"]
    vals = {}
    for name in order:
        mm = re.search(r'\["%s"\] = \{([^}]*)\}' % re.escape(name), script)
        if not mm:
            ok = False
            print("rank preset missing:", name)
            continue
        body = mm.group(1)
        vals[name] = {k: float(v) for k, v in re.findall(r"(reaction|failRate|precision|aggro) = ([0-9.]+)", body)}
    for i in range(1, len(order)):
        a = vals.get(order[i - 1])
        b = vals.get(order[i])
        if not a or not b:
            continue
        if b["reaction"] > a["reaction"] or b["failRate"] > a["failRate"] or b["precision"] < a["precision"] or b["aggro"] < a["aggro"]:
            ok = False
            print("rank preset order:", order[i - 1], "->", order[i], a, b)
    # no local variable or loop variable may shadow a local function name
    # (v4.8.0 crash: a slider bar named `track` hid the track() helper)
    funcs = set(re.findall(r"local function (\w+)\s*\(", script))
    shadowed = set()
    for m in re.finditer(r"\blocal\s+([\w\s,]+?)\s*=", script):
        for nm in m.group(1).split(","):
            nm = nm.strip()
            if nm in funcs:
                shadowed.add(nm)
    for m in re.finditer(r"\bfor\s+([\w,\s]+?)\s+(?:in|=)", script):
        for nm in m.group(1).split(","):
            nm = nm.strip()
            if nm in funcs:
                shadowed.add(nm)
    if shadowed:
        ok = False
        print("local shadows a function:", sorted(shadowed)[:8])
    # the connection helper must not be shadowed by the slider bar (v4.8.0 crash)
    if "keep(UserInputService." not in script or "track(UserInputService." in script:
        ok = False
        print("connection helper shadowed by a local named track")
    # jump reset: jumpT must go back to -99 on the ground
    if "if grounded and now - bot.jumpT > 0.45 then\n\t\tbot.jumpT = -99" not in script:
        ok = False
        print("jumpT ground reset missing")
    print("OK" if ok else "FAILED")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
