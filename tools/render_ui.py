"""Render the Sidestrike Wraith panel mockups to PNG (design preview).

Run: python tools/render_ui.py <out_dir>
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFont

W = 316
S = 2  # scale


def F(name, size):
    fonts = {
        "bold": "C:/Windows/Fonts/bahnschrift.ttf",
        "mono": "C:/Windows/Fonts/consolab.ttf",
        "text": "C:/Windows/Fonts/segoeui.ttf",
        "semib": "C:/Windows/Fonts/segoeuib.ttf",
    }
    try:
        return ImageFont.truetype(fonts[name], int(size * S))
    except Exception:
        return ImageFont.load_default()


INK = (13, 15, 19)
INK2 = (20, 24, 31)
LINE = (38, 45, 58)
TEXT = (240, 244, 248)
MUTE = (133, 146, 164)
AMBER = (242, 166, 90)
MINT = (125, 226, 184)
CORAL = (255, 107, 107)
DIM = (52, 61, 78)


def rr(d, x, y, w, h, r, fill=None, outline=None, width=1):
    d.rounded_rectangle([x * S, y * S, (x + w) * S, (y + h) * S], radius=r * S, fill=fill, outline=outline, width=int(width * S))


def txt(d, x, y, text, font, size, fill, anchor="la"):
    d.text((x * S, y * S), text, font=F(font, size), fill=fill, anchor=anchor)


def panel_base(d, x0=0, y0=0, w=W, h=760):
    rr(d, x0, y0, w, h, 20, fill=INK, outline=LINE, width=1.2)
    # top accent strip
    rr(d, x0 + 18, y0 + 0, w - 36, 3, 2, fill=AMBER)
    # header mark
    rr(d, x0 + 16, y0 + 16, 26, 26, 8, fill=AMBER)
    txt(d, x0 + 29, y0 + 20, "W", "bold", 17, INK, anchor="ma")
    txt(d, x0 + 50, y0 + 13, "SIDESTRIKE", "bold", 15, TEXT)
    txt(d, x0 + 50, y0 + 30, "WRAITH  v3.5", "text", 9, AMBER)
    rr(d, x0 + w - 42, y0 + 14, 26, 26, 9, fill=INK2, outline=LINE)
    txt(d, x0 + w - 29, y0 + 18, "–", "bold", 15, TEXT, anchor="ma")


def toggle(d, x, y, on):
    rr(d, x, y, 44, 24, 12, fill=(AMBER if on else DIM))
    kx = x + (44 - 21) if on else x + 3
    rr(d, kx, y + 3, 18, 18, 9, fill=TEXT)


def slider(d, x, y, frac, label):
    rr(d, x, y, 150, 6, 3, fill=DIM)
    rr(d, x, y, max(6, 150 * frac), 6, 3, fill=AMBER)
    rr(d, x + 150 * frac - 7, y - 4, 14, 14, 7, fill=TEXT)


def row(d, y, label, right=None, on=None, value=None, x0=0, w=W):
    rr(d, x0 + 12, y, w - 24, 38, 10, fill=INK2)
    txt(d, x0 + 26, y + 11, label, "semib", 12, TEXT)
    if on is not None:
        toggle(d, x0 + w - 24 - 44 - 8, y + 7, on)
    elif value is not None:
        txt(d, x0 + w - 30, y + 10, value, "bold", 12, AMBER, anchor="ra")
    return y + 42


def section(d, y, text, x0=0, w=W):
    txt(d, x0 + 18, y, text, "bold", 10, MUTE)
    d.line([x0 * S + 18 * S, (y + 16) * S, (x0 + w) * S - 18 * S, (y + 16) * S], fill=LINE, width=S)
    return y + 24


def draw_open():
    H = 830
    img = Image.new("RGB", (W * S, H * S), (7, 8, 11))
    d = ImageDraw.Draw(img)
    panel_base(d, 0, 0, W, H)
    y = 58
    # status bar
    rr(d, 14, y, W - 28, 46, 12, fill=INK2, outline=LINE)
    rr(d, 26, y + 19, 8, 8, 4, fill=MINT)
    txt(d, 40, y + 8, "MATCH", "bold", 12, TEXT)
    txt(d, 40, y + 24, "ACTION  AERIAL", "text", 9, MUTE)
    txt(d, W - 26, y + 8, "2 - 1", "mono", 16, TEXT, anchor="ra")
    txt(d, W - 26, y + 26, "1:12  ·  60FPS", "mono", 8, MUTE, anchor="ra")
    y += 56
    y = section(d, y, "AUTOPILOT")
    y = row(d, y, "Auto Play", on=True)
    y = row(d, y, "AI Brain", on=True)
    y = row(d, y, "Auto Keeper", on=True)
    y = row(d, y, "Aim At Post", on=True)
    y = row(d, y, "Humanizer", on=True)
    y = row(d, y, "Sounds", on=False)
    y = row(d, y, "Training", on=False)
    y = section(d, y + 4, "QUEUE & RANK")
    y = row(d, y, "Auto Queue", on=True)
    y = row(d, y, "Queue Mode", value="SOCCAR")
    y = row(d, y, "Team Size", value="2")
    y = row(d, y, "Queue Type", value="RANKED")
    y = row(d, y, "Legit Level", value="NORMAL")
    y = row(d, y, "Rank Preset", value="RUSH LEGEND")
    y = section(d, y + 4, "TUNING")
    y = row(d, y, "Stick Power", value="100%")
    y = row(d, y, "Stick Speed", value="72%")
    y = section(d, y + 4, "CAREER")
    # stats card
    rr(d, 12, y, W - 24, 134, 12, fill=INK2, outline=LINE)
    txt(d, 24, y + 8, "CAREER STATS", "bold", 10, MUTE)
    rr(d, W - 76, y + 6, 52, 17, 6, fill=DIM)
    txt(d, W - 50, y + 9, "RESET", "bold", 8, TEXT, anchor="ma")
    cells = [("37", "WINS", MINT), ("11", "LOSSES", CORAL), ("77%", "WIN %", MINT), ("4", "STREAK", AMBER),
             ("96", "GOALS", TEXT), ("44", "SAVES", TEXT), ("2.6", "AVG GOALS", TEXT), ("9", "BEST", TEXT)]
    for i, (v, s, c) in enumerate(cells):
        cx = 21 + (i % 4) * 68
        cy = y + 28 + (i // 4) * 34
        rr(d, cx, cy, 64, 30, 8, fill=INK)
        txt(d, cx + 32, cy + 3, v, "bold", 13, c, anchor="ma")
        txt(d, cx + 32, cy + 18, s, "text", 7, MUTE, anchor="ma")
    txt(d, 24, y + 100, "SOCCAR 2V2  12 games  -  RANK RUSH LEGEND", "text", 8, MUTE)
    txt(d, 24, y + 112, "ALL 48 games  37W 11L  96 goals  |  S 5W 1L  |  LAST W 3-1", "text", 8, AMBER)
    # bars
    cols = [MINT, MINT, CORAL, MINT, MINT, AMBER, MINT, CORAL]
    for i, c in enumerate(cols):
        rr(d, 24 + i * 34, y + 124, 30, 6, 3, fill=c)
    y += 144
    rr(d, 16, y + 4, W - 32, 1, 0, fill=LINE)
    txt(d, 18, y + 10, "RShift hide  ·  LShift auto play", "text", 8, MUTE)
    return img


def draw_min():
    img = Image.new("RGB", (200 * S, 200 * S), (7, 8, 11))
    d = ImageDraw.Draw(img)
    rr(d, 70, 70, 54, 54, 27, fill=INK, outline=AMBER, width=1.5)
    txt(d, 97, 82, "W", "bold", 22, AMBER, anchor="ma")
    rr(d, 112, 80, 10, 10, 5, fill=MINT)
    return img


def draw_states():
    img = Image.new("RGB", (360 * S, 300 * S), (7, 8, 11))
    d = ImageDraw.Draw(img)
    toasts = [("WIN 3-1", MINT, "toast"), ("LOSS 1-4", CORAL, "toast"), ("RANK APEX III", AMBER, "toast"), ("STREAK x4", AMBER, "toast")]
    y = 30
    for text, c, _ in toasts:
        rr(d, 30, y, 190, 32, 10, fill=INK2, outline=c, width=1.4)
        txt(d, 125, y + 8, text, "bold", 13, TEXT, anchor="ma")
        y += 46
    # badges
    for i, (t, c) in enumerate([("MATCH", MINT), ("QUEUE", AMBER), ("LOBBY", MUTE), ("RESULTS", AMBER), ("TRAINING", MINT)]):
        x = 250 if i % 2 == 0 else 250
    yy = 40
    for t, c in [("MATCH", MINT), ("QUEUE", AMBER), ("LOBBY", MUTE), ("RESULTS", AMBER), ("TRAINING", MINT)]:
        rr(d, 244, yy, 86, 22, 8, fill=INK2, outline=c, width=1.1)
        rr(d, 254, yy + 8, 6, 6, 3, fill=c)
        txt(d, 266, yy + 5, t, "bold", 9, TEXT)
        yy += 30
    return img


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(out, exist_ok=True)
    draw_open().save(os.path.join(out, "ui-v1-panel.png"))
    draw_min().save(os.path.join(out, "ui-v1-minimized.png"))
    draw_states().save(os.path.join(out, "ui-v1-states.png"))
    # stats focus = crop of the stats card from the open panel
    open_img = draw_open()
    y0 = 0
    crop = open_img.crop((0, int(596 * S), W * S, int(760 * S)))
    crop.save(os.path.join(out, "ui-v1-stats.png"))
    print("rendered to", out)


if __name__ == "__main__":
    main()
