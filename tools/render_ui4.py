"""Render the Sidestrike Wraith panel (WindUI, midnight indigo glass) to PNG.

Draws the seven tabs: Home, Toggles, Queue, Tune, Train, Stats, About,
the compact mini HUD strip, and the fallback notice card shown when
WindUI cannot load.
Run: python tools/render_ui4.py <out_dir>
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

S = 2
W, H = 660, 560
SIDE_W = 200
TOP_H = 44

BG = (10, 14, 26)
BG_TOP = (15, 21, 42)
SIDE = (12, 17, 32)
CARD = (19, 26, 46)
CARD2 = (28, 38, 66)
LINE = (40, 52, 86)
LINE2 = (58, 74, 118)
TEXT = (244, 247, 255)
MUTED = (156, 168, 200)
DIM = (120, 132, 170)
BLUE = (77, 159, 255)
BLUE_DIM = (30, 62, 124)
VIOLET = (139, 108, 255)
PURPLE = (176, 108, 255)
PURPLE_DIM = (38, 27, 68)
PURPLE_EDGE = (104, 68, 184)
ORANGE = (255, 122, 61)
GREEN = (43, 213, 118)
ONHERO = (8, 14, 28)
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


_IMG = None


def spaced_txt(d, x, y, t, font, size, fill, sp=0.9):
    cx = x
    for ch in t:
        txt(d, cx, y, ch, font, size, fill)
        cx += tw(d, ch, font, size) + sp
    return cx


def paste_grad(x, y, w, h, c1, c2, r=0, vertical=False):
    img = _IMG
    if img is None:
        return
    gw, gh = max(1, int(round(w * S))), max(1, int(round(h * S)))
    g = Image.new("RGB", (gw, gh), c1)
    gp = g.load()
    if vertical:
        for j in range(gh):
            t = j / max(1, gh - 1)
            col = (int(c1[0] + (c2[0] - c1[0]) * t), int(c1[1] + (c2[1] - c1[1]) * t), int(c1[2] + (c2[2] - c1[2]) * t))
            for i in range(gw):
                gp[i, j] = col
    else:
        for i in range(gw):
            t = i / max(1, gw - 1)
            col = (int(c1[0] + (c2[0] - c1[0]) * t), int(c1[1] + (c2[1] - c1[1]) * t), int(c1[2] + (c2[2] - c1[2]) * t))
            for j in range(gh):
                gp[i, j] = col
    mask = Image.new("L", (gw, gh), 0)
    md = ImageDraw.Draw(mask)
    rad = int(r * S)
    if rad > 0:
        md.rounded_rectangle([0, 0, gw - 1, gh - 1], radius=rad, fill=255)
    else:
        md.rectangle([0, 0, gw - 1, gh - 1], fill=255)
    img.paste(g, (int(round(x * S)), int(round(y * S))), mask)


def make_bg(w, h):
    img = Image.new("RGB", (w, h), BG)
    d = ImageDraw.Draw(img)
    for yy in range(h):
        t = yy / max(1, h - 1)
        c = (int(BG_TOP[0] + (BG[0] - BG_TOP[0]) * t), int(BG_TOP[1] + (BG[1] - BG_TOP[1]) * t), int(BG_TOP[2] + (BG[2] - BG_TOP[2]) * t))
        d.line([(0, yy), (w, yy)], fill=c)
    glow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([w * 0.48, -h * 0.22, w * 1.18, h * 0.42], fill=(118, 88, 255, 74))
    gd.ellipse([-w * 0.2, h * 0.5, w * 0.5, h * 1.15], fill=(56, 140, 255, 62))
    glow = glow.filter(ImageFilter.GaussianBlur(radius=60 * S))
    img = Image.alpha_composite(img.convert("RGBA"), glow).convert("RGB")
    return img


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
    elif name == "bot":
        rrect(d, cx - h * 0.85, cy - h * 0.5, h * 1.7, h * 1.3, h * 0.32, outline=col, width=lw)
        rect(d, cx - h * 0.5, cy - h * 0.02, h * 0.3, h * 0.3, col)
        rect(d, cx + h * 0.2, cy - h * 0.02, h * 0.3, h * 0.3, col)
        rect(d, cx - h * 0.08, cy - h * 0.88, h * 0.16, h * 0.38, col)
        d.ellipse([(cx - h * 0.18) * S, (cy - h * 1.05) * S, (cx + h * 0.18) * S, (cy - h * 0.7) * S], fill=col)
        rect(d, cx - h * 0.4, cy + h * 0.42, h * 0.8, h * 0.12, col)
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
    elif name == "shuffle":
        d.line([((cx - h * 0.85) * S, (cy - h * 0.45) * S), ((cx + h * 0.85) * S, (cy + h * 0.45) * S)], fill=col, width=lw + 1)
        d.line([((cx - h * 0.85) * S, (cy + h * 0.45) * S), ((cx + h * 0.85) * S, (cy - h * 0.45) * S)], fill=col, width=lw + 1)
        d.polygon([((cx + h * 0.55) * S, (cy + h * 0.15) * S), ((cx + h * 0.95) * S, (cy + h * 0.55) * S), ((cx + h * 0.45) * S, (cy + h * 0.6) * S)], fill=col)
        d.polygon([((cx + h * 0.55) * S, (cy - h * 0.15) * S), ((cx + h * 0.95) * S, (cy - h * 0.55) * S), ((cx + h * 0.45) * S, (cy - h * 0.6) * S)], fill=col)
    elif name == "calendar":
        rrect(d, cx - h * 0.8, cy - h * 0.7, h * 1.6, h * 1.5, h * 0.18, outline=col, width=lw)
        rect(d, cx - h * 0.8, cy - h * 0.7, h * 1.6, h * 0.3, col)
        rect(d, cx - h * 0.4, cy - h * 0.95, h * 0.2, h * 0.45, col)
        rect(d, cx + h * 0.2, cy - h * 0.95, h * 0.2, h * 0.45, col)
    elif name == "chevron":
        d.line([((cx - h * 0.4) * S, (cy - h * 0.25) * S), ((cx) * S, (cy + h * 0.25) * S), ((cx + h * 0.4) * S, (cy - h * 0.25) * S)], fill=col, width=lw + 1)


def section(d, x, y, w, title):
    rect(d, x, y + 1, 3, 10, BLUE)
    spaced_txt(d, x + 9, y, title.upper(), "semi", 9.5, MUTED, 0.9)
    rect(d, x, y + 13, w, 1, LINE)
    return y + 16


def card(d, x, y, w, h, fill=CARD):
    rrect(d, x, y, w, h, 12, fill=fill, outline=LINE)
    rect(d, x + 14, y + 1, w - 28, 1, LINE2)
    return y + h


def toggle_card(d, x, y, w, title, desc, ic, on, accent=None, tag=None):
    h = 34
    purple = accent == PURPLE
    card(d, x, y, w, h, fill=(23, 21, 48) if purple else CARD)
    acc = accent or BLUE
    rrect(d, x + 9, y + 7, 20, 20, 7, fill=(PURPLE_DIM if on else (28, 23, 54)) if purple else (BLUE_DIM if on else CARD2), outline=acc if (on or purple) else None)
    icon(d, ic, x + 19, y + 17, 11, acc if on else (PURPLE if purple else MUTED))
    txt(d, x + 36, y + 4, title, "semi", 11.5, PURPLE if purple else TEXT)
    if tag:
        twd = tw(d, tag, "bold", 7.5) + 12
        tx = x + 36 + tw(d, title, "semi", 11.5) + 7
        rrect(d, tx, y + 4, twd, 12, 6, fill=PURPLE_DIM, outline=PURPLE)
        txt(d, tx + twd / 2, y + 10, tag, "bold", 7.5, (222, 204, 255), anchor="mm")
    txt(d, x + 36, y + 17, desc, "body", 8.8, MUTED)
    px = x + w - 44
    if on:
        paste_grad(px, y + 9, 32, 16, acc, VIOLET, 8)
    else:
        rrect(d, px, y + 9, 32, 16, 8, fill=CARD2, outline=acc if purple else LINE)
    kx = px + (32 - 14 if on else 2)
    d.ellipse([(kx) * S, (y + 11) * S, (kx + 13) * S, (y + 24) * S], fill=TEXT if on else MUTED)
    return y + h + 3


def dropdown_card(d, x, y, w, title, desc, value, h=30):
    card(d, x, y, w, h)
    txt(d, x + 12, y + 3, title, "semi", 11.5, TEXT)
    txt(d, x + 12, y + 15, desc, "body", 8.8, MUTED)
    pw = max(64, tw(d, value, "semi", 10) + 30)
    px = x + w - pw - 8
    rrect(d, px, y + (h - 22) // 2, pw, 22, 8, fill=CARD2, outline=LINE)
    txt(d, px + 9, y + h // 2, value, "semi", 10, TEXT, anchor="lm")
    icon(d, "chevron", px + pw - 12, y + h // 2, 9, MUTED)
    return y + h + 3


def slider_card(d, x, y, w, title, desc, frac, value):
    h = 38
    card(d, x, y, w, h)
    txt(d, x + 12, y + 3, title, "semi", 11.5, TEXT)
    txt(d, x + 12, y + 15, desc, "body", 8.8, MUTED)
    tx = x + 12
    twd = w - 24 - 40
    ty = y + 31
    rrect(d, tx, ty - 2, twd, 4, 2, fill=CARD2)
    fw = max(4, int(twd * frac))
    paste_grad(tx, ty - 2, fw, 4, BLUE, VIOLET, 2)
    kx = tx + int(twd * frac)
    d.ellipse([(kx - 6) * S, (ty - 6) * S, (kx + 6) * S, (ty + 6) * S], fill=BLUE)
    d.ellipse([(kx - 4) * S, (ty - 4) * S, (kx + 4) * S, (ty + 4) * S], fill=TEXT)
    txt(d, x + w - 12, ty, value, "mono", 9.5, TEXT, anchor="rm")
    return y + h + 3


def keybind_card(d, x, y, w, title, desc, key):
    h = 30
    card(d, x, y, w, h)
    txt(d, x + 12, y + 3, title, "semi", 11.5, TEXT)
    txt(d, x + 12, y + 15, desc, "body", 8.8, MUTED)
    kw = max(40, tw(d, key, "mono", 9.5) + 20)
    rrect(d, x + w - kw - 8, y + 5, kw, 20, 7, fill=CARD2, outline=LINE2)
    txt(d, x + w - kw / 2 - 8, y + 15, key, "mono", 9.5, TEXT, anchor="mm")
    return y + h + 3


def paragraph_card(d, x, y, w, title, desc, lines=2, buttons=None, mono=False, h=None):
    lh = 12
    n = min(lines, len(desc))
    bh = 30 if buttons else 0
    if h is None:
        h = 20 + n * lh + (bh + 4 if buttons else 5)
    card(d, x, y, w, h)
    txt(d, x + 12, y + 5, title, "semi", 11.5, TEXT)
    yy = y + 18
    for i in range(n):
        txt(d, x + 12, yy + i * lh, desc[i], "mono" if mono else "body", 9 if not mono else 8.5, MUTED)
    if buttons:
        bx = x + 12
        by = yy + n * lh + 3
        for label, ic, col in buttons:
            bw = tw(d, label, "semi", 9.5) + 36
            if col:
                paste_grad(bx, by, bw, 24, col, VIOLET if col == BLUE else (255, 170, 80), 8)
            else:
                rrect(d, bx, by, bw, 24, 8, fill=CARD2, outline=LINE)
            icon(d, ic, bx + 14, by + 12, 10, ONHERO if col else TEXT)
            txt(d, bx + 24, by + 12, label, "semi", 9.5, ONHERO if col else TEXT, anchor="lm")
            bx += bw + 8
    return y + h + 3


def button_card(d, x, y, w, title, desc, ic, col=None, h=30):
    if col:
        paste_grad(x, y, w, h, col, VIOLET if col in (BLUE, PURPLE) else (255, 170, 80), 11)
    else:
        rrect(d, x, y, w, h, 11, fill=CARD, outline=LINE)
        rect(d, x + 14, y + 1, w - 28, 1, LINE2)
    rrect(d, x + 7, y + (h - 20) // 2, 20, 20, 7, fill=(255, 255, 255) if col else BLUE_DIM)
    icon(d, ic, x + 17, y + h // 2, 11, ONHERO if col else BLUE)
    txt(d, x + 34, y + 3, title, "semi", 11, ONHERO if col else TEXT)
    txt(d, x + 34, y + 15, desc, "body", 8.8, (ONHERO if col else MUTED))
    return y + h + 3


def grid_button(d, x, y, w, label, ic, col=None, h=30):
    if col:
        paste_grad(x, y, w, h, col, (255, 170, 80), 10)
    else:
        rrect(d, x, y, w, h, 10, fill=CARD, outline=LINE)
    rrect(d, x + 8, y + (h - 20) // 2, 20, 20, 7, fill=(255, 255, 255) if col else BLUE_DIM)
    icon(d, ic, x + 18, y + h // 2, 11, ONHERO if col else BLUE)
    txt(d, x + 33, y + h // 2, label, "semi", 10, ONHERO if col else TEXT, anchor="lm")


def progress_card(d, x, y, w, title, desc, frac, pct):
    h = 42
    card(d, x, y, w, h)
    txt(d, x + 12, y + 4, title, "semi", 11.5, TEXT)
    txt(d, x + w - 12, y + 5, pct, "mono", 9.5, BLUE, anchor="ra")
    txt(d, x + 12, y + 17, desc, "body", 8.8, MUTED)
    rrect(d, x + 12, y + 32, w - 24, 4, 2, fill=CARD2)
    fw = max(4, int((w - 24) * frac))
    paste_grad(x + 12, y + 32, fw, 4, BLUE, VIOLET, 2)
    return y + h + 3


def window(img, d, x0, y0, active, h=None):
    global _IMG
    _IMG = img
    hh = h or H
    # shadow + window
    rrect(d, x0 + 4, y0 + 7, W, hh, 18, fill=(4, 6, 12))
    rrect(d, x0, y0, W, hh, 18, fill=BG, outline=LINE)
    # topbar gradient
    paste_grad(x0, y0, W, TOP_H, (21, 30, 58), (14, 20, 40), 18)
    rect(d, x0, y0 + TOP_H - 18, W, 18, (14, 20, 40))
    rect(d, x0, y0 + TOP_H - 1, W, 1, LINE)
    for i, c in enumerate((DOT_R, DOT_Y, DOT_G)):
        cx = x0 + 20 + i * 17
        d.ellipse([(cx - 5) * S, (y0 + 17) * S, (cx + 5) * S, (y0 + 27) * S], fill=c)
    paste_grad(x0 + 66, y0 + 10, 24, 24, BLUE, VIOLET, 8)
    txt(d, x0 + 78, y0 + 22, "W", "bold", 13, (255, 255, 255), anchor="mm")
    tw_title = tw(d, "Sidestrike Wraith", "bold", 14.5)
    txt(d, x0 + 98, y0 + 22, "Sidestrike Wraith", "bold", 14.5, TEXT, anchor="lm")
    sub = "v" + VERSION + "  free  no key"
    txt(d, x0 + 98 + tw_title + 12, y0 + 23, sub, "body", 10, MUTED, anchor="lm")
    tagx = x0 + 98 + tw_title + 12 + tw(d, sub, "body", 10) + 14
    tagw = tw(d, "v" + VERSION, "mono", 8.5) + 38
    rrect(d, tagx, y0 + 12, tagw, 20, 10, fill=(22, 30, 58), outline=LINE2)
    icon(d, "github", tagx + 14, y0 + 22, 9, BLUE)
    txt(d, tagx + 25, y0 + 22, "v" + VERSION, "mono", 8.5, TEXT, anchor="lm")
    # sidebar
    rrect(d, x0, y0 + TOP_H, SIDE_W, hh - TOP_H, 18, fill=SIDE)
    rect(d, x0, y0 + TOP_H, SIDE_W, 18, SIDE)
    rect(d, x0 + SIDE_W - 1, y0 + TOP_H, 1, hh - TOP_H, LINE)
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
            paste_grad(x0 + 10, ty, SIDE_W - 20, 38, (30, 62, 124), (58, 44, 128), 12)
            rrect(d, x0 + 10, ty, SIDE_W - 20, 38, 12, outline=(64, 100, 170))
            paste_grad(x0 + 10, ty + 8, 3, 22, BLUE, VIOLET, 1.5, vertical=True)
        icon(d, ic, x0 + 32, ty + 19, 15, BLUE if on else MUTED)
        txt(d, x0 + 50, ty + 19, name, "semi", 12.5, TEXT if on else MUTED, anchor="lm")
        ty += 44
    txt(d, x0 + 18, y0 + hh - 40, "v" + VERSION, "mono", 9.5, DIM)
    txt(d, x0 + 18, y0 + hh - 24, "RSHIFT HIDE", "mono", 9.5, DIM)


def page_home(d, x, y, w):
    y = section(d, x, y, w, "Live")
    card(d, x, y, w, 44)
    txt(d, x + 12, y + 5, "RANKED  2 - 1  1:12  OT", "bold", 15, TEXT)
    txt(d, x + 12, y + 25, "NET POP  ·  SAFE  ·  BRAIN OFF", "body", 9.5, MUTED)
    rrect(d, x + w - 70, y + 10, 58, 22, 11, fill=BLUE_DIM)
    d.ellipse([(x + w - 61) * S, (y + 17) * S, (x + w - 53) * S, (y + 25) * S], fill=BLUE)
    txt(d, x + w - 48, y + 21, "LIVE", "semi", 9, TEXT, anchor="lm")
    y += 46
    y = section(d, x, y, w, "Game state")
    card(d, x, y, w, 32)
    txt(d, x + 12, y + 3, "Game state  ·  OK", "semi", 11.5, TEXT)
    txt(d, x + 12, y + 16, "session match  ·  state Play  ·  world ok  ·  car ok  ·  ball -0.5 1.5", "body", 8.8, MUTED)
    rrect(d, x + w - 52, y + 6, 40, 18, 9, fill=(24, 62, 40))
    d.ellipse([(x + w - 45) * S, (y + 12) * S, (x + w - 38) * S, (y + 19) * S], fill=DOT_G)
    txt(d, x + w - 33, y + 15, "OK", "semi", 8.5, TEXT, anchor="lm")
    y += 34
    y = section(d, x, y, w, "Session")
    card(d, x, y, w, 44)
    txt(d, x + 12, y + 3, "Session", "semi", 11.5, TEXT)
    txt(d, x + 12, y + 16, "W 2  L 1  ·  goals 3  ·  saves 2  ·  kickoffs 4/6  ·  assists 1  ·  mvps 1", "body", 8.8, MUTED)
    txt(d, x + 12, y + 28, "stalls 4  ·  best chain x2  ·  landings 4/5  ·  tilts 1  ·  12 min", "body", 8.8, MUTED)
    y += 46
    y = section(d, x, y, w, "Agent")
    rrect(d, x, y, w, 46, 12, fill=(23, 21, 48), outline=PURPLE_EDGE)
    rect(d, x + 14, y + 1, w - 28, 1, (56, 42, 104))
    txt(d, x + 12, y + 3, "Agent", "semi", 11.5, PURPLE)
    ptw = tw(d, "AGENT", "bold", 7.5) + 14
    px0 = x + w - 12 - ptw
    rrect(d, px0, y + 5, ptw, 13, 6.5, fill=PURPLE_DIM, outline=PURPLE)
    txt(d, px0 + ptw / 2, y + 11.5, "AGENT", "bold", 7.5, (222, 204, 255), anchor="mm")
    txt(d, x + 12, y + 17, "Agent: ON  ·  last: profile Defense  ·  why: form 1W 3L  ·  W", "body", 8.8, PURPLE)
    txt(d, x + 12, y + 30, "decisions 12  ·  wins 8 (67%)  ·  learns from results", "body", 8.8, PURPLE)
    y += 48
    y = section(d, x, y, w, "Quick Actions")
    bw = (w - 8) // 2
    grid_button(d, x, y, bw, "Copy Loader", "copy")
    grid_button(d, x + bw + 8, y, bw, "GitHub", "github")
    y += 34
    grid_button(d, x, y, bw, "Mini HUD", "minimize")
    grid_button(d, x + bw + 8, y, bw, "Unload", "power", ORANGE)
    y += 36
    y = section(d, x, y, w, "Server")
    card(d, x, y, w, 56)
    txt(d, x + 12, y + 3, "Server", "semi", 11.5, TEXT)
    s1 = "Players 8  ·  Ping 320 ms  ·  "
    s2 = "Too high to play"
    s3 = "  ·  Jitter 18 ms"
    txt(d, x + 12, y + 16, s1, "body", 8.8, MUTED)
    txt(d, x + 12 + tw(d, s1, "body", 8.8), y + 16, s2, "body", 8.8, ORANGE)
    txt(d, x + 12 + tw(d, s1 + s2, "body", 8.8), y + 16, s3, "body", 8.8, MUTED)
    txt(d, x + 12, y + 28, "Interp 85 ms  ·  FPS 60 / 58  ·  Boost used 18", "body", 8.8, MUTED)
    txt(d, x + 12, y + 40, "Running 12m 04s", "body", 8.8, MUTED)
    y += 58
    y = section(d, x, y, w, "You")
    card(d, x, y, w, 44)
    txt(d, x + 12, y + 3, "TESTER", "semi", 11.5, TEXT)
    txt(d, x + 12, y + 16, "Potassium  ·  PC  ·  v" + VERSION + "  ·  Matches 12  ·  Mode VOLLEYBALL  ·  Map STANDARD", "body", 8.8, MUTED)
    txt(d, x + 12, y + 28, "Title Champion  ·  VIP +25% XP  ·  12 owned  ·  3 equipped", "body", 8.8, MUTED)
    y += 46
    y = section(d, x, y, w, "Game Profile")
    card(d, x, y, w, 44)
    txt(d, x + 12, y + 3, "Game profile", "semi", 11.5, TEXT)
    txt(d, x + 12, y + 16, "Win streak 3  ·  48 matches  ·  30 wins (63%)  ·  120 goals  ·  40 assists  ·  25 saves  ·  210 shots", "body", 8.8, MUTED)
    txt(d, x + 12, y + 28, "Season ends in 12d 4h", "body", 8.8, MUTED)
    y += 46
    y = section(d, x, y, w, "Mutators")
    card(d, x, y, w, 32)
    txt(d, x + 12, y + 3, "Mutators", "semi", 11.5, TEXT)
    txt(d, x + 12, y + 16, "Standard rules", "body", 8.8, MUTED)
    y += 34
    y = section(d, x, y, w, "Freeplay")
    card(d, x, y, w, 32)
    txt(d, x + 12, y + 3, "Freeplay", "semi", 11.5, TEXT)
    txt(d, x + 12, y + 16, "Freeplay  ·  Infinite boost  ·  Goals on  ·  No clock  ·  No score", "body", 8.8, MUTED)
    y += 34
    y = section(d, x, y, w, "Mode")
    y = dropdown_card(d, x, y, w, "Game Mode", "Game mode used by Auto Queue. Ranked always uses Soccar.", "soccar")
    y += 1
    y = section(d, x, y, w, "Form")
    card(d, x, y, w, 32)
    txt(d, x + 12, y + 3, "Last 6 matches", "semi", 11.5, TEXT)
    txt(d, x + 12, y + 16, "W 3-1 +18 MVP  ·  L 1-2 -14  ·  W 2-0 +16  ·  W 4-1 +20  ·  D 2-2 0  ·  L 0-1 -12", "body", 8.8, MUTED)
    y += 34
    y = section(d, x, y, w, "Daily")
    y = progress_card(d, x, y, w, "Daily goal 3/5", "W 3  ·  L 1  ·  Goals 5  ·  Tilts 1  ·  Streak 4d", 0.6, "60%")
    y = section(d, x, y, w, "Progress")
    y = progress_card(d, x, y, w, "Level 12  ·  XP 340 / 500  ·  XP Boost 1h 20m", "Bolts 1,250  ·  Pass Tier 8 Premium  ·  Daily 2/3  ·  Weekly 4/7  ·  Session +120 XP  ·  Toolboxes 3", 0.68, "68%")


def page_toggles(d, x, y, w):
    defs = [
        ("Auto Play", "Plays matches by itself. Basic feature.", "play", True),
        ("Auto Keeper", "Moves the keeper to block shots.", "shield", True),
        ("AI Brain", "Full plan search: aerials, stalls, pinches.", "brain", False),
        ("Agent", "Autonomous brain: watches, decides and learns from results.", "bot", False),
        ("Aim At Post", "Aims shots at the open post.", "crosshair", False),
        ("Learning", "Learns online from every match and saves it.", "cap", False),
        ("Humanizer", "Adds human-like delay and mistakes.", "heart", False),
        ("Ground Only", "Never jumps or flies. Stays on the ground.", "foot", False),
        ("Defense Only", "Stays back and defends only.", "shield", False),
        ("Tilt Guard", "Pauses Auto Queue for 10 minutes after 3 losses in a row. Off now.", "alert", False),
        ("Sounds", "Plays a short ping on goals and hits.", "volume", False),
        ("Training", "Repeats the selected drill.", "dumbbell", False),
        ("Shot Auto Next", "Moves to the next shot after 3 hits in a row.", "skip", False),
    ]
    for title, desc, ic, on in defs:
        if title == "Agent":
            y = toggle_card(d, x, y, w, title, desc, ic, on, accent=PURPLE, tag="AGENT")
        else:
            y = toggle_card(d, x, y, w, title, desc, ic, on)
    y += 2
    y = paragraph_card(d, x, y, w, "Safe defaults", ["Only Auto Play and Auto Keeper are on. Turn on what you want; your choices are saved to disk.", "Shot Auto Next moves to the next shot after 3 hits in a row."], 2)
    y = section(d, x, y, w, "Current Setup")
    card(d, x, y, w, 56)
    txt(d, x + 12, y + 3, "Setup", "semi", 11.5, TEXT)
    txt(d, x + 12, y + 16, "Profile SAFE  ·  Rank preset SAFE  ·  AI Brain OFF  ·  Humanizer OFF", "body", 8.8, MUTED)
    txt(d, x + 12, y + 28, "Kickoff AUTO  ·  Tilt Guard OFF  ·  Auto Queue OFF", "body", 8.8, MUTED)
    txt(d, x + 12, y + 40, "Ground Only OFF  ·  Defense Only OFF", "body", 8.8, MUTED)
    y += 59
    y = button_card(d, x, y, w, "Copy Setup", "Copy the current setup to the clipboard.", "copy")


def page_queue(d, x, y, w):
    y = section(d, x, y, w, "Queue")
    y = toggle_card(d, x, y, w, "Auto Queue", "Joins the queue again after every match.", "repeat", False)
    y = slider_card(d, x, y, w, "Auto Queue Limit", "Stop Auto Queue after this many matches. 0 = no limit.", 0.0, "0")
    y = toggle_card(d, x, y, w, "Rotate Modes", "Changes the game mode after every match.", "shuffle", False)
    y = dropdown_card(d, x, y, w, "Mode", "Game mode used by Auto Queue. Ranked always uses Soccar.", "soccar")
    y = dropdown_card(d, x, y, w, "Team Size", "Players per team. Soccar 1v1, 2v2 or 3v3; other modes 1v1 or 2v2.", "2")
    y = dropdown_card(d, x, y, w, "Type", "Casual or ranked queue. Ranked always uses Soccar. Leaving ranked counts as a loss.", "casual")
    y = dropdown_card(d, x, y, w, "Legit Level", "How human the Humanizer looks.", "normal")
    y = dropdown_card(d, x, y, w, "Rank Preset", "Sets reaction, precision, aggro and stick in one click.", "Safe")
    y = dropdown_card(d, x, y, w, "Profile", "One click play style.", "Safe")
    y = dropdown_card(d, x, y, w, "Rank Goal", "Tracks your climb from the rank you have now.", "None")
    rrect(d, x, y, w, 44, 12, fill=(23, 21, 48), outline=PURPLE_EDGE)
    rect(d, x + 14, y + 1, w - 28, 1, (56, 42, 104))
    txt(d, x + 12, y + 5, "Queue status", "semi", 11.5, PURPLE)
    txt(d, x + 12, y + 18, "SOCCAR 2V2  ·  0:12  ·  3 waiting on this server  ·  starts in 8s  ·  Avg wait 0:45 (3)", "body", 9, MUTED)
    q1 = "12 playing  ·  AUTO QUEUE 3/5  ·  "
    txt(d, x + 12, y + 30, q1, "body", 9, MUTED)
    txt(d, x + 12 + tw(d, q1, "body", 9), y + 30, "AGENT HOLD 1:30", "semi", 9, PURPLE)
    y += 46
    y = slider_card(d, x, y, w, "Daily Goal", "Wins per day goal. 0 = off.", 0.0, "0")
    y = section(d, x, y, w, "Ladder")
    card(d, x, y, w, 34)
    txt(d, x + 12, y + 3, "Ladder  ·  APEX I", "semi", 11.5, TEXT)
    txt(d, x + 12, y + 16, "UNR  ·  HD II  ·  HD III  ·  [APEX I]  ·  APEX II  ·  APEX III  ·  LEGEND", "body", 8.8, MUTED)
    y += 37
    card(d, x, y, w, 34)
    txt(d, x + 12, y + 3, "Ranked ranks", "semi", 11.5, TEXT)
    txt(d, x + 12, y + 16, "1V1 APEX I  ·  2V2 HYPERDRIVE III  ·  3V3 -  ·  MUTATORS -", "body", 8.8, MUTED)


def page_tune(d, x, y, w):
    y = section(d, x, y, w, "Stick")
    y = slider_card(d, x, y, w, "Stick Power", "How far the stick goes. 100% is full power.", 0.85, "0.85")
    y = slider_card(d, x, y, w, "Stick Speed", "How fast the bot moves the stick.", 0.50, "0.50")
    y = section(d, x, y, w, "Kickoff")
    y = dropdown_card(d, x, y, w, "Kickoff", "Auto uses the Kickoff Lab best rate. Or force one kickoff.", "Auto")
    y = section(d, x, y, w, "Audio")
    y = slider_card(d, x, y, w, "Sound Volume", "Volume of the panel sounds. 0 = silent.", 0.60, "0.60")
    y = section(d, x, y, w, "Window")
    y = slider_card(d, x, y, w, "UI Scale", "Size of the panel.", 0.50, "1.00")
    y = section(d, x, y, w, "Theme")
    y = dropdown_card(d, x, y, w, "Accent", "Color of the panel and the mini HUD.", "Blue")
    y = section(d, x, y, w, "Game Settings")
    y = paragraph_card(d, x, y, w, "Game settings", ["Camera auto  ·  Zoom 1.0  ·  Smooth normal  ·  Side left", "Aim stick  ·  Roll hold  ·  Stick roll on  ·  Jump boost off", "Effects high  ·  Low fx off  ·  Shake on  ·  Goal fx all  ·  Music on", "Quick chat on  ·  Popups on  ·  Trades on  ·  Help on", "Audio 100%  ·  Music 100%  ·  Goal 100%  ·  Pin 100%  ·  Match music on", "Goal flashes on  ·  Freeplay music off  ·  Lock stick off  ·  Air roll off  ·  Touch off"], 6, h=98)
    y = section(d, x, y, w, "Keys")
    y = keybind_card(d, x, y, w, "Auto Play", "Turns Auto Play on or off.", "LSHIFT")
    y = keybind_card(d, x, y, w, "Hide Panel", "Cycles panel, mini HUD and hidden.", "RSHIFT")
    y = keybind_card(d, x, y, w, "Mini HUD", "Shows or hides the mini HUD.", "F2")
    y = keybind_card(d, x, y, w, "Warmup", "Starts or stops the warmup.", "F3")
    y = section(d, x, y, w, "Model")
    y = button_card(d, x, y, w, "Export Model", "Copy the learned brain to the clipboard.", "copy")
    y = button_card(d, x, y, w, "Import Model", "Load the learned brain from the clipboard.", "download")


def page_train(d, x, y, w):
    y = section(d, x, y, w, "Warmup")
    y = paragraph_card(d, x, y, w, "Warmup", ["WARMUP DONE  2m30s  shots 8/14  goals 2  stalls 5 (best chain x2)"], 1, [("Start / Stop Warmup", "flame", BLUE)])
    y = section(d, x, y, w, "Shot Trainer")
    y = toggle_card(d, x, y, w, "Shot Trainer", "Repeats the selected shot and gives live feedback.", "target", False)
    y = dropdown_card(d, x, y, w, "Shot", "Shot used by the Shot Trainer.", "FLIP SHOT")
    card(d, x, y, w, 76)
    txt(d, x + 12, y + 6, "FLIP SHOT", "bold", 14, TEXT)
    txt(d, x + 12, y + 25, "TIMING  jump + flip at 2.8 m", "mono", 8.8, MUTED)
    txt(d, x + 12, y + 38, "KEYS  A + direction", "mono", 8.8, MUTED)
    txt(d, x + 12, y + 51, "jump, then flip into the ball", "body", 9, DIM)
    txt(d, x + 12, y + 63, "HIT!  FLIP SHOT  STREAK x2", "semi", 10.5, TEXT)
    y += 79
    y = progress_card(d, x, y, w, "Hit rate", "HITS 3 / 5  ·  BEST x2  ·  STREAK x2", 0.6, "60%")
    card(d, x, y, w, 34)
    txt(d, x + 12, y + 3, "Shot list", "semi", 11.5, TEXT)
    txt(d, x + 12, y + 16, "FLIP SHOT 3/5  ·  PURPLE SHOT 1/4  ·  GOLD SHOT 0/2  ·  AERIAL 2/6  ·  DASH 0/1", "body", 8.8, MUTED)
    y += 36
    y = button_card(d, x, y, w, "Reset Shot Stats", "Clear the hit and attempt counts of every shot.", "trash")
    y = dropdown_card(d, x, y, w, "Drill", "Drill used by Training.", "free")


def page_stats(d, x, y, w):
    y = section(d, x, y, w, "This Game")
    y = progress_card(d, x, y, w, "Win rate", "W 32  ·  L 16  ·  Streak 3  ·  Best 7  ·  Goals 48  ·  Saves 61  ·  Avg 1.0", 0.5, "50%")
    card(d, x, y, w, 32)
    txt(d, x + 12, y + 3, "Rank  APEX I  (was HYPERDRIVE III)", "semi", 11.5, TEXT)
    txt(d, x + 12, y + 16, "ALL 48 games  32W 16L  48 goals  |  S 5W 2L  |  LEARNED 41/192", "body", 8.8, MUTED)
    y += 34
    card(d, x, y, w, 60)
    txt(d, x + 12, y + 3, "Match history", "semi", 11.5, TEXT)
    rows = [
        ("W", "3-2", "G2 S1 ST3 A1", "OT 4:32", "+18", BLUE),
        ("L", "1-2", "G0 S2 ST1", "", "-14", ORANGE),
        ("W", "2-0", "G1 S1 ST2", "", "+16", BLUE),
    ]
    for i, (tag, sc, meta, tm, dlt, col) in enumerate(rows):
        ry = y + 19 + i * 13
        txt(d, x + 12, ry, tag, "bold", 9.5, col)
        txt(d, x + 28, ry, sc, "mono", 9, TEXT)
        txt(d, x + 68, ry, meta, "mono", 8.5, MUTED)
        if tm:
            txt(d, x + 124, ry, tm, "mono", 8.5, BLUE)
        if i == 0:
            txt(d, x + 172, ry, "MVP", "mono", 8.5, BLUE)
        txt(d, x + w - 12, ry, dlt, "mono", 9, col, anchor="ra")
    y += 62
    card(d, x, y, w, 32)
    txt(d, x + 12, y + 3, "Mode records", "semi", 11.5, TEXT)
    txt(d, x + 12, y + 16, "SOCCAR 5W 3L  ·  HOOPS 1W 0L", "body", 8.8, MUTED)
    y += 34
    card(d, x, y, w, 32)
    txt(d, x + 12, y + 3, "Action stats", "semi", 11.5, TEXT)
    txt(d, x + 12, y + 16, "Shots 12  ·  Power shots 2  ·  Flip hits 5  ·  Aerials 3  ·  Assists 1", "body", 8.8, MUTED)
    y += 34
    y = section(d, x, y, w, "Rank Goal")
    y = progress_card(d, x, y, w, "Rank goal APEX II", "NOW APEX I 1320  |  1 of 2 tiers", 0.5, "50%")
    y = section(d, x, y, w, "Coach")
    card(d, x, y, w, 54)
    txt(d, x + 12, y + 3, "Coach", "semi", 11.5, TEXT)
    txt(d, x + 12, y + 17, "WIN 3-1  ·  goals 2  ·  saves 1  assists 1  ·  hits 5  top 38 m/s", "mono", 8.5, TEXT)
    txt(d, x + 12, y + 29, "event pts 190  ·  dodges 4  ·  power 2  flip 5  ·  bumps 2", "mono", 8.5, MUTED)
    txt(d, x + 12, y + 41, "TIP  chain the stall with jump ~0.2 s + LT", "mono", 8.5, BLUE)
    y += 56
    card(d, x, y, w, 28)
    txt(d, x + 12, y + 3, "Rival", "semi", 11, TEXT)
    txt(d, x + 12, y + 15, "RIVAL  shadow  ·  Rookie  ·  streak 3  ·  3 goals (1 high)  ·  2W 1L", "mono", 8.5, MUTED)
    y += 30
    card(d, x, y, w, 28)
    txt(d, x + 12, y + 3, "Reaction time", "semi", 11, TEXT)
    txt(d, x + 12, y + 15, "avg 118 ms  ·  last 104 ms  ·  log 104 118 96 121", "mono", 8.5, MUTED)
    y += 30
    y = section(d, x, y, w, "Aerial Lab")
    card(d, x, y, w, 56)
    txt(d, x + 12, y + 3, "Aerial Lab", "semi", 11.5, TEXT)
    txt(d, x + 12, y + 17, "hits 5/9 (56%)  ·  low 2/4  mid 3/4  high 0/1", "mono", 8.5, TEXT)
    txt(d, x + 12, y + 29, "lead low 0 s  ·  mid +0.08 s  ·  high 0 s  ·  games 3  ·  landings 2/5 wheels down", "mono", 8.5, MUTED)
    txt(d, x + 12, y + 41, "you land upside down a lot, flip back after the hit", "mono", 8.5, BLUE)
    y += 58
    y = section(d, x, y, w, "Kickoff Lab")
    card(d, x, y, w, 56)
    txt(d, x + 12, y + 3, "Kickoff Lab", "semi", 11.5, TEXT)
    txt(d, x + 12, y + 17, "goals 3/10 (30%)  ·  fake 1/5  gold 1/3  simple 1/2", "mono", 8.5, TEXT)
    txt(d, x + 12, y + 29, "best fake  ·  the bot picks it 2 of 3 kickoffs", "mono", 8.5, MUTED)
    txt(d, x + 12, y + 41, "you lose the kickoff a lot, try another kickoff", "mono", 8.5, BLUE)
    y += 58
    y = section(d, x, y, w, "Boost Lab")
    card(d, x, y, w, 44)
    txt(d, x + 12, y + 3, "Boost Lab", "semi", 11.5, TEXT)
    txt(d, x + 12, y + 17, "touches 12  ·  kept 30% 10 (83%)  ·  empty 2", "mono", 8.5, TEXT)
    txt(d, x + 12, y + 29, "good reserve, keep it", "mono", 8.5, MUTED)
    y += 46
    y = section(d, x, y, w, "Learning")
    card(d, x, y, w, 32)
    txt(d, x + 12, y + 3, "Learning", "semi", 11.5, TEXT)
    txt(d, x + 12, y + 16, "LEARNED 41 of 192 cells  ·  ground 58%  aerial 51%", "mono", 8.5, MUTED)
    y += 34
    y = section(d, x, y, w, "Stall Chain Trainer")
    card(d, x, y, w, 44)
    txt(d, x + 12, y + 3, "Chain 2  ·  Best 3  ·  Last 210 ms", "semi", 11.5, TEXT)
    txt(d, x + 12, y + 17, "TIMING  A ~0.2 s + LT", "mono", 8.5, MUTED)
    txt(d, x + 12, y + 29, "PERFECT  ·  TOTAL 12  ·  PERFECT 7  ·  OFF 2", "mono", 8.5, BLUE)
    y += 46
    y = section(d, x, y, w, "Milestones")
    y = paragraph_card(d, x, y, w, "Milestones", ["10 Wins 32/100  ·  100 Wins 32/100  ·  Regular 48/100  ·  Veteran 48/100", "100 Goals 48/100  ·  Goal Machine 48/250  ·  Playmaker 12/50  ·  The Wall 50/50 done", "Win Streak 7/10  ·  Hoops Win done  ·  Heatseeker Win 0/1  ·  Volleyball Win 0/1  ·  Hat Trick done", "Level 10 done  ·  Level 25 12/25  ·  Level 50 12/50  ·  Pass Tier 20 8/20  ·  Pass Tier 40 8/40"], 4, h=73)
    y += 4
    y = section(d, x, y, w, "Actions")
    y = button_card(d, x, y, w, "Reset Stats", "Clear this player's stats. Click twice.", "trash", ORANGE)
    y = button_card(d, x, y, w, "Reset Agent", "Clear the agent memory and decisions.", "trash", PURPLE)


def page_about(d, x, y, w):
    y = section(d, x, y, w, "Sidestrike Wraith")
    card(d, x, y, w, 38)
    txt(d, x + 12, y + 4, "Sidestrike Wraith  v" + VERSION, "bold", 14, TEXT)
    txt(d, x + 12, y + 22, "Free  ·  no key  ·  Update check: up to date", "body", 9, MUTED)
    y += 40
    card(d, x, y, w, 44)
    txt(d, x + 12, y + 3, "Loader", "semi", 11.5, TEXT)
    txt(d, x + 12, y + 17, 'loadstring(game:HttpGet(".../main/loader.luau"))()', "mono", 8.5, MUTED)
    txt(d, x + 12, y + 30, "Repo: github.com/ezurinho/sidestrike-wraith", "mono", 8.5, MUTED)
    y += 46
    card(d, x, y, w, 70)
    txt(d, x + 12, y + 3, "Last session", "semi", 11.5, TEXT)
    txt(d, x + 12, y + 17, "W 3  L 1  ·  stalls 5  goals 2  saves 3  shots 8  ·  kickoffs 3/4", "mono", 8.5, MUTED)
    txt(d, x + 12, y + 30, "assists 1  ·  landings 4/5  ·  tilts 1  |  14 min", "mono", 8.5, MUTED)
    txt(d, x + 12, y + 43, "XP +240  Bolts +90  Pass XP +120  MVP x2", "mono", 8.5, MUTED)
    txt(d, x + 12, y + 56, "Sessions saved: 4", "mono", 8.5, MUTED)
    y += 72
    card(d, x, y, w, 57)
    txt(d, x + 12, y + 3, "Recent sessions", "semi", 11.5, TEXT)
    txt(d, x + 12, y + 17, "12-27 21:04  W 3  L 1  ·  14 min  ·  XP +240  ·  kickoffs 3/4", "mono", 8.5, MUTED)
    txt(d, x + 12, y + 30, "assists 1  ·  landings 4/5  ·  tilts 1", "mono", 8.5, MUTED)
    txt(d, x + 12, y + 43, "12-27 19:30  W 1  L 2  ·  9 min  ·  XP +90", "mono", 8.5, MUTED)
    y += 59
    y = section(d, x, y, w, "Earnings")
    y = paragraph_card(d, x, y, w, "Earnings", ["Total: 1240 XP  ·  380 Bolts  ·  620 Pass XP  ·  12 matches", "Last: XP +120  ·  BONUS +20  ·  BOLTS +45  ·  BOOST +12  ·  PASS +60  ·  TOOLBOX +1", "Drops: Toolboxes 2  ·  Blueprints 1  ·  Challenges 4"], 3, h=62)
    y = section(d, x, y, w, "Actions")
    y = button_card(d, x, y, w, "Copy Loader", "Copy the loader line to the clipboard.", "copy")
    y = button_card(d, x, y, w, "Copy Repo Link", "Copy the GitHub link.", "github")
    y = button_card(d, x, y, w, "Copy Session", "Copy the last session summary.", "clipboard")
    y = button_card(d, x, y, w, "New Session", "Save this session to the list and start a new one.", "repeat")
    y = button_card(d, x, y, w, "Unload", "Stop the bot and remove the panel.", "power", ORANGE)
    y = section(d, x, y, w, "Backup")
    y = button_card(d, x, y, w, "Export All", "Copy settings and stats as text.", "download")
    y = button_card(d, x, y, w, "Import All", "Load settings and stats from the clipboard.", "upload")
    y = button_card(d, x, y, w, "Reset Player", "Clear this player's file. Asks first.", "trash", ORANGE)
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
    # mirrors the live mini HUD: 236 x 28 glass strip, r9, #0A0E1A fill
    rrect(d, x0 + 2, y0 + 3, 236, 28, 9, fill=(4, 6, 12))
    rrect(d, x0, y0, 236, 28, 9, fill=BG, outline=LINE)
    paste_grad(x0 + 2, y0 + 2, 3, 24, BLUE, VIOLET, 1.5, vertical=True)
    paste_grad(x0 + 8, y0 + 4, 20, 20, BLUE, VIOLET, 6)
    txt(d, x0 + 18, y0 + 14, "W", "bold", 11, TEXT, anchor="mm")
    rect(d, x0 + 79, y0 + 8, 1, 12, LINE)
    rect(d, x0 + 125, y0 + 8, 1, 12, LINE)
    txt(d, x0 + 32, y0 + 14, "60 FPS", "mono", 9.5, TEXT, anchor="lm")
    txt(d, x0 + 82, y0 + 14, "320 MS", "mono", 9.5, ORANGE, anchor="lm")
    txt(d, x0 + 128, y0 + 14, "9:30", "mono", 9.5, BLUE, anchor="lm")
    txt(d, x0 + 212, y0 + 14, "TILT", "bold", 10, BLUE, anchor="rm")
    txt(d, x0 + 226, y0 + 14, "x", "semi", 11, DIM, anchor="mm")


def fallback_card(d, x0, y0):
    # mirrors the live fallback notice: 336 x 100 glass card, r12, #0A0E1A fill
    rrect(d, x0 + 2, y0 + 3, 336, 100, 12, fill=(4, 6, 12))
    rrect(d, x0, y0, 336, 100, 12, fill=BG, outline=LINE)
    paste_grad(x0 + 2, y0 + 2, 3, 96, BLUE, VIOLET, 1.5, vertical=True)
    paste_grad(x0 + 12, y0 + 11, 20, 20, BLUE, VIOLET, 6)
    txt(d, x0 + 22, y0 + 21, "W", "bold", 11, TEXT, anchor="mm")
    txt(d, x0 + 38, y0 + 21, "SIDESTRIKE WRAITH  v" + VERSION, "bold", 12, TEXT, anchor="lm")
    rrect(d, x0 + 264, y0 + 10, 62, 22, 7, fill=ORANGE)
    txt(d, x0 + 295, y0 + 21, "UNLOAD", "bold", 10, BG, anchor="mm")
    wrap(d, x0 + 12, y0 + 36, "UI library failed to load. The bot is still running. Press End to unload.", "body", 11, MUTED, 312, 15)
    txt(d, x0 + 12, y0 + 86, "ACCENT  BLUE", "semi", 10, GREEN, anchor="lm")


PAGE_H = { "home": 924, "toggles": 742, "queue": 620, "tune": 778, "train": 593, "stats": 1010, "about": 736 }


def main():
    global _IMG
    out = sys.argv[1] if len(sys.argv) > 1 else "docs/renders"
    os.makedirs(out, exist_ok=True)
    for page, (title, fn) in PAGES.items():
        hh = PAGE_H.get(page, H)
        img = make_bg((W + 24) * S, (hh + 24) * S)
        d = ImageDraw.Draw(img)
        x0, y0 = 12, 12
        window(img, d, x0, y0, title, hh)
        fn(d, x0 + SIDE_W + 16, y0 + TOP_H + 14, W - SIDE_W - 32)
        path = os.path.join(out, "ui-v4-%s.png" % page)
        img.convert("RGB").save(path)
        print("wrote", path)
    img = make_bg(276 * S, 68 * S)
    _IMG = img
    d = ImageDraw.Draw(img)
    mini_hud(d, 20, 20)
    path = os.path.join(out, "ui-v4-mini.png")
    img.convert("RGB").save(path)
    print("wrote", path)
    img = make_bg(376 * S, 140 * S)
    _IMG = img
    d = ImageDraw.Draw(img)
    fallback_card(d, 20, 20)
    path = os.path.join(out, "ui-v4-fallback.png")
    img.convert("RGB").save(path)
    print("wrote", path)
    print("fonts:", _used)


if __name__ == "__main__":
    main()
