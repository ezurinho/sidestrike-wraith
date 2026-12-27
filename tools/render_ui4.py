"""Render the Sidestrike Wraith panel (broadcast scoreboard, v4.36) to PNG.

Draws the seven pages: HOME, TOGGLES, QUEUE, TUNE, TRAIN, STATS, ABOUT,
plus the compact mini HUD strip.
Run: python tools/render_ui4.py <out_dir>
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFont

S = 2
W, H = 560, 420

BG = (9, 11, 14)
PANEL = (17, 21, 26)
PANEL2 = (25, 31, 38)
LINE = (42, 50, 60)
TEXT = (242, 245, 248)
MUTED = (139, 150, 163)
DIM = (90, 100, 112)
HOME = (47, 140, 255)
AWAY = (255, 106, 43)
HOME_DIM = (22, 62, 120)
HOME_MID = (28, 84, 160)
HOME_LOW = (20, 48, 90)
ONHERO = (9, 11, 14)
ROW_OFF = (14, 17, 21)

FONT_CANDIDATES = {
    "display": ["C:/Windows/Fonts/ARIALNBI.TTF", "C:/Windows/Fonts/impact.ttf", "C:/Windows/Fonts/arialbi.ttf"],
    "head": ["C:/Windows/Fonts/ARIALNB.TTF", "C:/Windows/Fonts/impact.ttf", "C:/Windows/Fonts/arialbd.ttf"],
    "body": ["C:/Windows/Fonts/ARIALN.TTF", "C:/Windows/Fonts/arial.ttf"],
    "mono": ["C:/Windows/Fonts/consolab.ttf", "C:/Windows/Fonts/consola.ttf", "C:/Windows/Fonts/courbd.ttf"],
}
_font_cache = {}
_used = {}


def _ver():
    try:
        with open(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "version.txt"), encoding="utf-8") as f:
            return f.read().strip()
    except Exception:
        return "4.0.0"


VERSION = _ver()


def F(name, size):
    key = (name, size)
    if key in _font_cache:
        return _font_cache[key]
    f = None
    for p in FONT_CANDIDATES[name]:
        if os.path.isfile(p):
            try:
                f = ImageFont.truetype(p, int(size * S))
                _used[name] = os.path.basename(p)
                break
            except Exception:
                pass
    if f is None:
        f = ImageFont.load_default()
        _used[name] = "default"
    _font_cache[key] = f
    return f


def rect(d, x, y, w, h, fill=None, outline=None, width=1):
    d.rectangle([x * S, y * S, (x + w) * S - 1, (y + h) * S - 1], fill=fill, outline=outline, width=int(width * S) if outline else 0)


def txt(d, x, y, t, font, size, fill, anchor="la"):
    d.text((x * S, y * S), t, font=F(font, size), fill=fill, anchor=anchor)


def wrap(d, x, y, t, font, size, fill, maxw, lh):
    words = t.split(" ")
    line = ""
    for wd in words:
        test = (line + " " + wd).strip()
        if d.textlength(test, font=F(font, size)) > maxw * S and line:
            txt(d, x, y, line, font, size, fill)
            y += lh
            line = wd
        else:
            line = test
    if line:
        txt(d, x, y, line, font, size, fill)


def section(d, x, y, w, title):
    rect(d, x, y + 3, 5, 5, HOME)
    txt(d, x + 10, y, title, "head", 9, MUTED)
    rect(d, x, y + 14, w, 1, LINE)


def data_row(d, x, y, w, label, value, vcol=TEXT):
    txt(d, x, y + 4, label, "mono", 7, MUTED)
    txt(d, x + w, y + 3, value, "mono", 8, vcol, anchor="ra")
    rect(d, x, y + 18, w, 1, LINE)


def toggle(d, x, y, on):
    rect(d, x, y, 34, 16, HOME if on else PANEL2, outline=(HOME if on else LINE))
    kx = x + (34 - 14 if on else 2)
    rect(d, kx, y + 2, 12, 12, TEXT if on else DIM)


def selector(d, x, y, w, label, value, h=34):
    rect(d, x, y, w, h, PANEL)
    rect(d, x, y + h - 1, w, 1, LINE)
    txt(d, x + 10, y + (h - 12) // 2, label, "head", 10, TEXT)
    txt(d, x + w - 64, y + (h - 10) // 2, value, "mono", 8, TEXT, anchor="ra")
    for off, ch in ((-34, "<"), (-6, ">")):
        bx = x + w + off - 24
        by = y + (h - 24) // 2
        rect(d, bx, by, 24, 24, PANEL, outline=LINE)
        txt(d, bx + 12, by + 12, ch, "head", 12, MUTED, anchor="mm")


def slider(d, x, y, w, label, frac, value):
    rect(d, x, y, w, 34, PANEL)
    rect(d, x, y + 33, w, 1, LINE)
    txt(d, x + 10, y + 11, label, "head", 10, TEXT)
    tx = x + 124
    tw = w - 190
    rect(d, tx, y + 15, tw, 4, PANEL2)
    rect(d, tx, y + 15, int(tw * frac), 4, HOME)
    rect(d, tx + int(tw * frac) - 2, y + 10, 4, 14, TEXT)
    txt(d, x + w - 10, y + 12, value, "mono", 8, TEXT, anchor="ra")


def button(d, x, y, w, label, accent=TEXT, solid=False, h=26):
    rect(d, x, y, w, h, accent if solid else PANEL, outline=None if solid else LINE)
    txt(d, x + w // 2, y + h // 2, label, "head", 8, ONHERO if solid else accent, anchor="mm")


def panel(img, d, x0, y0, page):
    # flat charcoal plate with a hairline border and a home-blue top rule
    rect(d, x0, y0, W, H, BG, outline=LINE)
    rect(d, x0, y0, W, 2, HOME)
    # header
    rect(d, x0, y0 + 2, W, 34, PANEL)
    rect(d, x0, y0 + 35, W, 1, LINE)
    rect(d, x0 + 12, y0 + 8, 22, 22, HOME)
    txt(d, x0 + 23, y0 + 19, "W", "display", 14, ONHERO, anchor="mm")
    txt(d, x0 + 40, y0 + 9, "SIDESTRIKE WRAITH", "display", 13, TEXT)
    txt(d, x0 + 172, y0 + 11, "/", "head", 11, DIM)
    txt(d, x0 + 182, y0 + 11, page.upper(), "head", 10, HOME)
    button(d, x0 + W - 8 - 58, y0 + 8, 58, "UNLOAD", HOME, solid=True, h=22)
    button(d, x0 + W - 96 - 44, y0 + 8, 44, "MINI", MUTED, h=22)
    button(d, x0 + W - 70 - 22, y0 + 8, 22, "x", MUTED, h=22)
    # sidebar
    rect(d, x0, y0 + 36, 104, H - 36, BG)
    rect(d, x0 + 103, y0 + 36, 1, H - 36, LINE)
    names = ["HOME", "TOGGLES", "QUEUE", "TUNE", "TRAIN", "STATS", "ABOUT"]
    ny = y0 + 46
    for name in names:
        if name == "STATS":
            txt(d, x0 + 12, ny + 2, "THIS GAME", "mono", 6, DIM)
            ny += 16
        on = name == page.upper()
        if on:
            rect(d, x0, ny + 6, 3, 16, HOME)
            rect(d, x0, ny, 104, 28, PANEL)
        txt(d, x0 + 12, ny + 8, name, "head", 10, TEXT if on else MUTED)
        ny += 28
    txt(d, x0 + 12, y0 + H - 34, "v" + VERSION, "mono", 6, DIM)
    txt(d, x0 + 12, y0 + H - 22, "RSHIFT HIDE", "mono", 6, DIM)

    px = x0 + 104
    py = y0 + 36
    if page == "home":
        rect(d, px + 12, py + 10, 432, 96, PANEL, outline=LINE)
        rect(d, px + 312, py + 10, 1, 96, LINE)
        rect(d, px + 24, py + 24, 44, 44, HOME)
        txt(d, px + 46, py + 46, "S", "display", 22, ONHERO, anchor="mm")
        txt(d, px + 78, py + 18, "ESTEBAN", "display", 20, TEXT)
        rect(d, px + 78, py + 52, 6, 6, HOME)
        txt(d, px + 90, py + 47, "MATCH", "head", 10, MUTED)
        txt(d, px + 78, py + 68, "SAFE  ·  BRAIN OFF  ·  KEEPER ON", "mono", 6, DIM)
        txt(d, px + 432, py + 18, "2 - 1  1:12", "display", 22, TEXT, anchor="ra")
        txt(d, px + 432, py + 54, "ATTACK", "head", 12, HOME, anchor="ra")
        txt(d, px + 432, py + 78, "SIDESTRIKE SOCCER", "mono", 6, DIM, anchor="ra")
        section(d, px + 12, py + 116, 208, "SERVER")
        data_row(d, px + 12, py + 134, 208, "Players", "22")
        data_row(d, px + 12, py + 154, 208, "Ping", "40 ms")
        data_row(d, px + 12, py + 174, 208, "FPS", "60 / 48")
        data_row(d, px + 12, py + 194, 208, "Boost used", "18")
        data_row(d, px + 12, py + 214, 208, "Running for", "12m 04s")
        section(d, px + 228, py + 116, 216, "YOU")
        data_row(d, px + 228, py + 134, 216, "Executor", "Potassium")
        data_row(d, px + 228, py + 154, 216, "Device", "PC")
        data_row(d, px + 228, py + 174, 216, "Version", "v" + VERSION)
        data_row(d, px + 228, py + 194, 216, "Matches", "48")
        data_row(d, px + 228, py + 214, 216, "Mode", "SOCCAR")
        section(d, px + 12, py + 244, 208, "QUICK ACTIONS")
        for i, label in enumerate(["COPY LOADER", "GITHUB", "MINI HUD", "UNLOAD"]):
            bx = px + 12 + (i % 2) * 106
            by = py + 262 + (i // 2) * 30
            button(d, bx, by, 102, label, TEXT)
        section(d, px + 228, py + 244, 216, "MODE")
        for i, m in enumerate(["SOC", "HOO", "HEA", "VOL", "SNO"]):
            bx = px + 228 + i * 43
            on = i == 0
            rect(d, bx, py + 262, 40, 24, HOME if on else PANEL, outline=HOME if on else LINE)
            txt(d, bx + 20, py + 274, m, "head", 9, ONHERO if on else MUTED, anchor="mm")
        txt(d, px + 228, py + 296, "60 FPS  MIN 48   42 MS", "mono", 7, MUTED)
        txt(d, px + 228, py + 314, "KEYS  LSHIFT AUTO PLAY   RSHIFT HIDE", "mono", 6, DIM)
        section(d, px + 12, py + 336, 432, "FORM")
        form = [("W", "3-1", HOME), ("W", "2-0", HOME), ("L", "1-2", AWAY), ("W", "4-2", HOME), ("D", "2-2", MUTED), ("L", "0-1", AWAY)]
        for i, (tag, sc, col) in enumerate(form):
            fx = px + 12 + i * 72
            rect(d, fx, py + 352, 70, 28, PANEL, outline=col if col != MUTED else LINE)
            txt(d, fx + 6, py + 355, tag, "display", 14, col)
            txt(d, fx + 64, py + 361, sc, "mono", 7, TEXT, anchor="ra")
    elif page == "toggles":
        rows = [("Auto Play", 1), ("Auto Keeper", 1), ("AI Brain", 0), ("Aim At Post", 0), ("Learning", 0),
                ("Humanizer", 0), ("Ground Only", 0), ("Defense Only", 0), ("Sounds", 0), ("Training", 0), ("Shot Auto Next", 0)]
        for i, (label, on) in enumerate(rows):
            col = i % 2
            row = i // 2
            rx = px + 12 + col * 220
            ry = py + 10 + row * 34
            rect(d, rx, ry, 212, 30, PANEL)
            rect(d, rx, ry + 29, 212, 1, LINE)
            txt(d, rx + 10, ry + 9, label, "head", 10, TEXT)
            toggle(d, rx + 212 - 8 - 34, ry + 7, on)
        wrap(d, px + 12, py + 228, "Safe defaults: only Auto Play and Auto Keeper are on. Turn on what you want; your choices are saved to disk. Shot Auto Next moves to the next shot after 3 hits in a row.", "body", 8, MUTED, 432, 11)
        section(d, px + 12, py + 300, 432, "CURRENT SETUP")
        setup = [("PROFILE", "SAFE"), ("RANK PRESET", "SAFE"), ("AI BRAIN", "OFF"), ("HUMANIZER", "OFF")]
        for i, (k, v) in enumerate(setup):
            cx = px + 12 + i * 110
            rect(d, cx, py + 318, 102, 36, PANEL, outline=LINE)
            txt(d, cx + 8, py + 321, v, "head", 10, TEXT)
            txt(d, cx + 8, py + 341, k, "mono", 6, MUTED)
    elif page == "queue":
        rect(d, px + 12, py + 10, 432, 30, PANEL)
        rect(d, px + 12, py + 39, 432, 1, LINE)
        txt(d, px + 22, py + 19, "Auto Queue", "head", 10, TEXT)
        toggle(d, px + 12 + 432 - 8 - 34, py + 17, 0)
        selector(d, px + 12, py + 44, 432, "Mode", "SOCCAR")
        selector(d, px + 12, py + 78, 432, "Team Size", "2")
        selector(d, px + 12, py + 112, 432, "Type", "CASUAL")
        selector(d, px + 12, py + 146, 432, "Legit Level", "NORMAL")
        selector(d, px + 12, py + 180, 432, "Rank Preset", "SAFE")
        selector(d, px + 12, py + 214, 432, "Profile", "SAFE")
        selector(d, px + 12, py + 248, 432, "Rank Goal", "APEX II")
        wrap(d, px + 12, py + 292, "Rank Goal tracks your climb from the rank you had when you set it. Rank presets set reaction, precision, aggro and stick in one click.", "body", 8, MUTED, 432, 11)
        section(d, px + 12, py + 330, 432, "LADDER")
        ladder = ["UNR", "HD II", "HD III", "APEX I", "APEX II", "APEX III", "LEGEND"]
        for i, name in enumerate(ladder):
            lx = px + 12 + i * 62
            on = i == 4
            rect(d, lx, py + 348, 60, 22, HOME if on else PANEL, outline=HOME if on else LINE)
            txt(d, lx + 30, py + 359, name, "head", 8, ONHERO if on else MUTED, anchor="mm")
    elif page == "tune":
        slider(d, px + 12, py + 10, 432, "Stick Power", 0.75, "85%")
        slider(d, px + 12, py + 44, 432, "Stick Speed", 0.375, "50%")
        section(d, px + 12, py + 86, 432, "KEYS")
        keys = [("Auto Play", "LSHIFT"), ("Hide Panel", "RSHIFT"), ("Mini HUD", "F2"), ("Warmup", "F3")]
        for i, (label, key) in enumerate(keys):
            ry = py + 102 + i * 32
            rect(d, px + 12, ry, 432, 30, PANEL)
            rect(d, px + 12, ry + 29, 432, 1, LINE)
            txt(d, px + 22, ry + 9, label, "head", 10, TEXT)
            txt(d, px + 12 + 432 - 84, ry + 10, key, "mono", 8, TEXT, anchor="ra")
            button(d, px + 12 + 432 - 6 - 72, ry + 4, 72, "SET", TEXT, h=22)
        selector(d, px + 12, py + 234, 432, "Drill", "DEFENSE")
        button(d, px + 12, py + 274, 212, "EXPORT MODEL", HOME)
        button(d, px + 232, py + 274, 212, "IMPORT MODEL", HOME)
        wrap(d, px + 12, py + 308, "Click SET, then press any key. Keys are saved per player. End unloads the script. Stick Power and Stick Speed change how fast the bot moves the stick.", "body", 8, MUTED, 432, 11)
        txt(d, px + 12, py + 360, "PLAYER  ESTEBAN   FILE  sidestrike-wraith-stats-12345.json", "mono", 6, DIM)
    elif page == "train":
        wrap(d, px + 12, py + 8, "Pick one shot. The bot repeats it and gives live feedback. Progress is saved.", "body", 8, MUTED, 300, 10)
        button(d, px + 322, py + 6, 122, "WARMUP", HOME, h=24)
        rect(d, px + 12, py + 36, 432, 30, PANEL)
        rect(d, px + 12, py + 65, 432, 1, LINE)
        txt(d, px + 22, py + 45, "Shot Trainer", "head", 10, TEXT)
        toggle(d, px + 12 + 432 - 8 - 34, py + 43, 1)
        selector(d, px + 12, py + 70, 432, "Shot", "FLIP SHOT")
        rect(d, px + 12, py + 108, 432, 100, PANEL, outline=LINE)
        txt(d, px + 24, py + 114, "FLIP SHOT", "display", 20, TEXT)
        txt(d, px + 432, py + 118, "HITS 3 / 5   BEST x2", "mono", 7, HOME, anchor="ra")
        txt(d, px + 24, py + 142, "TIMING  jump + flip at 2.8 m", "mono", 7, MUTED)
        txt(d, px + 24, py + 154, "KEYS  A + direction", "mono", 7, MUTED)
        txt(d, px + 24, py + 166, "jump, then flip into the ball", "body", 8, DIM)
        txt(d, px + 24, py + 180, "HIT!  FLIP SHOT  STREAK x2", "display", 12, HOME)
        rect(d, px + 24, py + 198, 408, 4, PANEL2)
        rect(d, px + 24, py + 198, 245, 4, HOME_MID)
        shots = ["FLIP SHOT", "PURPLE SHOT", "GOLD SHOT", "WHITE SHOT", "AERIAL", "CEILING SHOT", "BACKBOARD", "PINCH SHOT",
                 "DRIBBLE FLICK", "BOUNCE SHOT", "STALL CHAIN", "STALL TO GOLD", "STALL TO PURPLE", "GOLD KICKOFF", "FAKE KICKOFF", "DASH"]
        prog = ["3/5", "0/0", "1/2", "0/0", "2/4", "0/0", "0/0", "0/1", "1/3", "0/0", "2/6", "1/1", "0/0", "1/2", "0/0", "4/4"]
        for i, name in enumerate(shots):
            col = i % 2
            row = i // 2
            bx = px + 12 + col * 220
            by = py + 214 + row * 20
            on = i == 0
            rect(d, bx, by, 212, 19, HOME_DIM if on else ROW_OFF)
            if on:
                rect(d, bx, by + 2, 2, 15, HOME)
            txt(d, bx + 8, by + 4, name, "body", 8, TEXT if on else MUTED)
            txt(d, bx + 204, by + 5, prog[i], "mono", 6, TEXT if on else DIM, anchor="ra")
    elif page == "stats":
        rect(d, px + 12, py + 10, 208, 18, PANEL2)
        rect(d, px + 12, py + 10, 140, 18, HOME)
        txt(d, px + 116, py + 14, "WIN 67%", "head", 9, TEXT, anchor="ma")
        stats = [("WINS", "32", HOME), ("LOSSES", "16", AWAY), ("STREAK", "3", TEXT), ("BEST", "7", TEXT),
                 ("GOALS", "54", HOME), ("SAVES", "21", TEXT), ("AVG", "1.1", TEXT), ("GAMES", "48", MUTED)]
        for i, (k, v, col) in enumerate(stats):
            cx = px + 12 + (i % 2) * 106
            cy = py + 34 + (i // 2) * 38
            rect(d, cx, cy, 102, 36, PANEL, outline=LINE)
            txt(d, cx + 8, cy + 2, v, "display", 18, col)
            txt(d, cx + 8, cy + 24, k, "mono", 6, MUTED)
        txt(d, px + 12, py + 190, "RANK  APEX II  (WAS APEX I)", "mono", 7, TEXT)
        txt(d, px + 12, py + 204, "ALL 48 games  32W 16L  54 goals  |  S 3W 1L  |  LEARNED 24/96", "mono", 6, MUTED)
        section(d, px + 12, py + 234, 208, "MATCH HISTORY")
        matches = [("W", "3-1", "G2 S1 ST3", "+18", HOME), ("W", "2-0", "G1 S2 ST1", "+16", HOME),
                   ("L", "1-2", "G1 S0 ST2", "-14", AWAY), ("W", "4-2", "G3 S1 ST4", "+21", HOME),
                   ("D", "2-2", "G1 S1 ST0", "", MUTED), ("L", "0-1", "G0 S3 ST1", "-12", AWAY)]
        for i, (tag, score, meta, delta, col) in enumerate(matches):
            my = py + 252 + i * 16
            txt(d, px + 12, my + 1, tag, "display", 10, col)
            txt(d, px + 28, my + 3, score, "mono", 8, TEXT)
            txt(d, px + 72, my + 4, meta, "mono", 6, MUTED)
            txt(d, px + 220, my + 3, delta, "mono", 7, col, anchor="ra")
            rect(d, px + 12, my + 15, 208, 1, LINE)
        rect(d, px + 12, py + 348, 208, 36, PANEL, outline=LINE)
        txt(d, px + 20, py + 352, "RANK GOAL", "head", 8, MUTED)
        txt(d, px + 212, py + 352, "APEX II", "head", 8, HOME, anchor="ra")
        rect(d, px + 20, py + 366, 192, 4, PANEL2)
        rect(d, px + 20, py + 366, 96, 4, HOME)
        txt(d, px + 20, py + 372, "NOW APEX I 1320  |  1 of 2 tiers  |  4g", "mono", 6, MUTED)
        txt(d, px + 228, py + 10, "RIVAL  rival  3 goals (2 high)", "mono", 7, HOME)
        wrap(d, px + 228, py + 24, "COACH  W 3-1  goals 2  saves 1  |  aerials 2/3  |  stalls 3 (best x2)  |  shots 5  |  boost 18", "mono", 6, TEXT, 216, 9)
        rect(d, px + 228, py + 72, 216, 52, PANEL, outline=LINE)
        txt(d, px + 236, py + 76, "REACTION TIME", "head", 8, MUTED)
        txt(d, px + 236, py + 88, "avg 182 ms   last 160 ms", "mono", 8, TEXT)
        txt(d, px + 236, py + 100, "LOG  160  182  210  150  190  175", "mono", 6, DIM)
        txt(d, px + 236, py + 111, "ball at 10 m to first touch", "body", 6, DIM)
        txt(d, px + 228, py + 130, "LEARNED 24 of 96 cells", "mono", 7, HOME)
        txt(d, px + 228, py + 144, "HYPERDRIVE III  >  APEX I  >  APEX II", "mono", 6, MUTED)
        txt(d, px + 228, py + 158, "MAPS  standard 12W 3L  |  hoops 2W 1L", "mono", 6, MUTED)
        rect(d, px + 228, py + 188, 216, 96, PANEL, outline=LINE)
        txt(d, px + 236, py + 192, "STALL CHAIN TRAINER", "head", 8, MUTED)
        txt(d, px + 236, py + 204, "TIMING  A ~0.2 s + LT", "mono", 6, DIM)
        txt(d, px + 236, py + 216, "CHAIN 2   BEST 3   LAST 210 ms", "mono", 7, TEXT)
        for i in range(5):
            rect(d, px + 236 + i * 17, py + 230, 14, 5, HOME if i < 2 else PANEL2)
        txt(d, px + 236, py + 240, "PERFECT 210 ms  |  hold jump ~0.2 s, then LT", "mono", 6, MUTED)
        txt(d, px + 236, py + 268, "TOTAL 12   PERFECT 7   OFF 2", "mono", 6, DIM)
        button(d, px + 228, py + 290, 104, "RESET", HOME, solid=True, h=24)
        button(d, px + 340, py + 290, 104, "COPY LAST CLIP", TEXT, h=24)
        button(d, px + 228, py + 318, 216, "COPY STATS", TEXT, h=24)
        for i in range(6):
            rect(d, px + 228 + i * 36, py + 348, 32, 10, HOME if i == 4 else (HOME_MID if i == 2 else (HOME_LOW if i in (0, 1) else PANEL2)))
        txt(d, px + 228, py + 362, "LAST  Sidestrike Wraith clip: GOAL 2-1 (soccar)", "mono", 6, DIM)
    elif page == "about":
        txt(d, px + 14, py + 10, "SIDESTRIKE WRAITH", "display", 20, TEXT)
        txt(d, px + 14, py + 34, "v" + VERSION + "  FREE  NO KEY", "mono", 7, HOME)
        txt(d, px + 14, py + 48, "Update check: up to date", "mono", 7, MUTED)
        rect(d, px + 14, py + 66, 428, 58, PANEL, outline=LINE)
        txt(d, px + 22, py + 70, "LAST SESSION", "head", 8, MUTED)
        txt(d, px + 22, py + 82, "stalls 3 (best chain x2)  goals 1  saves 2  shots 5  |  12 min", "mono", 6, MUTED)
        txt(d, px + 22, py + 94, "FLIP SHOT x3, DASH x2", "mono", 6, MUTED)
        txt(d, px + 22, py + 106, "Sessions saved: 4", "mono", 6, MUTED)
        txt(d, px + 14, py + 132, "Loader:", "mono", 6, DIM)
        txt(d, px + 14, py + 142, "loadstring(game:HttpGet(\".../main/loader.luau\"))()", "mono", 6, DIM)
        txt(d, px + 14, py + 152, "Repo: github.com/ezurinho/sidestrike-wraith", "mono", 6, DIM)
        txt(d, px + 14, py + 162, "Stop: UNLOAD button, End key or getgenv().SidestrikeWraith.stop()", "mono", 6, DIM)
        button(d, px + 14, py + 190, 136, "COPY LOADER", HOME)
        button(d, px + 158, py + 190, 136, "COPY REPO LINK", HOME)
        button(d, px + 302, py + 190, 140, "UNLOAD", AWAY, solid=True)
        section(d, px + 14, py + 226, 428, "BACKUP")
        button(d, px + 14, py + 244, 136, "EXPORT ALL", HOME)
        button(d, px + 158, py + 244, 136, "IMPORT ALL", HOME)
        button(d, px + 302, py + 244, 140, "RESET PLAYER", AWAY)
        button(d, px + 14, py + 276, 428, "COPY DIAG", HOME)
        wrap(d, px + 14, py + 310, "EXPORT ALL copies settings and stats as text. IMPORT ALL reads it back from the clipboard. RESET PLAYER clears only this player's file. Keys: LSHIFT auto play, RSHIFT hide, F2 mini, F3 warmup.", "body", 7, MUTED, 428, 10)


def mini_hud(d, x0, y0):
    rect(d, x0, y0, 236, 28, BG, outline=LINE)
    rect(d, x0, y0, 2, 28, HOME)
    rect(d, x0 + 6, y0 + 4, 20, 20, HOME)
    txt(d, x0 + 16, y0 + 14, "W", "display", 12, ONHERO, anchor="mm")
    txt(d, x0 + 32, y0 + 8, "60 FPS", "mono", 8, TEXT)
    txt(d, x0 + 82, y0 + 8, "42 MS", "mono", 8, MUTED)
    txt(d, x0 + 128, y0 + 8, "32W 16L", "mono", 8, TEXT)
    txt(d, x0 + 212, y0 + 7, "W3", "display", 11, HOME, anchor="ra")
    txt(d, x0 + 228, y0 + 8, "x", "head", 11, DIM, anchor="ma")


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else "docs/renders"
    os.makedirs(out, exist_ok=True)
    for page in ("home", "toggles", "queue", "tune", "train", "stats", "about"):
        img = Image.new("RGBA", (W * S + 40, H * S + 40), (10, 11, 16, 255))
        d = ImageDraw.Draw(img)
        panel(img, d, 10, 10, page)
        path = os.path.join(out, "ui-v4-%s.png" % page)
        img.convert("RGB").save(path)
        print("wrote", path)
    img = Image.new("RGBA", (276 * S, 68 * S), (10, 11, 16, 255))
    d = ImageDraw.Draw(img)
    mini_hud(d, 20, 20)
    path = os.path.join(out, "ui-v4-mini.png")
    img.convert("RGB").save(path)
    print("wrote", path)
    print("fonts:", _used)


if __name__ == "__main__":
    main()
