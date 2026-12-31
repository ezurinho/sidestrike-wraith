"""Render the Sidestrike Wraith panel (Wraith UI, match sheet) to PNG.

Draws the Home page, the Stats page and the mini HUD strip with the same
palette, type and spacing the library uses at runtime (v5.8.0: crop marks,
ledger rule, numbered tabs, ink active tab, footer sheet index, ON/OFF
labels, ruler ticks, Badges card).
Run: python tools/render_ui5.py <out_dir>
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFont

S = 2
W, H = 660, 560

PAPER = (243, 238, 227)
CARD = (251, 248, 240)
INK = (25, 23, 18)
SOFT = (108, 101, 87)
RULE = (207, 197, 176)
ACCENT = (77, 159, 255)
GOOD = (31, 138, 76)
BAD = (198, 58, 31)
PURPLE = (176, 108, 255)
CROP = (134, 130, 122)

FONTS = {
    "head": ["C:/Windows/Fonts/impact.ttf", "C:/Windows/Fonts/segoeuib.ttf", "C:/Windows/Fonts/arialbd.ttf"],
    "data": ["C:/Windows/Fonts/consola.ttf", "C:/Windows/Fonts/cour.ttf"],
    "mark": ["C:/Windows/Fonts/georgiab.ttf", "C:/Windows/Fonts/courbd.ttf", "C:/Windows/Fonts/consolab.ttf"],
}
_cache = {}


def F(kind, size):
    key = (kind, size)
    if key in _cache:
        return _cache[key]
    for p in FONTS[kind]:
        if os.path.isfile(p):
            f = ImageFont.truetype(p, int(size * S))
            _cache[key] = f
            return f
    f = ImageFont.load_default()
    _cache[key] = f
    return f


def tw(d, t, kind, size):
    return d.textlength(t, font=F(kind, size)) / S


def txt(d, x, y, t, kind, size, fill, anchor="la"):
    d.text((x * S, y * S), t, font=F(kind, size), fill=fill, anchor=anchor)


def track(s):
    return " ".join(list(str(s).upper()))


def wrap(d, x, y, t, kind, size, fill, maxw, lh):
    for para in str(t).splitlines():
        words = para.split(" ")
        line = ""
        for w in words:
            test = (line + " " + w).strip()
            if tw(d, test, kind, size) > maxw and line:
                txt(d, x, y, line, kind, size, fill)
                y += lh
                line = w
            else:
                line = test
        if line:
            txt(d, x, y, line, kind, size, fill)
            y += lh
    return y


def rect(d, x, y, w, h, fill, outline=None, width=1):
    d.rectangle([x * S, y * S, (x + w) * S - 1, (y + h) * S - 1], fill=fill, outline=outline, width=width * S)


def sheet():
    img = Image.new("RGB", (W * S, H * S), (232, 226, 212))
    d = ImageDraw.Draw(img)
    rect(d, 5, 5, W, H, (25, 23, 18))
    rect(d, 0, 0, W, H, PAPER, outline=(25, 23, 18), width=1)
    # crop marks at the four corners
    for cx, dx in ((4, 1), (W - 5, -1)):
        for cy, dy in ((4, 1), (H - 5, -1)):
            hx = cx if dx > 0 else cx - 7
            vy = cy if dy > 0 else cy - 7
            rect(d, hx, cy, 8, 1, CROP)
            rect(d, cx, vy, 1, 8, CROP)
    # ledger margin rule
    rect(d, 8, 86, 1, H - 114, RULE)
    return img, d


def topbar(d, version="5.8.0"):
    rect(d, 14, 10, 26, 26, INK)
    txt(d, 27, 22, "W", "mark", 15, PAPER, "mm")
    rect(d, 14, 34, 26, 2, ACCENT)
    txt(d, 48, 10, track("SIDESTRIKE WRAITH"), "head", 17, INK)
    txt(d, 48, 29, "v" + version + "  free  no key", "data", 9, SOFT)
    chip = " " + track("v" + version) + " "
    cw = tw(d, chip, "data", 8) + 14
    cx = W - 78 - cw
    rect(d, cx, 15, cw, 18, INK)
    rect(d, cx, 15, 2, 18, ACCENT)
    txt(d, cx + cw / 2 + 1, 24, chip, "data", 8, PAPER, "mm")
    txt(d, W - 40, 23, "–", "head", 16, SOFT, "mm")
    txt(d, W - 16, 23, "×", "head", 17, SOFT, "mm")
    rect(d, 0, 45, W, 1, RULE)


def tabs(d, names, active=0):
    x = 0
    for i, n in enumerate(names):
        w = 40 + len(n) * 9
        on = i == active
        if on:
            rect(d, x, 46, w, 33, INK)
        num_col = ACCENT if on else SOFT
        lab_col = PAPER if on else SOFT
        txt(d, x + 8, 62, "%02d" % (i + 1), "data", 8, num_col, "lm")
        txt(d, x + 23, 62, track(n), "head", 12, lab_col, "lm")
        if on:
            rect(d, x, 76, w, 3, ACCENT)
        x += w
    rect(d, 0, 79, W, 1, RULE)


def section(d, y, label):
    rect(d, 14, y + 7, 4, 4, ACCENT)
    txt(d, 24, y, track(label), "head", 10, SOFT)
    lx = 24 + len(label) * 12 + 10
    rect(d, lx, y + 7, W - 14 - lx, 1, RULE)
    return y + 18


def card(d, y, title, desc, x=14, w=W - 28, accent_bar=INK, title_col=INK, right=None, h=None, right_col=ACCENT):
    lines = 0
    if desc:
        for part in str(desc).splitlines():
            lines += max(1, int(tw(d, part, "data", 11) // (w - 26)) + 1)
    hh = h or (12 + 20 + (4 + lines * 15 if desc else 0) + 8)
    rect(d, x, y, w, hh, CARD, outline=RULE)
    rect(d, x, y, 3, hh, accent_bar)
    txt(d, x + 13, y + 8, title, "head", 14, title_col)
    if right:
        txt(d, x + w - 12, y + 8 + 9, right, "data", 10, right_col, "rm")
    if desc:
        wrap(d, x + 13, y + 28, desc, "data", 11, SOFT, w - 26, 15)
    return y + hh + 8


def button(d, y, title, desc, x=14, w=W - 28, primary=False):
    hh = 40 if desc else 32
    bg = ACCENT if primary else CARD
    rect(d, x, y, w, hh, bg, outline=None if primary else RULE)
    txt(d, x + 12, y + 8, title, "head", 13, PAPER if primary else INK)
    if desc:
        txt(d, x + 12, y + 24, desc, "data", 10, PAPER if primary else SOFT)
    txt(d, x + w - 14, y + hh / 2, "›", "head", 18, PAPER if primary else SOFT, "mm")
    return y + hh + 8


def switch(d, x, y, on):
    rect(d, x, y, 40, 20, ACCENT if on else RULE)
    rect(d, x + (20 if on else 2), y + 2, 16, 16, PAPER if on else INK)
    txt(d, x - 8, y + 10, "ON" if on else "OFF", "data", 8, ACCENT if on else SOFT, "rm")


def bar(d, y, title, pct, desc=None):
    lines = 0
    if desc:
        for part in str(desc).splitlines():
            lines += max(1, int(tw(d, part, "data", 11) // (W - 26)) + 1)
    hh = 12 + 20 + (4 + lines * 15 if desc else 0) + 8 + 14
    rect(d, 14, y, W - 28, hh, CARD, outline=RULE)
    txt(d, 27, y + 8, title, "head", 14, INK)
    txt(d, W - 26, y + 11, "%d%%" % int(round(pct * 100)), "data", 11, ACCENT, "ra")
    ty = y + 30
    if desc:
        ty = wrap(d, 27, y + 28, desc, "data", 11, SOFT, W - 52, 15) + 4
    rect(d, 27, ty, W - 56, 8, RULE)
    rect(d, 27, ty, max(1, int((W - 56) * pct)), 8, ACCENT)
    for i in range(5):
        tx = 27 + (W - 56 - 1) * i / 4
        rect(d, tx, ty + 12, 1, 4, RULE)
    return y + hh + 8


def foot(d, active, names, desc=""):
    rect(d, 0, H - 24, W, 24, PAPER)
    txt(d, 14, H - 22, "WRAITH  ·  MATCH SHEET  ·  SIDESTRIKEWRAITH", "data", 8, SOFT)
    page = "%02d / %02d" % (active + 1, len(names))
    if desc:
        page += "  ·  " + desc.upper()
    txt(d, W - 14, H - 22, page, "data", 8, SOFT, "ra")


TABS = ["Home", "Toggles", "Queue", "Tune", "Train", "Stats", "About"]


def home():
    img, d = sheet()
    topbar(d)
    tabs(d, TABS, 0)
    y = 90
    y = section(d, y, "Live")
    y = card(d, y, "RANKED  2 - 1  OT", "ATTACK  ·  NET POP  ·  SAFE  ·  BRAIN OFF", right="LIVE")
    y = section(d, y, "Session")
    y = card(d, y, "Session", "W 2  L 1  ·  goals 3  ·  saves 2  ·  kickoffs 4/6  ·  assists 1  ·  stalls 4  ·  best chain x2")
    y = section(d, y, "Agent")
    y = card(d, y, "Agent", "Agent: ON  ·  last: profile Defense  ·  why: form 1W 3L  ·  decisions 12  ·  wins 8 (67%)", accent_bar=PURPLE, title_col=PURPLE, right="AGENT")
    y = section(d, y, "Quick Actions")
    y = button(d, y, "Copy Loader", "Copy the loader line to the clipboard")
    y = button(d, y, "GitHub", "Copy the repo link to the clipboard")
    y = button(d, y, "Mini HUD", "Hide the panel and show the small strip")
    y = button(d, y, "Unload", "Stop the bot and remove the panel", primary=True)
    foot(d, 0, TABS, "Live status")
    return img


def stats():
    img, d = sheet()
    topbar(d)
    tabs(d, TABS, 5)
    y = 90
    y = section(d, y, "This Game")
    y = bar(d, y, "Win rate", 0.80, "W 12  ·  L 3  ·  Streak 6  ·  Best 6  ·  Goals 34  ·  Saves 21  ·  Avg 2.8  ·  OVERTIME  2W 1L  ·  3 games")
    y = card(d, y, "Rank  APEX II", "ALL 15 games  12W 3L  34 goals  |  S 5W 2L  |  LEARNED 4/40  |  RANK GOAL APEX III 1 of 2 tiers")
    y = section(d, y, "Milestones")
    y = card(d, y, "Milestones", "100 Wins 41/100  ·  Veteran 12/100  ·  Goal Machine 34/250  ·  Win Streak 6/10\nLAST SEASON  level 14  ·  pass tier 20")
    y = section(d, y, "Badges")
    y = card(d, y, "Badges", "STARTER BADGES  Welcome done  ·  Tutorial Graduate done  ·  First Goal done  ·  First Win done  ·  First Save 0/1  ·  Toolbox Opener 0/1\nRANK BADGES  Nitro Rank done  ·  Velocity Rank done  ·  Overdrive Rank 0/1  ·  Hyperdrive Rank 0/1")
    foot(d, 5, TABS, "Wins, rank and coach")
    return img


def mini():
    w, h = 236, 28
    img = Image.new("RGB", (w * S, h * S), (232, 226, 212))
    d = ImageDraw.Draw(img)
    rect(d, 0, 0, w, h, PAPER, outline=(25, 23, 18), width=1)
    rect(d, 0, 0, 4, h, ACCENT)
    rect(d, 9, 4, 20, 20, INK)
    txt(d, 19, 14, "W", "mark", 12, PAPER, "mm")
    for sx in (79, 125):
        rect(d, sx, 8, 1, 12, RULE)
    txt(d, 34, 8, "58 FPS", "data", 10, INK)
    txt(d, 84, 8, "42 MS", "data", 10, SOFT)
    txt(d, 130, 8, "12W 3L", "data", 10, INK)
    txt(d, 226, 8, "x4", "data", 10, ACCENT, "ra")
    txt(d, 220, 8, "×", "head", 12, SOFT, "ra")
    return img


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "docs", "renders")
    os.makedirs(out, exist_ok=True)
    for name, img in (("ui-v5-home.png", home()), ("ui-v5-stats.png", stats()), ("ui-v5-mini.png", mini())):
        p = os.path.join(out, name)
        img.save(p)
        print("wrote", p)


if __name__ == "__main__":
    main()
