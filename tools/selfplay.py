"""Quick self-play curve: win rate of the bandit vs training plays (sim rates)."""
import json, random, os
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
rates = {"ground": 0.82, "aerial": 0.83}
rival = 0.83


def run(plays, matches=800):
    rng = random.Random(3)
    table = {}
    for _ in range(plays):
        key = "%d%d%d%s%s%s" % (rng.choice([0,1,2]), rng.choice([0,1]), rng.choice([0,1]), rng.choice(["N","R"]), rng.choice(["S","F"]), rng.choice(["D","A"]))
        act = rng.choice(["ground", "aerial"])
        cell = table.setdefault(key, {}).setdefault(act, [0, 0.0])
        cell[0] += 1
        cell[1] += 1 if rng.random() < rates[act] else 0
    wins = 0
    for _ in range(matches):
        key = "%d%d%d%s%s%s" % (rng.choice([0,1,2]), rng.choice([0,1]), rng.choice([0,1]), rng.choice(["N","R"]), rng.choice(["S","F"]), rng.choice(["D","A"]))
        row = table.get(key, {})
        if rng.random() < 0.15 or not row:
            act = rng.choice(["ground", "aerial"])
        else:
            act = max(row, key=lambda a: (row[a][1] + 0.5) / (row[a][0] + 1))
        if rng.random() < rates[act] and rng.random() > rival:
            wins += 1
    return wins / matches


for n in (0, 100, 500, 2000, 4000):
    print("| %d | %.1f%% |" % (n, 100 * run(n)))
