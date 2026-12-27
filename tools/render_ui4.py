"""Render the current Sidestrike Wraith panel (dark glass, v4.34) to PNG.

Draws the seven pages: HOME, TOGGLES, QUEUE, TUNE, TRAIN, STATS, ABOUT.
Run: python tools/render_ui4.py <out_dir>
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFont

S = 2
W, H = 560, 420

def _ver():
    try:
        with open(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "version.txt"), encoding="utf-8") as f:
            return f.read().strip()
    except Exception:
        return "4.0.0"

VERSION = _ver()

INK = (238, 243, 252)
CREAM = (6, 9, 18)
PAPER = (17, 26, 43)
GLASS = (11, 18, 32)
LINE = (30, 43, 66)
RED = (201, 255, 61)
RED2 = (155, 255, 92)
CYAN = (90, 215, 255)
VIOLET = (143, 123, 255)
DIM = (27, 38, 56)
MINT = (60, 227, 160)
MUTED = (127, 140, 163)
SOFT = (214, 247, 168)
WHITE = (255, 255, 255)
DEEP = (8, 14, 26)
ONHERO = (8, 16, 26)
GOLD = (255, 200, 87)
PINK = (255, 91, 58)


def F(name, size):
    paths = {
        "title": "C:/Windows/Fonts/segoeuib.ttf",
        "ui": "C:/Windows/Fonts/segoeui.ttf",
        "mono": "C:/Windows/Fonts/consolab.ttf",
    }
    try:
        return ImageFont.truetype(paths[name], int(size * S))
    except Exception:
        return ImageFont.load_default()


def rr(d, x, y, w, h, r, fill=None, outline=None, width=1):
    d.rounded_rectangle([x * S, y * S, (x + w) * S, (y + h) * S], radius=r * S, fill=fill, outline=outline, width=int(width * S))


def txt(d, x, y, t, font, size, fill, anchor="la"):
    d.text((x * S, y * S), t, font=F(font, size), fill=fill, anchor=anchor)


def grad(img, x, y, w, h, c1, c2, r=12, vertical=False, alpha=255, alpha2=None):
    layer = Image.new("RGBA", (int(w * S), int(h * S)), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    n = int(h * S) if vertical else int(w * S)
    a2 = alpha if alpha2 is None else alpha2
    for i in range(max(1, n)):
        t = i / max(1, n - 1)
        c = tuple(int(c1[k] + (c2[k] - c1[k]) * t) for k in range(3)) + (int(alpha + (a2 - alpha) * t),)
        if vertical:
            ld.line([(0, i), (int(w * S), i)], fill=c)
        else:
            ld.line([(i, 0), (i, int(h * S))], fill=c)
    mask = Image.new("L", layer.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, int(w * S), int(h * S)], radius=r * S, fill=255)
    from PIL import ImageChops
    layer.putalpha(ImageChops.multiply(layer.getchannel("A"), mask))
    img.alpha_composite(layer, (int(x * S), int(y * S)))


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


def card(img, d, x, y, w, h, r=12, accent=None):
    rr(d, x, y, w, h, r, fill=PAPER)
    if accent:
        grad(img, x, y, w, h, accent, WHITE, r=r, alpha=54, alpha2=6)
        rr(d, x, y, w, h, r, outline=accent, width=1)
    else:
        rr(d, x, y, w, h, r, outline=LINE, width=1)


def toggle(d, x, y, on):
    rr(d, x, y, 42, 22, 11, fill=(RED if on else DIM), outline=(RED if on else LINE), width=1)
    kx = x + 22 if on else x + 2
    rr(d, kx, y + 2, 18, 18, 9, fill=(WHITE if on else (91, 96, 112)))


def selector(d, x, y, w, label, value):
    card(None, d, x, y, w, 30, r=11)
    txt(d, x + 12, y + 8, label, "ui", 10, INK)
    txt(d, x + w - 64 - 55, y + 8, value, "ui", 10, INK, anchor="ma")
    rr(d, x + w - 36 - 22, y + 4, 22, 22, 7, fill=PAPER, outline=LINE, width=1)
    txt(d, x + w - 36 - 11, y + 6, "<", "ui", 11, MUTED, anchor="ma")
    rr(d, x + w - 8 - 22, y + 4, 22, 22, 7, fill=PAPER, outline=LINE, width=1)
    txt(d, x + w - 8 - 11, y + 6, ">", "ui", 11, MUTED, anchor="ma")


def slider(d, x, y, w, label, frac, val):
    card(None, d, x, y, w, 30, r=11)
    txt(d, x + 12, y + 8, label, "ui", 10, INK)
    tx = x + 124
    tw = w - 190
    rr(d, tx, y + 12, tw, 6, 3, fill=DIM, outline=LINE, width=1)
    rr(d, tx, y + 12, max(4, tw * frac), 6, 3, fill=RED)
    kx = tx + tw * frac
    rr(d, kx - 7, y + 8, 14, 14, 7, fill=WHITE, outline=RED, width=2)
    txt(d, x + w - 10, y + 9, val, "mono", 9, INK, anchor="ra")


def button(d, x, y, w, h, label, accent, size=9):
    rr(d, x, y, w, h, 8, fill=PAPER, outline=accent, width=1)
    txt(d, x + w / 2, y + h / 2 - 1, label, "ui", size, accent, anchor="mm")


def data_card(img, d, x, y, title, rows):
    card(img, d, x, y, 208, 128, r=12)
    txt(d, x + 12, y + 9, title.upper(), "title", 9, CYAN)
    for i, (k, v) in enumerate(rows):
        ry = y + 30 + i * 19
        txt(d, x + 12, ry, k, "ui", 8, MUTED)
        txt(d, x + 196, ry, v, "ui", 8, INK, anchor="ra")


def panel(img, d, x0, y0, page):
    # shadow + window
    rr(d, x0 + 10, y0 + 12, W - 8, H - 8, 18, fill=(0, 0, 0))
    rr(d, x0, y0, W - 8, H - 8, 18, fill=GLASS, outline=LINE, width=1)
    grad(img, x0, y0, W - 8, H - 8, (19, 29, 48), (8, 13, 24), r=18, vertical=True)
    w = W - 8
    # top edge glow
    rr(d, x0 + 60, y0, 220, 1, 0, fill=RED)
    # header
    rr(d, x0 + 12, y0 + 7, 20, 20, 7, fill=RED)
    txt(d, x0 + 22, y0 + 10, "W", "title", 11, ONHERO, anchor="ma")
    txt(d, x0 + 38, y0 + 10, "SIDESTRIKE WRAITH", "title", 10, INK)
    rr(d, x0 + 186, y0 + 9, 76, 16, 8, fill=PAPER, outline=CYAN, width=1)
    txt(d, x0 + 224, y0 + 11, page.upper(), "title", 8, CYAN, anchor="ma")
    rr(d, x0 + w - 64 - 60, y0 + 7, 60, 20, 8, fill=RED)
    txt(d, x0 + w - 64 - 30, y0 + 16, "UNLOAD", "ui", 8, ONHERO, anchor="mm")
    rr(d, x0 + w - 36 - 22, y0 + 6, 22, 22, 7, fill=PAPER, outline=LINE, width=1)
    txt(d, x0 + w - 36 - 11, y0 + 8, "-", "ui", 11, MUTED, anchor="ma")
    rr(d, x0 + w - 10 - 22, y0 + 6, 22, 22, 7, fill=PAPER, outline=LINE, width=1)
    txt(d, x0 + w - 10 - 11, y0 + 8, "x", "ui", 11, MUTED, anchor="ma")
    rr(d, x0, y0 + 33, w, 1, 0, fill=(44, 46, 58))
    # sidebar
    rr(d, x0, y0 + 34, 112, H - 8 - 34, 14, fill=DEEP, outline=LINE, width=1)
    names = [("H", "Home"), ("T", "Toggles"), ("Q", "Queue"), ("W", "Tune"), ("D", "Train"), ("S", "Stats"), ("A", "About")]
    ny = y0 + 44
    for i, (ic, label) in enumerate(names):
        if label == "Stats":
            txt(d, x0 + 14, ny + 4, "This game", "ui", 7, MUTED)
            ny += 18
        on = label.lower() == page
        if on:
            rr(d, x0 + 8, ny, 96, 28, 8, fill=(22, 33, 54))
            rr(d, x0 + 8, ny + 6, 3, 16, 1, fill=RED)
        rr(d, x0 + 14, ny + 5, 18, 18, 5, fill=PAPER, outline=(RED if on else LINE), width=1)
        txt(d, x0 + 23, ny + 7, ic, "title", 10, RED if on else MUTED, anchor="ma")
        txt(d, x0 + 38, ny + 8, label, "ui", 9, INK if on else MUTED)
        ny += 32
    txt(d, x0 + 12, y0 + H - 8 - 34, "Sidestrike Soccer", "ui", 7, MUTED)
    txt(d, x0 + 12, y0 + H - 8 - 22, "v" + VERSION + "  |  RSHIFT to hide", "ui", 7, MUTED)

    px = x0 + 112
    py = y0 + 34
    pw = w - 112
    if page == "home":
        grad(img, px + 12, py + 10, pw - 24, 86, RED, RED2, r=16, alpha=255, alpha2=255)
        rr(d, px + 12, py + 10, pw - 24, 86, 16, outline=INK, width=1)
        rr(d, px + 26, py + 30, 46, 46, 23, fill=DEEP, outline=INK, width=1)
        txt(d, px + 49, py + 40, "S", "title", 20, RED, anchor="ma")
        txt(d, px + 84, py + 24, "Hi, player", "title", 15, ONHERO)
        txt(d, px + 84, py + 48, "MATCH  2 - 1  1:12", "ui", 9, ONHERO)
        txt(d, px + 84, py + 66, "SAFE  ·  BRAIN OFF  ·  KEEPER ON", "mono", 7, ONHERO)
        txt(d, px + pw - 26, py + 22, "60 FPS  42 ms", "mono", 8, ONHERO, anchor="ra")
        txt(d, px + pw - 26, py + 38, "ATTACK", "title", 10, ONHERO, anchor="ra")
        rr(d, px + pw - 14 - 88, py + 60, 88, 24, 12, fill=DEEP, outline=INK, width=1)
        txt(d, px + pw - 14 - 44, py + 71, "Copy loader", "ui", 8, RED, anchor="mm")
        rr(d, px + pw - 108 - 88, py + 60, 88, 24, 12, fill=DEEP, outline=INK, width=1)
        txt(d, px + pw - 108 - 44, py + 71, "GitHub", "ui", 8, RED, anchor="mm")
        data_card(img, d, px + 12, py + 104, "Server", [("Players", "22"), ("Ping", "40 ms"), ("FPS", "60"), ("Boost used", "18"), ("Running for", "12m 04s")])
        data_card(img, d, px + 228, py + 104, "You", [("Executor", "Potassium"), ("Device", "PC"), ("Version", "v" + VERSION), ("Matches", "48"), ("Mode", "SOCCAR")])
        card(img, d, px + 12, py + 240, 208, 112, r=12)
        txt(d, px + 24, py + 249, "QUICK ACTIONS", "title", 9, CYAN)
        for i, label in enumerate(["Copy loader", "Hide panel", "Reset stats", "Unload"]):
            bx = px + 24 + (i % 2) * 96
            by = py + 270 + (i // 2) * 36
            button(d, bx, by, 90, 30, label, INK, 8)
        card(img, d, px + 228, py + 240, 208, 112, r=12)
        txt(d, px + 240, py + 249, "MODES WE SUPPORT", "title", 9, CYAN)
        modes = [("SOC", "soccar", RED), ("HOO", "hoops", (255, 143, 66)), ("HEA", "heatseeker", CYAN), ("VOL", "volleyball", MINT), ("SNO", "snowday", VIOLET)]
        for i, (m, full, col) in enumerate(modes):
            tx = px + 240 + (i % 4) * 47
            ty = py + 270 + (i // 4) * 40
            rr(d, tx, ty, 40, 28, 7, fill=col)
            txt(d, tx + 20, ty + 7, m, "title", 10, WHITE, anchor="ma")
            txt(d, tx + 20, ty + 30, full, "ui", 6, MUTED, anchor="ma")
        txt(d, px + pw - 12, py + H - 34 - 12, "60 fps   40 ms", "mono", 8, MUTED, anchor="ra")
    elif page == "toggles":
        rows = [("Auto Play", 1), ("Auto Keeper", 1), ("AI Brain", 0), ("Aim At Post", 0), ("Learning", 0),
                ("Humanizer", 0), ("Ground Only", 0), ("Defense Only", 0), ("Sounds", 0), ("Training", 0), ("Shot Auto Next", 0)]
        for i, (label, on) in enumerate(rows):
            col = i % 2
            row = i // 2
            rx = px + 12 + col * 212
            ry = py + 10 + row * 36
            card(None, d, rx, ry, 200, 30, r=11)
            txt(d, rx + 12, ry + 8, label, "ui", 10, INK)
            toggle(d, rx + 200 - 8 - 42, ry + 4, on)
        txt(d, px + 14, py + 230, "Safe defaults: only Auto Play and Auto Keeper are on.", "ui", 8, MUTED)
    elif page == "queue":
        card(None, d, px + 12, py + 10, 424, 30, r=11)
        txt(d, px + 24, py + 18, "Auto Queue", "ui", 10, INK)
        toggle(d, px + 12 + 424 - 8 - 42, py + 14, 0)
        selector(d, px + 12, py + 46, 424, "Mode", "SOCCAR")
        selector(d, px + 12, py + 82, 424, "Team Size", "2")
        selector(d, px + 12, py + 118, 424, "Type", "CASUAL")
        selector(d, px + 12, py + 154, 424, "Legit Level", "NORMAL")
        selector(d, px + 12, py + 190, 424, "Rank Preset", "SAFE")
        selector(d, px + 12, py + 226, 424, "Profile", "SAFE")
        selector(d, px + 12, py + 262, 424, "Rank Goal", "APEX II")
    elif page == "tune":
        slider(d, px + 12, py + 10, 424, "Stick Power", 0.85, "85%")
        slider(d, px + 12, py + 46, 424, "Stick Speed", 0.5, "50%")
        selector(d, px + 12, py + 82, 424, "Key Auto Play", "LEFTSHIFT")
        selector(d, px + 12, py + 118, 424, "Key Hide", "RIGHTSHIFT")
        selector(d, px + 12, py + 154, 424, "Drill", "DEFENSE")
        button(d, px + 12, py + 194, 208, 28, "EXPORT MODEL", CYAN)
        button(d, px + 228, py + 194, 208, 28, "IMPORT MODEL", CYAN)
        txt(d, px + 14, py + 234, "End unloads the script. Keys and drill are saved to disk.", "ui", 8, MUTED)
    elif page == "train":
        wrap(d, px + 14, py + 8, "Pick one shot. The bot repeats it and gives live feedback.", "ui", 8, MUTED, 296, 10)
        button(d, px + 322, py + 6, 114, 24, "WARMUP", MINT, 8)
        card(None, d, px + 12, py + 36, 424, 30, r=11)
        txt(d, px + 24, py + 44, "Shot Trainer", "ui", 10, INK)
        toggle(d, px + 12 + 424 - 8 - 42, py + 40, 1)
        selector(d, px + 12, py + 72, 424, "Shot", "FLIP SHOT")
        card(img, d, px + 12, py + 108, 424, 102, r=12, accent=RED)
        txt(d, px + 24, py + 114, "FLIP SHOT", "title", 15, INK)
        txt(d, px + 424, py + 117, "HITS 3 / 5   BEST x2", "mono", 8, MINT, anchor="ra")
        txt(d, px + 24, py + 134, "TIMING  jump + flip at 2.8 m", "mono", 7, CYAN)
        txt(d, px + 24, py + 147, "KEYS  A + direction", "mono", 7, CYAN)
        txt(d, px + 24, py + 160, "jump, then flip into the ball", "ui", 8, MUTED)
        txt(d, px + 24, py + 176, "HIT!  FLIP SHOT  STREAK x2", "mono", 8, MINT)
        rr(d, px + 24, py + 194, 400, 6, 3, fill=DIM)
        rr(d, px + 24, py + 194, 240, 6, 3, fill=MINT)
        shots = ["FLIP SHOT", "PURPLE SHOT", "GOLD SHOT", "WHITE SHOT", "AERIAL", "CEILING SHOT", "BACKBOARD", "PINCH SHOT",
                 "DRIBBLE FLICK", "BOUNCE SHOT", "STALL CHAIN", "STALL TO GOLD", "STALL TO PURPLE", "GOLD KICKOFF", "FAKE KICKOFF", "DASH"]
        prog = ["3/5", "0/0", "1/2", "0/0", "2/4", "0/0", "0/0", "0/1", "1/3", "0/0", "2/6", "1/1", "0/0", "1/2", "0/0", "4/4"]
        for i, name in enumerate(shots):
            col = i % 2
            row = i // 2
            bx = px + 12 + col * 214
            by = py + 218 + row * 21
            on = (i == 0)
            rr(d, bx, by, 210, 19, 7, fill=(RED if on else PAPER), outline=(RED if on else (70, 72, 86)), width=1)
            txt(d, bx + 8, by + 4, name, "ui", 8, ONHERO if on else MUTED)
            txt(d, bx + 202, by + 5, prog[i], "mono", 7, MUTED, anchor="ra")
    elif page == "stats":
        rr(d, px + 12, py + 10, 208, 20, 10, fill=DIM, outline=LINE, width=1)
        rr(d, px + 12, py + 10, 140, 20, 10, fill=MINT)
        txt(d, px + 116, py + 14, "WIN 67%", "ui", 9, INK, anchor="ma")
        stats = [("WINS", "32", MINT), ("LOSSES", "16", (255, 139, 132)), ("STREAK", "3", CYAN), ("BEST", "7", CYAN),
                 ("GOALS", "54", MINT), ("SAVES", "21", CYAN), ("AVG", "1.1", MINT), ("GAMES", "48", INK)]
        for i, (k, v, col) in enumerate(stats):
            cx = px + 12 + (i % 2) * 106
            cy = py + 36 + (i // 2) * 40
            card(img, d, cx, cy, 102, 36, r=10, accent=col)
            txt(d, cx + 10, cy + 3, v, "title", 16, col)
            txt(d, cx + 10, cy + 22, k, "ui", 6, MUTED)
        txt(d, px + 12, py + 200, "RANK  APEX II", "ui", 9, INK)
        txt(d, px + 12, py + 216, "ALL 48 games  32W 16L  54 goals  |  S 3W 1L  |  LEARNED 12/48", "mono", 7, MUTED)
        for i in range(8):
            col = MINT if i % 3 != 2 else (RED if i % 4 == 2 else DIM)
            rr(d, px + 12 + i * 26, py + 250, 22, 12, 4, fill=col)
        button(d, px + 12, py + 268, 100, 26, "RESET", WHITE, 8)
        button(d, px + 120, py + 268, 100, 26, "COPY LAST CLIP", CYAN, 8)
        button(d, px + 228, py + 268, 208, 26, "COPY STATS", MINT, 8)
        txt(d, px + 12, py + 298, "LAST  Sidestrike Wraith clip: GOAL 2-1 (soccar)", "mono", 7, MUTED)
        for i in range(6):
            rr(d, px + 12 + i * 35, py + 330, 31, 12, 4, fill=(RED if i == 2 else (MINT if i == 4 else DIM)))
        card(img, d, px + 12, py + 348, 208, 42, r=10, accent=CYAN)
        txt(d, px + 22, py + 353, "Rank goal", "ui", 8, INK)
        txt(d, px + 210, py + 353, "APEX II", "ui", 8, CYAN, anchor="ra")
        rr(d, px + 22, py + 367, 188, 5, 2, fill=DIM)
        rr(d, px + 22, py + 367, 94, 5, 2, fill=CYAN)
        txt(d, px + 22, py + 375, "NOW APEX I 1320  |  1 of 2 tiers  |  4g", "mono", 7, MUTED)
        txt(d, px + 228, py + 10, "RIVAL  rival  3 goals (2 high)", "ui", 8, CYAN)
        wrap(d, px + 228, py + 28, "COACH  W 3-1  goals 2  saves 1  |  aerials 2/3  |  stalls 3 (best x2)  |  shots 5  |  boost 18", "mono", 7, MINT, 208, 10)
        card(img, d, px + 228, py + 74, 208, 58, r=10, accent=CYAN)
        txt(d, px + 238, py + 81, "Reaction time", "ui", 9, INK)
        txt(d, px + 238, py + 95, "avg 182 ms   last 160 ms", "mono", 8, CYAN)
        txt(d, px + 238, py + 109, "LOG  160  182  210  150  190  175", "mono", 7, MUTED)
        card(img, d, px + 228, py + 268, 208, 116, r=10, accent=MINT)
        txt(d, px + 238, py + 275, "Stall chain trainer", "ui", 9, INK)
        txt(d, px + 238, py + 289, "TIMING  A ~0.2 s + LT", "mono", 7, CYAN)
        txt(d, px + 238, py + 303, "CHAIN 2   BEST 3   LAST 210 ms", "mono", 8, MINT)
        for i in range(5):
            rr(d, px + 238 + i * 18, py + 318, 14, 6, 3, fill=(MINT if i < 2 else DIM))
        wrap(d, px + 238, py + 330, "PERFECT 210 ms  |  hold jump ~0.2 s, then LT", "mono", 7, MUTED, 188, 10)
        txt(d, px + 238, py + 368, "TOTAL 12   PERFECT 7   OFF 2", "mono", 7, MUTED)
        txt(d, px + 228, py + 204, "LEARNED 24 of 96 cells", "mono", 8, MINT)
        txt(d, px + 228, py + 222, "HYPERDRIVE III  >  APEX I  >  APEX II", "mono", 7, MUTED)
        txt(d, px + 228, py + 240, "MAPS  standard 12W 3L  |  hoops 2W 1L", "mono", 7, MUTED)
        wrap(d, px + 228, py + 140, "Reaction time = time from the ball entering 10 m to the first jump, flip, boost or touch. The log keeps the last 8.", "ui", 7, MUTED, 208, 10)
    elif page == "about":
        txt(d, px + 14, py + 12, "Sidestrike Wraith v" + VERSION, "ui", 13, INK)
        txt(d, px + 14, py + 34, "Free auto play bot for Sidestrike Soccer. No key, no ads.", "ui", 8, MUTED)
        txt(d, px + 14, py + 54, "Update check: up to date", "mono", 8, MINT)
        card(img, d, px + 14, py + 74, 424, 64, r=10, accent=CYAN)
        txt(d, px + 24, py + 81, "Last session", "ui", 9, INK)
        txt(d, px + 24, py + 95, "stalls 3 (best chain x2)  goals 1  saves 2  shots 5  |  12 min", "mono", 7, MUTED)
        txt(d, px + 24, py + 107, "FLIP SHOT x3, DASH x2", "mono", 7, MUTED)
        txt(d, px + 24, py + 119, "Sessions saved: 4", "mono", 7, MUTED)
        txt(d, px + 14, py + 146, "Loader: loadstring(game:HttpGet(...loader.luau))()", "mono", 8, MUTED)
        txt(d, px + 14, py + 162, "Repo: github.com/ezurinho/sidestrike-wraith", "mono", 8, MUTED)
        txt(d, px + 14, py + 178, "Stop: UNLOAD button, End key or getgenv().SidestrikeWraith.stop()", "mono", 8, MUTED)
        button(d, px + 14, py + 250, 140, 28, "COPY LOADER", CYAN)
        button(d, px + 164, py + 250, 140, 28, "COPY REPO LINK", CYAN)
        button(d, px + 314, py + 250, 120, 28, "UNLOAD", RED)
        button(d, px + 14, py + 284, 424, 28, "COPY DIAG", CYAN)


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


if __name__ == "__main__":
    main()
