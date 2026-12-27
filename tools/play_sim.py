"""Per-play simulator: touches, goals, saves and boost spent per play.

Uses the ball model of tools/sim.py. Each play:
- GROUND: drive + flip shot (speed 24, noise 1.5, no boost)
- AERIAL: jump + boost + flip (speed 20, noise 0.8, boost 30 units = 0.75 s)
- AERIAL no boost: jump + flip only (speed 17, noise 1.4)
Keeper blocks if the ball crosses within 2.4 m of him.

Run: python tools/play_sim.py
"""
import math
import random
import sim

BOOST_PER_PLAY = 30


def play(kind, rng):
    bx = rng.uniform(-16, 16)
    if kind == "GROUND":
        by, speed, noise, boost, aerial = rng.uniform(1.5, 2.2), 24.0, 1.5, 0, False
    elif kind == "AERIAL":
        by, speed, noise, boost, aerial = rng.uniform(4.5, 9.0), 20.0, 0.8, BOOST_PER_PLAY, True
    else:
        by, speed, noise, boost, aerial = rng.uniform(4.5, 9.0), 17.0, 1.4, 0, True
    ky = 12.8 + rng.uniform(-2.0, 2.0)
    low, high = sim.GOAL_BOTTOM + 1.9, sim.GOAL_TOP - 1.9
    ty = low if abs(low - ky) > abs(high - ky) else high
    vx, vy = sim.aim_shot(bx, by, sim.GOAL_X + 1.0, ty, speed, noise, rng, 0.0)
    touched = speed > 0.0
    goal = sim.scores(bx, by, vx, vy, keeper_y=ky)
    # save: would score without keeper, blocked with keeper
    save = (not goal) and sim.scores(bx, by, vx, vy, keeper_y=None)
    return touched, goal, save, boost


def main():
    n = 300
    print("| play type | touches | goals | saved | boost per play |")
    print("|---|---|---|---|---|")
    for kind in ("GROUND", "AERIAL", "AERIAL no boost"):
        rng = random.Random(11)
        t = g = s = b = 0
        for _ in range(n):
            tt, gg, ss, bb = play(kind, rng)
            t += tt
            g += gg
            s += ss
            b += bb
        print("| %s | %.0f%% | %.0f%% | %.0f%% | %.0f |" % (kind, 100 * t / n, 100 * g / n, 100 * s / n, b / n))


if __name__ == "__main__":
    main()
