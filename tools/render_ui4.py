"""Render the Sidestrike Wraith panel (WindUI, v4.37) to PNG.

Draws the seven tabs: Home, Toggles, Queue, Tune, Train, Stats, About,
plus the compact mini HUD strip.
Run: python tools/render_ui4.py <out_dir>
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFont

S = 2
W, H = 660, 560
SIDE_W = 200
TOP_H = 44

BG = (11, 13, 16)
SIDE = (14, 17, 22)
CARD = (18, 22, 27)
CARD2 = (26, 32, 39)
LINE = (42, 50, 60)
TEXT = (242, 245, 248)
MUTED = (139, 150, 163)
DIM = (90, 100, 112)
BLUE = (47, 140, 255)
BLUE_DIM = (28, 58, 96)
ORANGE = (255, 106, 43)
ONHERO = (9, 11, 14)
DOT_R = (255, 95, 87)
DOT_Y = (254, 188, 46)
DOT_G = (40, 200, 64)

FONT_CANDIDATES = {
    "bold": ["C:/Windows/Fonts/segoeuib.ttf", "C:/Windows/Fonts/arialbd.ttf", "C:/Windows/Fonts/ARIALNB.TTF"],
    "semi": ["C:/Windows/Fonts/seguisb.ttf", "C:/Windows/Fonts/arialbd.ttf", "C:/Windows/Fonts/ARIALNB.TTF"],
    "body": ["C:/Windows/Fonts/segoeui.ttf", "C:/Windows/Fonts/arial.ttf", "C:/Windows/Fonts/ARIALN.TTF"],
    "mono": ["C:/Windows/Fonts/consola.ttf", "C:/Windows/Fonts/consolab.ttf", "C:/Windows/Fonts/cour.ttf"],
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


def rrect(d, x, y, w, h, r, fill=None, outline=None, width=1):
    d.rounded_rectangle([x * S, y * S, (x + w) * S - 1, (y + h) * S - 1], radius=r * S, fill=fill, outline=outline, width=int(width * S) if outline else 0)


def txt(d, x, y, t, font, size, fill, anchor="la"):
    d.text((x * S, y * S), t, font=F(font, size), fill=fill, anchor=anchor)


def tw(d, t, font, size):
    return d.textlength(t, font=F(font, size)) / S


def wrap(d, x, y, t, font, size, fill, maxw, lh):
    words = t.split(" ")
    line = ""
    for wd in words:
        test = (line + " " + wd).strip()
        if tw(d, test, font, size) > maxw and line:
            txt(d, x, y, line, font, size, fill)
            y += lh
            line = wd
        else:
            line = test
    if line:
        txt(d, x, y, line, font, size, fill)
    return y + lh


def icon(d, name, cx, cy, s, col):
    h = s / 2.0
    lw = max(1, int(round(s * 0.09)))
    if name == "house":
        d.polygon([((cx) * S, (cy - h) * S), ((cx - h) * S, (cy - h * 0.1) * S), ((cx + h) * S, (cy - h * 0.1) * S)], fill=col)
        rect(d, cx - h * 0.72, cy - h * 0.1, h * 1.44, h * 1.0, col)
    elif name == "toggle":
        rrect(d, cx - h, cy - h * 0.6, s, h * 1.2, h * 0.6, outline=col, width=lw)
        d.ellipse([(cx + h * 0.05) * S, (cy - h * 0.32) * S, (cx + h * 0.68) * S, (cy + h * 0.32) * S], fill=col)
    elif name == "list":
        for i in (-1, 0, 1):
            yy = cy + i * h * 0.55
            d.ellipse([(cx - h) * S, (yy - h * 0.14) * S, (cx - h + h * 0.28) * S, (yy + h * 0.14) * S], fill=col)
            rect(d, cx - h * 0.45, yy - h * 0.1, h * 1.45, h * 0.2, col)
    elif name == "sliders":
        for i, kx in ((-1, -0.3), (1, 0.35)):
            yy = cy + i * h * 0.45
            rect(d, cx - h, yy - h * 0.08, s, h * 0.16, col)
            d.ellipse([(cx + kx * h - h * 0.26) * S, (yy - h * 0.26) * S, (cx + kx * h + h * 0.26) * S, (yy + h * 0.26) * S], fill=col)
    elif name == "dumbbell":
        rect(d, cx - h * 0.55, cy - h * 0.14, h * 1.1, h * 0.28, col)
        for kx in (-0.85, 0.85):
            rect(d, cx + kx * h - h * 0.14, cy - h * 0.55, h * 0.28, h * 1.1, col)
        for kx in (-0.55, 0.55):
            rect(d, cx + kx * h - h * 0.1, cy - h * 0.38, h * 0.2, h * 0.76, col)
    elif name == "chart":
        for i, bh in enumerate((0.55, 1.0, 0.75)):
            rect(d, cx - h + i * h * 0.72, cy + h - h * 1.2 * bh, h * 0.46, h * 1.2 * bh, col)
    elif name == "info":
        d.ellipse([(cx - h) * S, (cy - h) * S, (cx + h) * S, (cy + h) * S], outline=col, width=lw)
        d.ellipse([(cx - h * 0.16) * S, (cy - h * 0.55) * S, (cx + h * 0.16) * S, (cy - h * 0.23) * S], fill=col)
        rect(d, cx - h * 0.12, cy - h * 0.05, h * 0.24, h * 0.55, col)
    elif name == "trophy":
        d.pieslice([(cx - h * 0.7) * S, (cy - h) * S, (cx + h * 0.7) * S, (cy + h * 0.35) * S], 0, 180, fill=col)
        rect(d, cx - h * 0.7, cy - h, h * 1.4, h * 0.5, col)
        rect(d, cx - h * 0.12, cy + h * 0.3, h * 0.24, h * 0.45, col)
        rect(d, cx - h * 0.55, cy + h * 0.72, h * 1.1, h * 0.22, col)
    elif name == "copy":
        rrect(d, cx - h * 0.85, cy - h * 0.85, h * 1.3, h * 1.3, h * 0.2, outline=col, width=lw)
        rrect(d, cx - h * 0.35, cy - h * 0.35, h * 1.3, h * 1.3, h * 0.2, fill=BG, outline=col, width=lw)
    elif name == "github":
        d.ellipse([(cx - h) * S, (cy - h) * S, (cx + h) * S, (cy + h) * S], outline=col, width=lw)
        d.polygon([((cx - h * 0.55) * S, (cy - h * 0.75) * S), ((cx - h * 0.25) * S, (cy - h * 0.95) * S), ((cx - h * 0.2) * S, (cy - h * 0.5) * S)], fill=col)
        d.polygon([((cx + h * 0.55) * S, (cy - h * 0.75) * S), ((cx + h * 0.25) * S, (cy - h * 0.95) * S), ((cx + h * 0.2) * S, (cy - h * 0.5) * S)], fill=col)
        d.ellipse([(cx - h * 0.42) * S, (cy - h * 0.1) * S, (cx - h * 0.12) * S, (cy + h * 0.2) * S], fill=col)
        d.ellipse([(cx + h * 0.12) * S, (cy - h * 0.1) * S, (cx + h * 0.42) * S, (cy + h * 0.2) * S], fill=col)
    elif name == "download":
        rect(d, cx - h * 0.12, cy - h, h * 0.24, h * 1.15, col)
        d.polygon([((cx - h * 0.45) * S, (cy + h * 0.05) * S), ((cx + h * 0.45) * S, (cy + h * 0.05) * S), ((cx) * S, (cy + h * 0.55) * S)], fill=col)
        rect(d, cx - h * 0.85, cy + h * 0.72, h * 1.7, h * 0.2, col)
    elif name == "upload":
        rect(d, cx - h * 0.12, cy - h * 0.55, h * 0.24, h * 1.15, col)
        d.polygon([((cx - h * 0.45) * S, (cy - h * 0.35) * S), ((cx + h * 0.45) * S, (cy - h * 0.35) * S), ((cx) * S, (cy - h * 0.95) * S)], fill=col)
        rect(d, cx - h * 0.85, cy + h * 0.72, h * 1.7, h * 0.2, col)
    elif name == "power":
        d.arc([(cx - h * 0.85) * S, (cy - h * 0.7) * S, (cx + h * 0.85) * S, (cy + h) * S], 300, 240, fill=col, width=lw)
        rect(d, cx - h * 0.12, cy - h, h * 0.24, h * 0.95, col)
    elif name == "trash":
        rect(d, cx - h * 0.8, cy - h * 0.65, h * 1.6, h * 0.2, col)
        rect(d, cx - h * 0.3, cy - h * 0.95, h * 0.6, h * 0.22, col)
        rrect(d, cx - h * 0.62, cy - h * 0.45, h * 1.24, h * 1.4, h * 0.15, outline=col, width=lw)
        for kx in (-0.25, 0.25):
            rect(d, cx + kx * h - h * 0.06, cy - h * 0.2, h * 0.12, h * 0.9, col)
    elif name == "clipboard":
        rrect(d, cx - h * 0.72, cy - h * 0.75, h * 1.44, h * 1.65, h * 0.18, outline=col, width=lw)
        rect(d, cx - h * 0.3, cy - h * 0.95, h * 0.6, h * 0.3, col)
        for i in (0, 1):
            rect(d, cx - h * 0.42, cy - h * 0.15 + i * h * 0.42, h * 0.84, h * 0.14, col)
    elif name == "play":
        d.polygon([((cx - h * 0.55) * S, (cy - h * 0.8) * S), ((cx + h * 0.75) * S, (cy) * S), ((cx - h * 0.55) * S, (cy + h * 0.8) * S)], fill=col)
    elif name == "shield":
        d.polygon([((cx) * S, (cy - h) * S), ((cx + h * 0.85) * S, (cy - h * 0.55) * S), ((cx + h * 0.7) * S, (cy + h * 0.45) * S), ((cx) * S, (cy + h) * S), ((cx - h * 0.7) * S, (cy + h * 0.45) * S), ((cx - h * 0.85) * S, (cy - h * 0.55) * S)], outline=col, width=lw)
    elif name == "brain":
        d.ellipse([(cx - h * 0.9) * S, (cy - h * 0.8) * S, (cx + h * 0.9) * S, (cy + h * 0.8) * S], outline=col, width=lw)
        rect(d, cx - h * 0.08, cy - h * 0.6, h * 0.16, h * 1.2, col)
        rect(d, cx - h * 0.5, cy - h * 0.2, h * 0.42, h * 0.14, col)
        rect(d, cx + h * 0.08, cy + h * 0.1, h * 0.42, h * 0.14, col)
    elif name == "crosshair":
        d.ellipse([(cx - h * 0.8) * S, (cy - h * 0.8) * S, (cx + h * 0.8) * S, (cy + h * 0.8) * S], outline=col, width=lw)
        rect(d, cx - h, cy - h * 0.08, h * 2, h * 0.16, col)
        rect(d, cx - h * 0.08, cy - h, h * 0.16, h * 2, col)
    elif name == "cap":
        d.polygon([((cx) * S, (cy - h * 0.7) * S), ((cx + h) * S, (cy - h * 0.15) * S), ((cx) * S, (cy + h * 0.4) * S), ((cx - h) * S, (cy - h * 0.15) * S)], fill=col)
        rect(d, cx + h * 0.55, cy - h * 0.1, h * 0.14, h * 0.85, col)
    elif name == "heart":
        d.ellipse([(cx - h * 0.85) * S, (cy - h * 0.7) * S, (cx + h * 0.1) * S, (cy + h * 0.2) * S], fill=col)
        d.ellipse([(cx - h * 0.1) * S, (cy - h * 0.7) * S, (cx + h * 0.85) * S, (cy + h * 0.2) * S], fill=col)
        d.polygon([((cx - h * 0.82) * S, (cy - h * 0.05) * S), ((cx + h * 0.82) * S, (cy - h * 0.05) * S), ((cx) * S, (cy + h * 0.9) * S)], fill=col)
    elif name == "foot":
        d.ellipse([(cx - h * 0.75) * S, (cy - h * 0.9) * S, (cx - h * 0.05) * S, (cy + h * 0.1) * S], fill=col)
        d.ellipse([(cx + h * 0.05) * S, (cy - h * 0.1) * S, (cx + h * 0.75) * S, (cy + h * 0.9) * S], fill=col)
    elif name == "volume":
        d.polygon([((cx - h * 0.85) * S, (cy - h * 0.3) * S), ((cx - h * 0.35) * S, (cy - h * 0.3) * S), ((cx + h * 0.1) * S, (cy - h * 0.8) * S), ((cx + h * 0.1) * S, (cy + h * 0.8) * S), ((cx - h * 0.35) * S, (cy + h * 0.3) * S), ((cx - h * 0.85) * S, (cy + h * 0.3) * S)], fill=col)
        d.arc([(cx - h * 0.1) * S, (cy - h * 0.55) * S, (cx + h * 0.9) * S, (cy + h * 0.55) * S], 300, 60, fill=col, width=lw)
    elif name == "target":
        d.ellipse([(cx - h * 0.9) * S, (cy - h * 0.9) * S, (cx + h * 0.9) * S, (cy + h * 0.9) * S], outline=col, width=lw)
        d.ellipse([(cx - h * 0.35) * S, (cy - h * 0.35) * S, (cx + h * 0.35) * S, (cy + h * 0.35) * S], fill=col)
    elif name == "flame":
        d.polygon([((cx) * S, (cy - h) * S), ((cx + h * 0.75) * S, (cy + h * 0.35) * S), ((cx + h * 0.35) * S, (cy + h * 0.9) * S), ((cx - h * 0.35) * S, (cy + h * 0.9) * S), ((cx - h * 0.75) * S, (cy + h * 0.35) * S)], fill=col)
    elif name == "minimize":
        rect(d, cx - h * 0.8, cy - h * 0.1, h * 1.6, h * 0.22, col)
    elif name == "repeat":
        d.arc([(cx - h * 0.85) * S, (cy - h * 0.7) * S, (cx + h * 0.85) * S, (cy + h * 0.7) * S], 200, 340, fill=col, width=lw)
        d.arc([(cx - h * 0.85) * S, (cy - h * 0.7) * S, (cx + h * 0.85) * S, (cy + h * 0.7) * S], 20, 160, fill=col, width=lw)
        d.polygon([((cx + h * 0.55) * S, (cy - h * 0.75) * S), ((cx + h * 0.95) * S, (cy - h * 0.35) * S), ((cx + h * 0.45) * S, (cy - h * 0.3) * S)], fill=col)
        d.polygon([((cx - h * 0.55) * S, (cy + h * 0.75) * S), ((cx - h * 0.95) * S, (cy + h * 0.35) * S), ((cx - h * 0.45) * S, (cy + h * 0.3) * S)], fill=col)
    elif name == "skip":
        d.polygon([((cx - h * 0.8) * S, (cy - h * 0.7) * S), ((cx + h * 0.2) * S, (cy) * S), ((cx - h * 0.8) * S, (cy + h * 0.7) * S)], fill=col)
        rect(d, cx + h * 0.35, cy - h * 0.7, h * 0.3, h * 1.4, col)
    elif name == "check":
        d.line([((cx - h * 0.7) * S, (cy) * S), ((cx - h * 0.15) * S, (cy + h * 0.55) * S), ((cx + h * 0.75) * S, (cy - h * 0.55) * S)], fill=col, width=lw + 1)
    elif name == "alert":
        d.ellipse([(cx - h) * S, (cy - h) * S, (cx + h) * S, (cy + h) * S], outline=col, width=lw)
        rect(d, cx - h * 0.1, cy - h * 0.55, h * 0.2, h * 0.65, col)
        d.ellipse([(cx - h * 0.13) * S, (cy + h * 0.3) * S, (cx + h * 0.13) * S, (cy + h * 0.56) * S], fill=col)
    elif name == "chevron":
        d.line([((cx - h * 0.4) * S, (cy - h * 0.25) * S), ((cx) * S, (cy + h * 0.25) * S), ((cx + h * 0.4) * S, (cy - h * 0.25) * S)], fill=col, width=lw + 1)


def section(d, x, y, w, title):
    txt(d, x + 2, y, title.upper(), "semi", 10.5, MUTED)
    rect(d, x, y + 15, w, 1, LINE)
    return y + 20


def card(d, x, y, w, h, fill=CARD):
    rrect(d, x, y, w, h, 12, fill=fill, outline=LINE)
    return y + h


def toggle_card(d, x, y, w, title, desc, ic, on):
    h = 40
    card(d, x, y, w, h)
    rrect(d, x + 10, y + 8, 24, 24, 7, fill=CARD2)
    icon(d, ic, x + 22, y + 20, 13, BLUE if on else MUTED)
    txt(d, x + 42, y + 6, title, "semi", 12, TEXT)
    txt(d, x + 42, y + 21, desc, "body", 9.5, MUTED)
    px = x + w - 46
    rrect(d, px, y + 11, 34, 18, 9, fill=BLUE if on else CARD2, outline=None if on else LINE)
    kx = px + (34 - 15 if on else 2)
    d.ellipse([(kx) * S, (y + 13) * S, (kx + 14) * S, (y + 27) * S], fill=TEXT if on else MUTED)
    return y + h + 3


def dropdown_card(d, x, y, w, title, desc, value, h=40):
    card(d, x, y, w, h)
    txt(d, x + 14, y + 6, title, "semi", 12, TEXT)
    txt(d, x + 14, y + 21, desc, "body", 9.5, MUTED)
    pw = max(70, tw(d, value, "semi", 10.5) + 34)
    px = x + w - pw - 10
    rrect(d, px, y + (h - 24) // 2, pw, 24, 8, fill=CARD2, outline=LINE)
    txt(d, px + 10, y + h // 2, value, "semi", 10.5, TEXT, anchor="lm")
    icon(d, "chevron", px + pw - 13, y + h // 2, 10, MUTED)
    return y + h + 3


def slider_card(d, x, y, w, title, desc, frac, value):
    h = 46
    card(d, x, y, w, h)
    txt(d, x + 14, y + 6, title, "semi", 12, TEXT)
    txt(d, x + 14, y + 21, desc, "body", 9.5, MUTED)
    tx = x + 14
    twd = w - 28 - 44
    ty = y + 38
    rrect(d, tx, ty - 2, twd, 4, 2, fill=CARD2)
    rrect(d, tx, ty - 2, max(4, int(twd * frac)), 4, 2, fill=BLUE)
    kx = tx + int(twd * frac)
    d.ellipse([(kx - 6) * S, (ty - 6) * S, (kx + 6) * S, (ty + 6) * S], fill=TEXT)
    txt(d, x + w - 14, ty, value, "mono", 10, TEXT, anchor="rm")
    return y + h + 3


def keybind_card(d, x, y, w, title, desc, key):
    h = 38
    card(d, x, y, w, h)
    txt(d, x + 14, y + 6, title, "semi", 12, TEXT)
    txt(d, x + 14, y + 21, desc, "body", 9.5, MUTED)
    kw = max(44, tw(d, key, "mono", 10) + 22)
    rrect(d, x + w - kw - 10, y + 9, kw, 22, 7, fill=CARD2, outline=LINE)
    txt(d, x + w - kw / 2 - 10, y + 19, key, "mono", 10, TEXT, anchor="mm")
    return y + h + 3


def paragraph_card(d, x, y, w, title, desc, lines=2, buttons=None, mono=False, h=None):
    lh = 14
    n = min(lines, len(desc))
    bh = 26 if buttons else 0
    if h is None:
        h = 26 + n * lh + (bh + 10 if buttons else 8)
    card(d, x, y, w, h)
    txt(d, x + 14, y + 9, title, "semi", 12.5, TEXT)
    yy = y + 26
    for i in range(n):
        txt(d, x + 14, yy + i * lh, desc[i], "mono" if mono else "body", 9.5 if not mono else 9, MUTED)
    if buttons:
        bx = x + 14
        by = yy + n * lh + 6
        for label, ic, col in buttons:
            bw = tw(d, label, "semi", 10) + 40
            rrect(d, bx, by, bw, 26, 8, fill=col)
            icon(d, ic, bx + 15, by + 13, 11, ONHERO if col != CARD2 else TEXT)
            txt(d, bx + 26, by + 13, label, "semi", 10, ONHERO if col != CARD2 else TEXT, anchor="lm")
            bx += bw + 8
    return y + h + 3


def button_card(d, x, y, w, title, desc, ic, col=None, h=36):
    fill = col or CARD
    rrect(d, x, y, w, h, 10, fill=fill, outline=None if col else LINE)
    rrect(d, x + 8, y + (h - 24) // 2, 24, 24, 7, fill=(255, 255, 255) if col else CARD2)
    icon(d, ic, x + 20, y + h // 2, 13, ONHERO if col else BLUE)
    txt(d, x + 40, y + 6, title, "semi", 11.5, ONHERO if col else TEXT)
    txt(d, x + 40, y + 20, desc, "body", 9, (ONHERO if col else MUTED))
    return y + h + 3


def grid_button(d, x, y, w, label, ic, col=None, h=36):
    rrect(d, x, y, w, h, 9, fill=col or CARD, outline=None if col else LINE)
    icon(d, ic, x + 18, y + h // 2, 12, ONHERO if col else BLUE)
    txt(d, x + 32, y + h // 2, label, "semi", 10.5, ONHERO if col else TEXT, anchor="lm")


def window(img, d, x0, y0, active):
    # shadow + window
    rrect(d, x0 + 3, y0 + 5, W, H, 16, fill=(6, 7, 9))
    rrect(d, x0, y0, W, H, 16, fill=BG, outline=LINE)
    # topbar
    rrect(d, x0, y0, W, TOP_H, 16, fill=CARD)
    rect(d, x0, y0 + TOP_H - 16, W, 16, CARD)
    rect(d, x0, y0 + TOP_H - 1, W, 1, LINE)
    for i, c in enumerate((DOT_R, DOT_Y, DOT_G)):
        cx = x0 + 20 + i * 17
        d.ellipse([(cx - 5) * S, (y0 + 17) * S, (cx + 5) * S, (y0 + 27) * S], fill=c)
    icon(d, "trophy", x0 + 78, y0 + 22, 14, BLUE)
    txt(d, x0 + 92, y0 + 22, "Sidestrike Wraith", "bold", 14, TEXT, anchor="lm")
    txt(d, x0 + 92 + tw(d, "Sidestrike Wraith", "bold", 14) + 12, y0 + 23, "v" + VERSION + "  free  no key", "body", 10, MUTED, anchor="lm")
    # sidebar
    rrect(d, x0, y0 + TOP_H, SIDE_W, H - TOP_H, 16, fill=SIDE)
    rect(d, x0, y0 + TOP_H, SIDE_W, 16, SIDE)
    rect(d, x0 + SIDE_W - 1, y0 + TOP_H, 1, H - TOP_H, LINE)
    tabs = [
        ("Home", "house"),
        ("Toggles", "toggle"),
        ("Queue", "list"),
        ("Tune", "sliders"),
        ("Train", "dumbbell"),
        ("Stats", "chart"),
        ("About", "info"),
    ]
    ty = y0 + TOP_H + 14
    for name, ic in tabs:
        on = name == active
        if on:
            rrect(d, x0 + 10, ty, SIDE_W - 20, 38, 11, fill=BLUE_DIM)
            rect(d, x0 + 10, ty + 9, 3, 20, BLUE)
        icon(d, ic, x0 + 32, ty + 19, 15, BLUE if on else MUTED)
        txt(d, x0 + 50, ty + 19, name, "semi", 12.5, TEXT if on else MUTED, anchor="lm")
        ty += 44
    txt(d, x0 + 18, y0 + H - 40, "v" + VERSION, "mono", 9.5, DIM)
    txt(d, x0 + 18, y0 + H - 24, "RSHIFT HIDE", "mono", 9.5, DIM)


def page_home(d, x, y, w):
    y = section(d, x, y, w, "Live")
    card(d, x, y, w, 52)
    txt(d, x + 14, y + 8, "LOBBY", "bold", 17, TEXT)
    txt(d, x + 14, y + 31, "IDLE  ·  2 - 1  1:12  ·  SAFE  ·  BRAIN OFF", "body", 10.5, MUTED)
    rrect(d, x + w - 78, y + 14, 64, 24, 12, fill=BLUE_DIM)
    d.ellipse([(x + w - 68) * S, (y + 22) * S, (x + w - 60) * S, (y + 30) * S], fill=BLUE)
    txt(d, x + w - 54, y + 26, "LIVE", "semi", 9.5, TEXT, anchor="lm")
    y += 54
    y = section(d, x, y, w, "Quick Actions")
    bw = (w - 8) // 2
    grid_button(d, x, y, bw, "Copy Loader", "copy")
    grid_button(d, x + bw + 8, y, bw, "GitHub", "github")
    y += 40
    grid_button(d, x, y, bw, "Mini HUD", "minimize")
    grid_button(d, x + bw + 8, y, bw, "Unload", "power", ORANGE)
    y += 42
    y = section(d, x, y, w, "Server")
    card(d, x, y, w, 40)
    txt(d, x + 14, y + 5, "Server", "semi", 12, TEXT)
    txt(d, x + 14, y + 21, "Players 8  ·  Ping 42 ms  ·  FPS 60 / 58  ·  Boost used 18  ·  Running 12m 04s", "body", 9.5, MUTED)
    y += 42
    y = section(d, x, y, w, "You")
    card(d, x, y, w, 40)
    txt(d, x + 14, y + 5, "TESTER", "semi", 12, TEXT)
    txt(d, x + 14, y + 21, "Potassium  ·  PC  ·  v" + VERSION + "  ·  Matches 12  ·  Mode SOCCAR", "body", 9.5, MUTED)
    y += 42
    y = section(d, x, y, w, "Mode")
    y = dropdown_card(d, x, y, w, "Game Mode", "Game mode used by Auto Queue.", "soccar")
    y += 1
    y = section(d, x, y, w, "Form")
    card(d, x, y, w, 40)
    txt(d, x + 14, y + 5, "Last 6 matches", "semi", 12, TEXT)
    txt(d, x + 14, y + 21, "W 3-1 +18  ·  L 1-2 -14  ·  W 2-0 +16  ·  W 4-1 +20  ·  D 2-2 0  ·  L 0-1 -12", "body", 9.5, MUTED)
    y += 42
    y = section(d, x, y, w, "Hotkeys")
    card(d, x, y, w, 40)
    txt(d, x + 14, y + 5, "Keys", "semi", 12, TEXT)
    txt(d, x + 14, y + 21, "LSHIFT Auto Play  ·  RSHIFT Hide  ·  F2 Mini HUD  ·  F3 Warmup  ·  END Unload", "body", 9.5, MUTED)


def page_toggles(d, x, y, w):
    defs = [
        ("Auto Play", "Plays matches by itself. Basic feature.", "play", True),
        ("Auto Keeper", "Moves the keeper to block shots.", "shield", True),
        ("AI Brain", "Full plan search: aerials, stalls, pinches.", "brain", False),
        ("Aim At Post", "Aims shots at the open post.", "crosshair", False),
        ("Learning", "Learns online from every match and saves it.", "cap", False),
        ("Humanizer", "Adds human-like delay and mistakes.", "heart", False),
        ("Ground Only", "Never jumps or flies. Stays on the ground.", "foot", False),
        ("Defense Only", "Stays back and defends only.", "shield", False),
        ("Sounds", "Plays a short ping on goals and hits.", "volume", False),
        ("Training", "Repeats the selected drill.", "dumbbell", False),
        ("Shot Auto Next", "Moves to the next shot after 3 hits in a row.", "skip", False),
    ]
    for title, desc, ic, on in defs:
        y = toggle_card(d, x, y, w, title, desc, ic, on)


def page_queue(d, x, y, w):
    y = section(d, x, y, w, "Queue")
    y = toggle_card(d, x, y, w, "Auto Queue", "Joins the queue again after every match.", "repeat", False)
    y = dropdown_card(d, x, y, w, "Mode", "Game mode used by Auto Queue.", "soccar")
    y = dropdown_card(d, x, y, w, "Team Size", "Players per team.", "2")
    y = dropdown_card(d, x, y, w, "Type", "Casual or ranked queue.", "casual")
    y = dropdown_card(d, x, y, w, "Legit Level", "How human the Humanizer looks.", "normal")
    y = dropdown_card(d, x, y, w, "Rank Preset", "Sets reaction, precision, aggro and stick in one click.", "Safe")
    y = dropdown_card(d, x, y, w, "Profile", "One click play style.", "Safe")
    y = dropdown_card(d, x, y, w, "Rank Goal", "Tracks your climb from the rank you have now.", "None")
    y += 2
    y = section(d, x, y, w, "Ladder")
    card(d, x, y, w, 44)
    txt(d, x + 14, y + 6, "Ladder  ·  APEX I", "semi", 12, TEXT)
    txt(d, x + 14, y + 22, "UNR  ·  HD II  ·  HD III  ·  [APEX I]  ·  APEX II  ·  APEX III  ·  LEGEND", "body", 9.5, MUTED)


def page_tune(d, x, y, w):
    y = section(d, x, y, w, "Stick")
    y = slider_card(d, x, y, w, "Stick Power", "How far the stick goes. 100% is full power.", 0.85, "0.85")
    y = slider_card(d, x, y, w, "Stick Speed", "How fast the bot moves the stick.", 0.50, "0.50")
    y = section(d, x, y, w, "Keys")
    y = keybind_card(d, x, y, w, "Auto Play", "Turns Auto Play on or off.", "LSHIFT")
    y = keybind_card(d, x, y, w, "Hide Panel", "Cycles panel, mini HUD and hidden.", "RSHIFT")
    y = keybind_card(d, x, y, w, "Mini HUD", "Shows or hides the mini HUD.", "F2")
    y = keybind_card(d, x, y, w, "Warmup", "Starts or stops the warmup.", "F3")
    y = section(d, x, y, w, "Drill")
    y = dropdown_card(d, x, y, w, "Drill", "Drill used by Training.", "free")
    y = section(d, x, y, w, "Model")
    y = button_card(d, x, y, w, "Export Model", "Copy the learned brain to the clipboard.", "copy")
    y = button_card(d, x, y, w, "Import Model", "Load the learned brain from the clipboard.", "download")


def page_train(d, x, y, w):
    y = section(d, x, y, w, "Warmup")
    y = paragraph_card(d, x, y, w, "Warmup", ["Pick one shot. The bot repeats it and gives live feedback.", "Progress is saved."], 2, [("Start / Stop Warmup", "flame", BLUE)])
    y = section(d, x, y, w, "Shot Trainer")
    y = toggle_card(d, x, y, w, "Shot Trainer", "Repeats the selected shot and gives live feedback.", "target", False)
    y = dropdown_card(d, x, y, w, "Shot", "Shot used by the Shot Trainer.", "FLIP SHOT")
    card(d, x, y, w, 112)
    txt(d, x + 14, y + 10, "FLIP SHOT", "bold", 16, TEXT)
    txt(d, x + w - 14, y + 14, "HITS 3 / 5  ·  BEST x2  ·  STREAK x2", "mono", 9, BLUE, anchor="ra")
    txt(d, x + 14, y + 36, "TIMING  jump + flip at 2.8 m", "mono", 9, MUTED)
    txt(d, x + 14, y + 50, "KEYS  A + direction", "mono", 9, MUTED)
    txt(d, x + 14, y + 64, "jump, then flip into the ball", "body", 9.5, DIM)
    txt(d, x + 14, y + 80, "HIT!  FLIP SHOT  STREAK x2", "semi", 11, TEXT)
    rrect(d, x + 14, y + 100, w - 28, 4, 2, fill=CARD2)
    rrect(d, x + 14, y + 100, int((w - 28) * 0.6), 4, 2, fill=BLUE)
    y += 116
    card(d, x, y, w, 44)
    txt(d, x + 14, y + 6, "Shot list", "semi", 12, TEXT)
    txt(d, x + 14, y + 22, "FLIP SHOT 3/5  ·  PURPLE SHOT 1/4  ·  GOLD SHOT 0/2  ·  AERIAL 2/6  ·  DASH 0/1", "body", 9.5, MUTED)


def page_stats(d, x, y, w):
    y = section(d, x, y, w, "This Game")
    card(d, x, y, w, 52)
    txt(d, x + 14, y + 8, "Win rate 50%", "bold", 16, TEXT)
    txt(d, x + 14, y + 30, "W 32  ·  L 16  ·  Streak 3  ·  Best 7  ·  Goals 48  ·  Saves 61  ·  Avg 1.0", "body", 9.5, MUTED)
    rrect(d, x + 14, y + 45, w - 28, 4, 2, fill=CARD2)
    rrect(d, x + 14, y + 45, int((w - 28) * 0.5), 4, 2, fill=BLUE)
    y += 54
    card(d, x, y, w, 42)
    txt(d, x + 14, y + 5, "Rank  APEX I  (was HYPERDRIVE III)", "semi", 12, TEXT)
    txt(d, x + 14, y + 21, "ALL 48 games  32W 16L  48 goals  |  S 5W 2L  |  LEARNED 41/192", "body", 9.5, MUTED)
    y += 44
    card(d, x, y, w, 76)
    txt(d, x + 14, y + 5, "Match history", "semi", 12, TEXT)
    rows = [
        ("W", "3-1", "G2 S1 ST3", "+18", BLUE),
        ("L", "1-2", "G0 S2 ST1", "-14", ORANGE),
        ("W", "2-0", "G1 S1 ST2", "+16", BLUE),
        ("W", "4-1", "G3 S0 ST4", "+20", BLUE),
    ]
    for i, (tag, sc, meta, dlt, col) in enumerate(rows):
        ry = y + 22 + i * 13
        txt(d, x + 14, ry, tag, "bold", 10, col)
        txt(d, x + 32, ry, sc, "mono", 9.5, TEXT)
        txt(d, x + 76, ry, meta, "mono", 9, MUTED)
        txt(d, x + w - 14, ry, dlt, "mono", 9.5, col, anchor="ra")
    y += 78
    y = section(d, x, y, w, "Rank Goal")
    card(d, x, y, w, 46)
    txt(d, x + 14, y + 5, "Rank goal APEX II", "semi", 12, TEXT)
    txt(d, x + 14, y + 21, "NOW APEX I 1320  |  1 of 2 tiers", "mono", 9, MUTED)
    rrect(d, x + 14, y + 36, w - 28, 4, 2, fill=CARD2)
    rrect(d, x + 14, y + 36, int((w - 28) * 0.5), 4, 2, fill=BLUE)
    y += 48
    y = section(d, x, y, w, "Coach")
    card(d, x, y, w, 52)
    txt(d, x + 14, y + 5, "Coach", "semi", 12, TEXT)
    txt(d, x + 14, y + 21, "WIN 3-1  ·  goals 2  ·  saves 1  ·  stalls 3 (best x2)", "mono", 9, TEXT)
    txt(d, x + 14, y + 35, "TIP  chain the stall with jump ~0.2 s + LT", "mono", 9, BLUE)
    y += 54
    card(d, x, y, w, 34)
    txt(d, x + 14, y + 5, "Rival", "semi", 11.5, TEXT)
    txt(d, x + 14, y + 19, "RIVAL  shadow 3 goals (1 high)", "mono", 9, MUTED)
    y += 36
    card(d, x, y, w, 34)
    txt(d, x + 14, y + 5, "Reaction time", "semi", 11.5, TEXT)
    txt(d, x + 14, y + 19, "avg 118 ms  ·  last 104 ms  ·  log 104 118 96 121", "mono", 9, MUTED)
    y += 36
    y = section(d, x, y, w, "Stall Chain Trainer")
    card(d, x, y, w, 56)
    txt(d, x + 14, y + 6, "Chain 2  ·  Best 3  ·  Last 210 ms", "semi", 12, TEXT)
    txt(d, x + 14, y + 22, "TIMING  A ~0.2 s + LT", "mono", 9, MUTED)
    txt(d, x + 14, y + 36, "PERFECT  ·  TOTAL 12  ·  PERFECT 7  ·  OFF 2", "mono", 9, BLUE)


def page_about(d, x, y, w):
    y = section(d, x, y, w, "Sidestrike Wraith")
    card(d, x, y, w, 44)
    txt(d, x + 14, y + 7, "Sidestrike Wraith  v" + VERSION, "bold", 15, TEXT)
    txt(d, x + 14, y + 26, "Free  ·  no key  ·  Update check: up to date", "body", 9.5, MUTED)
    y += 46
    card(d, x, y, w, 52)
    txt(d, x + 14, y + 5, "Loader", "semi", 12, TEXT)
    txt(d, x + 14, y + 21, 'loadstring(game:HttpGet(".../main/loader.luau"))()', "mono", 9, MUTED)
    txt(d, x + 14, y + 35, "Repo: github.com/ezurinho/sidestrike-wraith", "mono", 9, MUTED)
    y += 54
    card(d, x, y, w, 52)
    txt(d, x + 14, y + 5, "Last session", "semi", 12, TEXT)
    txt(d, x + 14, y + 21, "stalls 5 (best chain x2)  goals 2  saves 3  shots 8  |  14 min", "mono", 9, MUTED)
    txt(d, x + 14, y + 35, "Sessions saved: 4", "mono", 9, MUTED)
    y += 54
    y = section(d, x, y, w, "Actions")
    y = button_card(d, x, y, w, "Copy Loader", "Copy the loader line to the clipboard.", "copy")
    y = button_card(d, x, y, w, "Copy Repo Link", "Copy the GitHub link.", "github")
    y = button_card(d, x, y, w, "Unload", "Stop the bot and remove the panel.", "power", ORANGE)
    y = section(d, x, y, w, "Backup")
    y = button_card(d, x, y, w, "Export All", "Copy settings and stats as text.", "download")
    y = button_card(d, x, y, w, "Import All", "Load settings and stats from the clipboard.", "upload")
    y = button_card(d, x, y, w, "Reset Player", "Clear this player's file. Click twice.", "trash", ORANGE)
    y = button_card(d, x, y, w, "Copy Diag", "Copy the diagnostic text for bug reports.", "clipboard")


PAGES = {
    "home": ("Home", page_home),
    "toggles": ("Toggles", page_toggles),
    "queue": ("Queue", page_queue),
    "tune": ("Tune", page_tune),
    "train": ("Train", page_train),
    "stats": ("Stats", page_stats),
    "about": ("About", page_about),
}


def mini_hud(d, x0, y0):
    rrect(d, x0, y0, 236, 28, 6, fill=BG, outline=LINE)
    rect(d, x0 + 2, y0 + 2, 2, 24, BLUE)
    rrect(d, x0 + 7, y0 + 4, 20, 20, 5, fill=BLUE)
    txt(d, x0 + 17, y0 + 14, "W", "bold", 11, ONHERO, anchor="mm")
    txt(d, x0 + 33, y0 + 14, "60 FPS", "mono", 9.5, TEXT, anchor="lm")
    txt(d, x0 + 83, y0 + 14, "42 MS", "mono", 9.5, MUTED, anchor="lm")
    txt(d, x0 + 128, y0 + 14, "32W 16L", "mono", 9.5, TEXT, anchor="lm")
    txt(d, x0 + 212, y0 + 14, "W3", "bold", 11, BLUE, anchor="rm")
    txt(d, x0 + 228, y0 + 13, "x", "semi", 11, DIM, anchor="mm")


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else "docs/renders"
    os.makedirs(out, exist_ok=True)
    for page, (title, fn) in PAGES.items():
        img = Image.new("RGBA", ((W + 24) * S, (H + 24) * S), (8, 9, 12, 255))
        d = ImageDraw.Draw(img)
        x0, y0 = 12, 12
        window(img, d, x0, y0, title)
        fn(d, x0 + SIDE_W + 16, y0 + TOP_H + 14, W - SIDE_W - 32)
        path = os.path.join(out, "ui-v4-%s.png" % page)
        img.convert("RGB").save(path)
        print("wrote", path)
    img = Image.new("RGBA", (276 * S, 68 * S), (8, 9, 12, 255))
    d = ImageDraw.Draw(img)
    mini_hud(d, 20, 20)
    path = os.path.join(out, "ui-v4-mini.png")
    img.convert("RGB").save(path)
    print("wrote", path)
    print("fonts:", _used)


if __name__ == "__main__":
    main()
