"""Offline bandit training: runs GROUND vs AERIAL plays and writes trained/policy.json.

Bucket = zone (ball side) + height (ground/high) + distance + rival near +
ball speed (slow / fast) + deep defense (our third / other). 96 buckets.
The reward is 1.0 for a goal + 0.5 for a touch (same as the game script).
Run: python tools/train_bandit.py [plays]
"""
import json
import os
import random
import sim

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def episode(rng, kind, fast):
    bx = rng.uniform(-16, 16)
    if kind == "ground":
        by, speed, noise = rng.uniform(1.5, 2.2), (24.0 if fast else 12.0), 1.5
    else:
        by, speed, noise = rng.uniform(4.5, 9.0), (20.0 if fast else 11.0), 0.8
    ky = 12.8 + rng.uniform(-2.0, 2.0)
    low, high = sim.GOAL_BOTTOM + 1.9, sim.GOAL_TOP - 1.9
    ty = low if abs(low - ky) > abs(high - ky) else high
    vx, vy = sim.aim_shot(bx, by, sim.GOAL_X + 1.0, ty, speed, noise, rng, 0.0)
    goal = sim.scores(bx, by, vx, vy, keeper_y=ky)
    return 1.0 + 0.5 if goal else 0.5


def main():
    plays = int(os.sys.argv[1]) if len(os.sys.argv) > 1 else 2000
    rng = random.Random(7)
    table = {}
    for _ in range(plays):
        for kind in ("ground", "aerial"):
            zone = rng.choice([0, 1, 2])
            height = 0 if kind == "ground" else 1
            dist = rng.choice([0, 1])
            rival = rng.choice(["N", "R"])
            fast = rng.random() < 0.5
            deep = rng.choice(["D", "A"])
            key = "%d%d%d%s%s%s" % (zone, height, dist, rival, "F" if fast else "S", deep)
            row = table.setdefault(key, {})
            cell = row.setdefault(kind, {"n": 0, "s": 0})
            cell["n"] += 1
            cell["s"] += episode(rng, kind, fast)
    out = os.path.join(ROOT, "trained")
    os.makedirs(out, exist_ok=True)
    with open(os.path.join(out, "policy.json"), "w", encoding="utf-8") as f:
        json.dump({"v": 1, "plays": plays, "brain": table}, f)
    print("trained", len(table), "buckets with", plays, "plays")


if __name__ == "__main__":
    main()
