"""Render the current Sidestrike Wraith panel (dark glass, v4.6) to PNG.

Draws the four tabs: AUTO, QUEUE, TUNE, STATS.
Run: python tools/render_ui4.py <out_dir>
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFont

S = 2
W, H = 300, 480

INK = (237, 239, 244)
CREAM = (7, 7, 11)
PAPER = (23, 24, 32)
RED = (255, 46, 69)
CYAN = (76, 201, 255)
VIOLET = (122, 91, 255)
DIM = (42, 44, 56)
MINT = (59, 229, 138)


def F(name, size):
    paths = {
        "title": "C:/Windows/Fonts/impact.ttf",
        "ui": "C:/Windows/Fonts/segoeuib.ttf",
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


def toggle(d, x, y, on):
    rr(d, x, y, 46, 24, 12, fill=(RED if on else DIM), outline=INK, width=2.2)
    kx = x + 24 if on else x + 2
    rr(d, kx, y + 3, 18, 18, 9, fill=CREAM, outline=INK, width=2)


def selector(d, x, y, w, label, value):
    txt(d, x + 6, y + 8, label, "ui", 12, INK)
    txt(d, x + w - 34 - 50, y + 8, value, "title", 14, INK, anchor="ma")
    rr(d, x + w - 34, y + 3, 24, 24, 8, fill=CYAN, outline=INK, width=2)
    txt(d, x + w - 22, y + 5, "<", "title", 14, INK, anchor="ma")
    rr(d, x + w - 6 - 24, y + 3, 24, 24, 8, fill=CYAN, outline=INK, width=2)
    txt(d, x + w - 6 - 12, y + 5, ">", "title", 14, INK, anchor="ma")


def slider(d, x, y, w, label, frac, val):
    txt(d, x + 6, y + 8, label, "ui", 12, INK)
    tx = x + 118
    tw = w - 190
    rr(d, tx, y + 11, tw, 8, 4, fill=DIM, outline=INK, width=2)
    rr(d, tx, y + 11, max(4, tw * frac), 8, 4, fill=RED)
    kx = tx + tw * frac
    d.regular_polygon((kx * S, (y + 15) * S, 8 * S), 4, rotation=45, fill=CREAM, outline=INK)
    txt(d, x + w - 6, y + 9, val, "mono", 10, INK, anchor="ra")


def button(d, x, y, w, h, label, color, size=14):
    rr(d, x, y, w, h, 9, fill=color, outline=INK, width=2.2)
    txt(d, x + w / 2, y + h / 2 - 1, label, "title", size, INK, anchor="mm")


def panel(img, d, x0, y0, tab):
    # shadow + body
    rr(d, x0 + 8, y0 + 8, W - 8, H - 8, 16, fill=INK)
    rr(d, x0, y0, W - 8, H - 8, 16, fill=CREAM, outline=INK, width=3)
    w = W - 8
    # header with clipped stripes
    hdr = Image.new("RGBA", (int(w * S), int(58 * S)), (0, 0, 0, 0))
    hd = ImageDraw.Draw(hdr)
    hd.rounded_rectangle([0, 0, w * S, 58 * S], radius=14 * S, fill=PAPER + (255,))
    for k in range(8):
        sx = -20 + k * 42
        hd.polygon([(sx * S, -14 * S), ((sx + 12) * S, -14 * S), ((sx + 12 + 38) * S, 72 * S), ((sx + 38) * S, 72 * S)], fill=(70, 20, 28, 255))
    mask = Image.new("L", hdr.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, w * S, 58 * S], radius=14 * S, fill=255)
    img.paste(hdr, (int(x0 * S), int(y0 * S)), mask)
    txt(d, x0 + 14, y0 + 7, "SIDESTRIKE WRAITH", "title", 19, INK)
    txt(d, x0 + 16, y0 + 35, "v4.6.0  ·  RSHIFT HIDE", "mono", 9, INK)
    button(d, x0 + w - 46 - 64, y0 + 14, 64, 30, "UNLOAD", RED, 13)
    button(d, x0 + w - 10 - 30, y0 + 14, 30, 30, "-", RED, 18)
    # status card
    sy = y0 + 66
    rr(d, x0 + 14, sy, w - 28, 40, 10, fill=(120, 22, 38), outline=INK, width=2.5)
    rr(d, x0 + 24, sy + 9, 74, 22, 8, fill=CYAN, outline=INK, width=2)
    txt(d, x0 + 61, sy + 12, "MATCH", "title", 13, INK, anchor="ma")
    txt(d, x0 + 106, sy + 4, "ATTACK", "title", 14, INK)
    txt(d, x0 + w - 24, sy + 5, "60FPS 42ms", "mono", 9, INK, anchor="ra")
    txt(d, x0 + 106, sy + 22, "BOOST USED 18", "mono", 9, INK)
    txt(d, x0 + w - 24, sy + 22, "2 - 1  1:12", "mono", 9, INK, anchor="ra")
    # tabs
    tabs = ["AUTO", "QUEUE", "TUNE", "STATS"]
    for i, name in enumerate(tabs):
        bx = x0 + 14 + i * 69
        rr(d, bx, y0 + 112, 63, 26, 10, fill=(RED if name == tab else PAPER), outline=INK, width=2.2)
        txt(d, bx + 31, y0 + 116, name, "title", 13, INK, anchor="ma")
    py = y0 + 146
    px = x0 + 14
    pw = w - 28
    if tab == "AUTO":
        rows = [("Auto Play", 1), ("Auto Keeper", 1), ("AI Brain", 0), ("Aim At Post", 0), ("Learning", 0),
                ("Humanizer", 0), ("Ground Only", 0), ("Defense Only", 0), ("Sounds", 0), ("Training", 0)]
        for i, (label, on) in enumerate(rows):
            ry = py + i * 32
            txt(d, px + 6, ry + 7, label, "ui", 12, INK)
            toggle(d, px + pw - 6 - 46, ry + 3, on)
    elif tab == "QUEUE":
        txt(d, px + 6, py + 7, "Auto Queue", "ui", 12, INK)
        toggle(d, px + pw - 6 - 46, py + 3, 0)
        rows = [("Mode", "SOCCAR"), ("Team Size", "2"), ("Type", "CASUAL"), ("Legit Level", "NORMAL"), ("Rank Preset", "SAFE"), ("Profile", "SAFE")]
        for i, (label, val) in enumerate(rows):
            selector(d, px, py + (i + 1) * 32, pw, label, val)
    elif tab == "TUNE":
        slider(d, px, py, pw, "Stick Power", 0.75, "85%")
        slider(d, px, py + 32, pw, "Stick Speed", 0.375, "50%")
        selector(d, px, py + 64, pw, "Key Auto Play", "LEFTSHIFT")
        selector(d, px, py + 96, pw, "Key Hide", "RIGHTSHIFT")
        selector(d, px, py + 128, pw, "Drill", "FREE")
        button(d, px + 2, py + 166, 120, 28, "EXPORT MODEL", CYAN, 13)
        button(d, px + 132, py + 166, 120, 28, "IMPORT MODEL", CYAN, 13)
        txt(d, px + 6, py + 204, "End unloads the script.", "mono", 9, INK)
        txt(d, px + 6, py + 218, "Keys and drill are saved to disk.", "mono", 9, INK)
        txt(d, px + 6, py + 232, "Training + Drill shows a score in STATS.", "mono", 9, INK)
    else:
        # win bar
        rr(d, px + 2, py + 6, pw - 4, 22, 11, fill=DIM, outline=INK, width=2)
        rr(d, px + 2, py + 6, (pw - 4) * 0.68, 22, 11, fill=RED)
        txt(d, px + pw / 2, py + 9, "WIN 68%", "title", 14, INK, anchor="ma")
        cells = [("37", "WINS"), ("17", "LOSSES"), ("4", "STREAK"), ("9", "BEST"), ("96", "GOALS"), ("44", "SAVES"), ("2.6", "AVG"), ("54", "GAMES")]
        for i, (v, l) in enumerate(cells):
            cx = px - 2 + (i % 4) * 69
            cy = py + 34 + (i // 4) * 46
            rr(d, cx, cy, 64, 40, 9, fill=PAPER, outline=INK, width=2)
            txt(d, cx + 32, cy + 2, v, "title", 19, INK, anchor="ma")
            txt(d, cx + 32, cy + 25, l, "ui", 7, INK, anchor="ma")
        txt(d, px + 2, py + 126, "RANK  APEX II  (was APEX III)", "title", 14, INK)
        txt(d, px + 2, py + 146, "ALL 54 games  37W 17L  96 goals  |  S 3W 1L", "mono", 8, INK)
        txt(d, px + 2, py + 160, "LEARNED 18/48  |  TODAY 3W 1L", "mono", 8, INK)
        txt(d, px + 2, py + 174, "RIVAL  kai 3 goals (2 high)", "mono", 8, CYAN)
        txt(d, px + 2, py + 190, "COACH  boost 22  |  aerials 1/2  |  touches 9", "mono", 8, MINT)
        txt(d, px + 2, py + 204, "out of pos 2s", "mono", 8, MINT)
        for i in range(8):
            col = [RED, MINT, RED, CYAN, RED, RED, MINT, RED][i]
            rr(d, px + 2 + i * 33, py + 220, 27, 14, 5, fill=col, outline=INK, width=1.8)
        button(d, px + 2, py + 242, 96, 28, "RESET", RED, 15)
        button(d, px + 106, py + 242, 150, 28, "COPY LAST CLIP", CYAN, 14)
        txt(d, px + 2, py + 276, "LAST  Sidestrike Wraith clip: GOAL 2-1", "mono", 8, INK)
        txt(d, px + 2, py + 290, "(soccar) at 21:34:05", "mono", 8, INK)
        for i, col in enumerate([DIM, CYAN, MINT, MINT, RED, DIM]):
            rr(d, px + 2 + i * 44, py + 308, 40, 14, 5, fill=col, outline=INK, width=1.6)
    return w, H - 8


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(out, exist_ok=True)
    for tab in ("AUTO", "QUEUE", "TUNE", "STATS"):
        img = Image.new("RGB", ((W + 48) * S, (H + 48) * S), (4, 4, 8))
        d = ImageDraw.Draw(img)
        panel(img, d, 24, 24, tab)
        img.save(os.path.join(out, "ui-v4-%s.png" % tab.lower()))
    print("rendered 4 tabs to", out)


if __name__ == "__main__":
    main()
