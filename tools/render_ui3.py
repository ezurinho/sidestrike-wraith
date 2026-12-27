"""Render 3 style proposals for the Sidestrike Wraith panel (PNG).

A) ARCADE  - game-like: thick type, black outlines, hard shadows, cyan/orange/yellow.
B) SCOREBOARD - black LED board, monospaced numbers, very compact.
C) MINIMAL SPORT - off-white, thin lines, condensed type, no shadows.
Each PNG has two panels: AUTO tab and STATS tab.
Run: python tools/render_ui3.py <out_dir>
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFont

S = 2


def F(name, size):
    paths = {
        "impact": "C:/Windows/Fonts/impact.ttf",
        "bahn": "C:/Windows/Fonts/bahnschrift.ttf",
        "mono": "C:/Windows/Fonts/consolab.ttf",
        "seg": "C:/Windows/Fonts/segoeuib.ttf",
        "segr": "C:/Windows/Fonts/segoeui.ttf",
    }
    try:
        return ImageFont.truetype(paths[name], int(size * S))
    except Exception:
        return ImageFont.load_default()


def rr(d, x, y, w, h, r, fill=None, outline=None, width=1):
    d.rounded_rectangle([x * S, y * S, (x + w) * S, (y + h) * S], radius=r * S, fill=fill, outline=outline, width=int(width * S))


def txt(d, x, y, t, font, size, fill, anchor="la", stroke=0, sfill=None):
    if stroke:
        d.text((x * S, y * S), t, font=F(font, size), fill=fill, anchor=anchor,
               stroke_width=int(stroke * S), stroke_fill=sfill or fill)
    else:
        d.text((x * S, y * S), t, font=F(font, size), fill=fill, anchor=anchor)


# ---------------- A) ARCADE ----------------
A_BG = (18, 30, 74)
A_PANEL = (27, 42, 94)
A_LINE = (6, 10, 26)
A_CYAN = (53, 217, 255)
A_OR = (255, 138, 61)
A_YEL = (255, 226, 74)
A_TX = (255, 255, 255)


def arcade_panel(d, x0, y0, tab):
    w = 300
    h = 330
    # hard shadow
    rr(d, x0 + 6, y0 + 7, w, h, 14, fill=A_LINE)
    rr(d, x0, y0, w, h, 14, fill=A_PANEL, outline=A_LINE, width=3)
    # header band
    rr(d, x0 + 2, y0 + 2, w - 4, 44, 12, fill=A_CYAN, outline=A_LINE, width=3)
    txt(d, x0 + 14, y0 + 8, "SIDESTRIKE", "impact", 20, A_TX, stroke=2, sfill=A_LINE)
    txt(d, x0 + 128, y0 + 14, "WRAITH", "impact", 14, A_YEL, stroke=1.5, sfill=A_LINE)
    rr(d, x0 + w - 34, y0 + 11, 24, 24, 9, fill=A_OR, outline=A_LINE, width=2)
    txt(d, x0 + w - 22, y0 + 13, "-", "impact", 16, A_LINE, anchor="ma")
    # tabs
    tabs = ["AUTO", "QUEUE", "TUNING", "STATS"]
    tx = x0 + 10
    for t in tabs:
        tw = 58
        act = t == tab
        rr(d, tx, y0 + 54, tw, 24, 12, fill=(A_OR if act else (12, 22, 56)), outline=A_LINE, width=2)
        txt(d, tx + tw / 2, y0 + 59, t, "impact", 10, (A_LINE if act else A_CYAN), anchor="ma")
        tx += tw + 6
    yy = y0 + 88
    if tab == "AUTO":
        rows = [("AUTO PLAY", 1), ("AI BRAIN", 1), ("KEEPER", 1), ("AIM POST", 1), ("HUMANIZER", 1), ("SOUNDS", 0)]
        for label, on in rows:
            rr(d, x0 + 12, yy, w - 24, 30, 15, fill=(14, 24, 62), outline=A_LINE, width=2)
            txt(d, x0 + 26, yy + 7, label, "impact", 12, A_TX)
            rr(d, x0 + w - 12 - 44 - 8, yy + 5, 44, 20, 10, fill=(A_OR if on else (60, 70, 110)), outline=A_LINE, width=2)
            kx = (x0 + w - 12 - 44 - 8 + 21) if on else (x0 + w - 12 - 44 - 8 + 3)
            rr(d, kx, yy + 8, 14, 14, 7, fill=A_TX, outline=A_LINE, width=1.5)
            yy += 35
        txt(d, x0 + 16, yy + 6, "ACTION  AERIAL   ·   RANK RUSH LEGEND", "impact", 10, A_YEL)
    elif tab == "STATS":
        # scoreboard
        rr(d, x0 + 12, yy, w - 24, 44, 12, fill=(12, 22, 56), outline=A_LINE, width=2)
        txt(d, x0 + 24, yy + 8, "2", "impact", 20, A_TX)
        txt(d, x0 + 130, yy + 12, ":", "impact", 16, A_CYAN, anchor="ma")
        txt(d, x0 + w - 24, yy + 8, "1", "impact", 20, A_TX, anchor="ra")
        txt(d, x0 + w / 2 + 2, yy + 6, "1:12", "impact", 11, A_YEL, anchor="ma")
        yy += 52
        cells = [("37", "WINS", A_CYAN), ("11", "LOSSES", A_OR), ("77%", "WIN RATE", A_YEL), ("4", "STREAK", A_TX),
                 ("96", "GOALS", A_CYAN), ("44", "SAVES", A_TX), ("2.6", "AVG", A_TX), ("9", "BEST", A_YEL)]
        for i, (v, l, c) in enumerate(cells):
            cx = x0 + 12 + (i % 4) * 71
            cy = yy + (i // 4) * 48
            rr(d, cx, cy, 66, 42, 10, fill=(12, 22, 56), outline=A_LINE, width=2)
            txt(d, cx + 33, cy + 4, v, "impact", 17, c, anchor="ma")
            txt(d, cx + 33, cy + 27, l, "impact", 8, A_TX, anchor="ma")
        yy += 102
        rr(d, x0 + 12, yy, w - 24, 22, 11, fill=A_OR, outline=A_LINE, width=2)
        txt(d, x0 + w / 2, yy + 3, "RESET STATS", "impact", 10, A_LINE, anchor="ma")
    else:
        rows = [("QUEUE MODE", "SOCCAR"), ("TEAM SIZE", "2"), ("QUEUE TYPE", "RANKED"), ("RANK PRESET", "RUSH LEGEND")]
        for l, v in rows:
            rr(d, x0 + 12, yy, w - 24, 30, 15, fill=(14, 24, 62), outline=A_LINE, width=2)
            txt(d, x0 + 26, yy + 8, l, "impact", 11, A_TX)
            txt(d, x0 + w - 26, yy + 8, v, "impact", 11, A_CYAN, anchor="ra")
            yy += 35
    return (w, h)


# ---------------- B) SCOREBOARD ----------------
B_BG = (5, 5, 5)
B_AMB = (255, 176, 0)
B_GRN = (57, 255, 20)
B_RED = (255, 59, 48)
B_DIM = (70, 70, 70)
B_TX = (230, 230, 220)


def board_panel(d, x0, y0, tab):
    w = 300
    h = 300
    rr(d, x0, y0, w, h, 4, fill=B_BG, outline=(50, 50, 50), width=1)
    # header LED row
    txt(d, x0 + 12, y0 + 8, "SIDESTRIKE", "mono", 15, B_AMB)
    txt(d, x0 + 12, y0 + 26, "WRAITH  /  RUSH LEGEND", "mono", 8, B_DIM)
    txt(d, x0 + w - 12, y0 + 8, "60FPS", "mono", 9, B_GRN, anchor="ra")
    d.line([(x0 + 8) * S, (y0 + 42) * S, (x0 + w - 8) * S, (y0 + 42) * S], fill=(50, 50, 50), width=S)
    # scoreboard line
    txt(d, x0 + 12, y0 + 50, "HOME", "mono", 8, B_DIM)
    txt(d, x0 + 12, y0 + 60, "2", "mono", 28, B_AMB)
    txt(d, x0 + 70, y0 + 60, "-", "mono", 28, B_DIM)
    txt(d, x0 + 96, y0 + 60, "1", "mono", 28, B_AMB)
    txt(d, x0 + 130, y0 + 50, "AWAY", "mono", 8, B_DIM)
    txt(d, x0 + w - 12, y0 + 52, "1:12", "mono", 22, B_GRN, anchor="ra")
    d.line([(x0 + 8) * S, (y0 + 98) * S, (x0 + w - 8) * S, (y0 + 98) * S], fill=(50, 50, 50), width=S)
    # tabs with brackets
    tabs = ["AUTO", "QUEUE", "TUNING", "STATS"]
    tx = x0 + 12
    for t in tabs:
        act = t == tab
        txt(d, tx, y0 + 106, ("[" + t + "]") if act else t, "mono", 10, (B_AMB if act else B_DIM))
        tx += 66
    yy = y0 + 130
    if tab == "AUTO":
        rows = [("AUTO PLAY", "ON"), ("AI BRAIN", "ON"), ("KEEPER", "ON"), ("AIM POST", "ON"), ("HUMANIZER", "ON"), ("SOUNDS", "OFF")]
        for l, v in rows:
            txt(d, x0 + 14, yy, l, "mono", 11, B_TX)
            txt(d, x0 + w - 14, yy, v, "mono", 11, (B_GRN if v == "ON" else B_DIM), anchor="ra")
            d.line([(x0 + 10) * S, (yy + 17) * S, (x0 + w - 10) * S, (yy + 17) * S], fill=(36, 36, 36), width=S)
            yy += 20
        txt(d, x0 + 14, yy + 10, "ACTION AERIAL", "mono", 11, B_AMB)
    elif tab == "STATS":
        cells = [("37", "WINS"), ("11", "LOSSES"), ("77%", "WIN%"), ("4", "STREAK"), ("96", "GOALS"), ("44", "SAVES"), ("2.6", "AVG"), ("9", "BEST")]
        for i, (v, l) in enumerate(cells):
            cx = x0 + 14 + (i % 4) * 70
            cy = yy + (i // 4) * 52
            txt(d, cx, cy, v, "mono", 20, (B_AMB if i in (2, 3) else B_GRN))
            txt(d, cx, cy + 28, l, "mono", 7, B_DIM)
        yy += 112
        txt(d, x0 + 14, yy, "ALL 48G  37W 11L  |  LAST W 3-1", "mono", 9, B_TX)
    else:
        rows = [("MODE", "SOCCAR"), ("SIZE", "2"), ("TYPE", "RANKED"), ("PRESET", "RUSH LEGEND")]
        for l, v in rows:
            txt(d, x0 + 14, yy, l, "mono", 11, B_DIM)
            txt(d, x0 + w - 14, yy, v, "mono", 11, B_AMB, anchor="ra")
            d.line([(x0 + 10) * S, (yy + 17) * S, (x0 + w - 10) * S, (yy + 17) * S], fill=(36, 36, 36), width=S)
            yy += 22
    return (w, h)


# ---------------- C) MINIMAL SPORT ----------------
C_BG = (244, 242, 237)
C_INK = (16, 16, 16)
C_GREY = (120, 118, 112)
C_RED = (216, 38, 38)


def minimal_panel(d, x0, y0, tab):
    w = 300
    h = 300
    rr(d, x0, y0, w, h, 2, fill=C_BG, outline=C_INK, width=1)
    txt(d, x0 + 12, y0 + 10, "SIDESTRIKE WRAITH", "bahn", 16, C_INK)
    txt(d, x0 + w - 12, y0 + 13, "v3.7", "bahn", 9, C_GREY, anchor="ra")
    d.line([(x0 + 12) * S, (y0 + 32) * S, (x0 + w - 12) * S, (y0 + 32) * S], fill=C_INK, width=S)
    tabs = ["AUTO", "QUEUE", "TUNING", "STATS"]
    tx = x0 + 12
    for t in tabs:
        act = t == tab
        txt(d, tx, y0 + 38, t, "bahn", 9, (C_INK if act else C_GREY))
        if act:
            d.line([(tx) * S, (y0 + 51) * S, (tx + 32) * S, (y0 + 51) * S], fill=C_INK, width=2 * S)
        tx += 56
    d.line([(x0 + 12) * S, (y0 + 56) * S, (x0 + w - 12) * S, (y0 + 56) * S], fill=(200, 198, 192), width=S)
    yy = y0 + 66
    if tab == "AUTO":
        for l, v in [("Auto Play", "ON"), ("AI Brain", "ON"), ("Auto Keeper", "ON"), ("Aim At Post", "ON"), ("Humanizer", "ON"), ("Training", "OFF")]:
            txt(d, x0 + 12, yy, l, "bahn", 11, C_INK)
            txt(d, x0 + w - 12, yy, v, "bahn", 10, (C_INK if v == "ON" else C_GREY), anchor="ra")
            d.line([(x0 + 12) * S, (yy + 18) * S, (x0 + w - 12) * S, (yy + 18) * S], fill=(210, 208, 202), width=S)
            yy += 22
        txt(d, x0 + 12, yy + 8, "AERIAL  /  1:12  /  2:1", "bahn", 10, C_GREY)
    elif tab == "STATS":
        cells = [("37", "WINS"), ("11", "LOSSES"), ("77%", "WIN RATE"), ("4", "STREAK"), ("96", "GOALS"), ("44", "SAVES"), ("2.6", "AVG"), ("9", "BEST")]
        for i, (v, l) in enumerate(cells):
            cx = x0 + 12 + (i % 4) * 71
            cy = yy + (i // 4) * 46
            txt(d, cx, cy, v, "bahn", 20, C_INK)
            txt(d, cx, cy + 24, l, "bahn", 7, C_GREY)
        yy += 100
        d.line([(x0 + 12) * S, yy * S, (x0 + w - 12) * S, yy * S], fill=C_INK, width=S)
        txt(d, x0 + 12, yy + 6, "RANK RUSH LEGEND  ·  48 GAMES  ·  LAST W 3-1", "bahn", 8, C_GREY)
    else:
        for l, v in [("Mode", "SOCCAR"), ("Team size", "2"), ("Queue type", "RANKED"), ("Preset", "RUSH LEGEND")]:
            txt(d, x0 + 12, yy, l, "bahn", 11, C_INK)
            txt(d, x0 + w - 12, yy, v, "bahn", 10, C_GREY, anchor="ra")
            d.line([(x0 + 12) * S, (yy + 18) * S, (x0 + w - 12) * S, (yy + 18) * S], fill=(210, 208, 202), width=S)
            yy += 24
    return (w, h)


def sheet(draw_fn, bg, tabA, tabB, pad=24):
    w, h = 300, 330 if tabA == "AUTO" and draw_fn is arcade_panel else 300
    img = Image.new("RGB", ((w * 2 + pad * 3) * S, (h + pad * 2) * S), bg)
    d = ImageDraw.Draw(img)
    draw_fn(d, pad, pad, tabA)
    draw_fn(d, pad * 2 + w, pad, tabB)
    return img


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(out, exist_ok=True)

    img = Image.new("RGB", ((300 * 2 + 24 * 3) * S, (330 + 48) * S), (8, 16, 44))
    d = ImageDraw.Draw(img)
    arcade_panel(d, 24, 24, "AUTO")
    arcade_panel(d, 24 * 2 + 300, 24, "STATS")
    img.save(os.path.join(out, "ui-v2-arcade.png"))

    img = Image.new("RGB", ((300 * 2 + 24 * 3) * S, (300 + 48) * S), (5, 5, 5))
    d = ImageDraw.Draw(img)
    board_panel(d, 24, 24, "AUTO")
    board_panel(d, 24 * 2 + 300, 24, "STATS")
    img.save(os.path.join(out, "ui-v2-scoreboard.png"))

    img = Image.new("RGB", ((300 * 2 + 24 * 3) * S, (300 + 48) * S), (220, 218, 212))
    d = ImageDraw.Draw(img)
    minimal_panel(d, 24, 24, "AUTO")
    minimal_panel(d, 24 * 2 + 300, 24, "STATS")
    img.save(os.path.join(out, "ui-v2-minimal.png"))
    print("rendered 3 styles to", out)


if __name__ == "__main__":
    main()
