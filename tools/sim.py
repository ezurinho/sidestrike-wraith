"""Offline ballistic simulator for Sidestrike Soccer shot testing.

Model: ball point mass with gravity (from the game's Tuning), elastic walls
from the arena outline printed by the game client (metres), goal mouth at
x = 25.6, y 7.68..17.92 (and mirror).

Run: python tools/sim.py
"""
import math
import random
import sys

G = 9.81 * 0.9  # ball gravity scale
R = 1.5
E = 0.5  # level restitution (staticRestitution)
DT = 1.0 / 60.0
GOAL_X = 25.6
GOAL_Y1, GOAL_Y2 = 7.12, 18.63
GOAL_TOP, GOAL_BOTTOM = 17.92, 7.68

# arena outline (metres) taken from ArenaProfile of the game (standard arena)
PTS = [
    (-22.2, 0), (-22.8, 0.1), (-23.3, 0.2), (-23.9, 0.5), (-24.4, 0.8), (-24.8, 1.3),
    (-25.1, 1.8), (-25.4, 2.4), (-25.5, 3.1), (-25.5, 3.2), (-25.6, 7.7), (-30.1, 7.7),
    (-30.5, 7.7), (-30.9, 7.8), (-31.5, 8.1), (-32.0, 8.5), (-32.6, 9.1), (-33.0, 9.7),
    (-33.2, 10.3), (-33.3, 10.7), (-33.3, 10.9), (-33.3, 14.7), (-33.2, 15.1),
    (-33.1, 15.6), (-32.9, 16.1), (-32.4, 16.7), (-31.9, 17.2), (-31.3, 17.6),
    (-30.7, 17.8), (-30.2, 17.9), (-30.1, 17.9), (-25.6, 17.9), (-25.6, 18.0),
    (-25.6, 22.2), (-25.5, 23.1), (-25.3, 23.9), (-24.9, 24.6), (-24.4, 25.3),
    (-23.8, 25.9), (-23.1, 26.3), (-22.3, 26.6), (-21.3, 26.8), (-20.6, 26.9),
    (0.0, 26.9), (20.8, 26.9), (21.8, 26.8), (22.6, 26.6), (23.4, 26.2), (24.0, 25.7),
    (24.6, 25.1), (25.0, 24.4), (25.4, 23.6), (25.6, 22.7), (25.6, 22.0), (25.6, 17.9),
    (25.7, 17.9), (30.1, 17.9), (30.6, 17.9), (31.2, 17.7), (31.7, 17.4), (32.2, 17.1),
    (32.6, 16.6), (33.0, 16.0), (33.2, 15.5), (33.3, 15.0), (33.3, 14.7), (33.3, 10.9),
    (33.2, 10.5), (33.1, 10.0), (32.9, 9.5), (32.4, 8.9), (31.9, 8.4), (31.3, 8.0),
    (30.7, 7.8), (30.2, 7.7), (30.1, 7.7), (25.6, 7.7), (25.6, 3.2), (25.6, 2.8),
    (25.4, 2.3), (25.2, 1.8), (24.8, 1.3), (24.3, 0.8), (23.7, 0.4), (23.1, 0.1),
    (22.6, 0.0), (22.3, 0.0), (-23.7, 0.0),
]

SEGS = []
for i in range(len(PTS)):
    x1, y1 = PTS[i]
    x2, y2 = PTS[(i + 1) % len(PTS)]
    dx, dy = x2 - x1, y2 - y1
    L2 = dx * dx + dy * dy
    if L2 < 1e-9:
        continue
    bminx, bmaxx = min(x1, x2) - 3.0, max(x1, x2) + 3.0
    bminy, bmaxy = min(y1, y2) - 3.0, max(y1, y2) + 3.0
    SEGS.append((x1, y1, dx, dy, L2, math.sqrt(L2), bminx, bmaxx, bminy, bmaxy))


def _closest(px, py, s):
    x1, y1, dx, dy, L2, Lv, _a, _b, _c, _d = s
    t = ((px - x1) * dx + (py - y1) * dy) / L2
    if t < 0:
        t = 0
    elif t > 1:
        t = 1
    qx, qy = x1 + dx * t, y1 + dy * t
    return qx, qy


def scores(x, y, vx, vy, steps=300, keeper_y=None):
    """Ball at (x, y) with velocity (vx, vy). True if it enters the right goal."""
    for _ in range(steps):
        vy -= G * DT
        x += vx * DT
        y += vy * DT
        if x >= GOAL_X and GOAL_Y1 <= y <= GOAL_Y2:
            if keeper_y is not None and abs(y - keeper_y) < 2.4:
                return False
            return True
        if x > 40 or x < -40 or y > 34 or y < -4:
            return False
        for s in SEGS:
            if x < s[6] or x > s[7] or y < s[8] or y > s[9]:
                continue
            qx, qy = _closest(x, y, s)
            ddx, ddy = x - qx, y - qy
            d = math.hypot(ddx, ddy)
            if d < R:
                if d < 1e-6:
                    nx, ny = 0.0, 1.0
                else:
                    nx, ny = ddx / d, ddy / d
                x = qx + nx * R
                y = qy + ny * R
                vn = vx * nx + vy * ny
                if vn < 0:
                    vx -= (1 + E) * vn * nx
                    vy -= (1 + E) * vn * ny
    return False


def aim_shot(bx, by, target_x, target_y, speed, noise_deg, rng, elev_deg=0.0):
    """Ballistic launch (gravity solved) at a target point with angle noise."""
    dx, dy = target_x - bx, target_y - by
    if dx < 0.5:
        dx = 0.5
    v2 = speed * speed
    disc = v2 * v2 - G * (G * dx * dx + 2.0 * dy * v2)
    if disc < 0:
        ang = math.atan2(dy, dx)
    else:
        tan_t = (v2 - math.sqrt(disc)) / (G * dx)
        if tan_t < -1:
            tan_t = (v2 + math.sqrt(disc)) / (G * dx)
        ang = math.atan(tan_t)
    ang += math.radians(elev_deg)
    ang += math.radians(rng.gauss(0, noise_deg))
    return math.cos(ang) * speed, math.sin(ang) * speed


def conversion(speed, noise, n=220, aerial=False, target_mode="post", seed=7, elev=0.0, keeper=False):
    rng = random.Random(seed)
    ok = 0
    tries = 0
    for _ in range(n):
        bx = rng.uniform(-18, 18)
        by = rng.uniform(4.5, 9.0) if aerial else rng.uniform(1.5, 2.2)
        ky = None
        if keeper:
            ky = 12.8 + rng.uniform(-2.0, 2.0)
        if target_mode == "center":
            ty = 12.8
        elif target_mode == "post":
            ty = rng.choice([GOAL_BOTTOM + 1.9, GOAL_TOP - 1.9])
        else:
            low, high = GOAL_BOTTOM + 1.9, GOAL_TOP - 1.9
            ty = low if abs(low - (ky or 12.8)) > abs(high - (ky or 12.8)) else high
        vx, vy = aim_shot(bx, by, GOAL_X + 1.0, ty, speed, noise, rng, elev)
        tries += 1
        if scores(bx, by, vx, vy, keeper_y=ky):
            ok += 1
    return 100.0 * ok / max(1, tries)


def quick():
    ok = True
    if not scores(0, 6, 18.5, 9.7):
        print("FAIL aerial sanity")
        ok = False
    if not scores(0, 1.5, 14, 16):
        print("FAIL center sanity")
        ok = False
    if scores(0, 1.5, 13.1, 4.5):
        print("FAIL ground sanity")
        ok = False
    print("SIM_QUICK", "OK" if ok else "FAILED")
    return 0 if ok else 1


def main():
    if "--quick" in sys.argv:
        sys.exit(quick())
    rng = random.Random(1)
    # sanity checks from the in-client physics logs
    print("check aerial flip (0,6) -> (18.5,9.7) scores:",
          scores(0, 6, 18.5, 9.7))
    print("check center (14,16) scores:", scores(0, 1.5, 14, 16))
    print("check ground hit (13.1,4.5):", scores(0, 1.5, 13.1, 4.5))

    rows = [
        ("red / critical shot (ground flip)", 24.0, 1.5, False, 0.0),
        ("purple / jump shot (underside)", 18.0, 2.0, False, 0.0),
        ("gold / dodge shot (backward)", 22.0, 2.6, True, 0.0),
        ("white gold shot", 23.0, 1.6, True, 0.0),
        ("flip shot (red)", 24.0, 1.5, False, 0.0),
        ("aerial shot", 20.0, 0.7, True, 0.0),
        ("white shot (rapid reset)", 21.0, 1.4, True, 0.0),
        ("ceiling shot", 21.0, 1.5, True, 0.0),
        ("backboard / rebound", 19.0, 1.4, True, 0.0),
        ("pinch shot", 22.0, 1.8, False, 0.0),
        ("dribble flick", 20.0, 1.5, False, 0.0),
        ("bounce shot", 20.0, 1.2, True, 0.0),
        ("purple catch + shot", 20.0, 1.6, True, 0.0),
        ("ceiling reset catch", 20.0, 1.6, True, 0.0),
        ("gold catch + shot", 20.0, 1.8, True, 0.0),
        ("stall reset + flip", 21.0, 1.0, True, 0.0),
        ("stall chain shot", 21.0, 0.9, True, 0.0),
        ("ladder stall shot", 20.0, 1.0, True, 0.0),
        ("360 stall shot", 20.0, 1.4, True, 0.0),
        ("pancake kickoff follow up", 21.0, 1.5, False, 0.0),
        ("gold kickoff", 22.0, 1.6, False, 0.0),
    ]
    print()
    print("| mechanic | aim center (before) | aim open post (after) |")
    print("|---|---|---|")
    for name, speed, noise, aerial, elev in rows:
        b = conversion(speed, noise + 2.0, aerial=aerial, target_mode="center", elev=elev, keeper=True)
        a = conversion(speed, noise, aerial=aerial, target_mode="open", elev=elev, keeper=True)
        print("| %s | %.1f%% | %.1f%% |" % (name, b, a))


if __name__ == "__main__":
    main()
