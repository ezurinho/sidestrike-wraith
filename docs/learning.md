# Online learning (bandit + opponent model)

Learning is **off by default**. Turn on **AI Brain** and **Learning** in the
AUTO tab to use it.

## What the bot learns

1. **Bandit table** (`Stats.data.brain`, saved in the stats JSON):
   bucket = zone (defend / mid / attack) + ball height (ground / high) +
   distance (near / far) + rival near (R / N). Actions: `ground`, `aerial`.
   Outcome reward: 1.0 for a goal + 0.5 for a touch, 0 for a miss.
   The value of an action is `(s + 0.5) / (n + 1)` (a small prior so a new
   action is not zero). The plan search adds `(value - 0.5) * 0.8` to the
   score of ground and aerial plans, so a bucket that works gets picked more.
2. **Opponent model** (`Stats.data.opp[userId]`): goals and whether the goal
   came from a high ball (aerial) or a low ball. The STATS tab shows the rival
   name and these numbers (rival card).
3. **Imitation hooks**: goals from rivals are saved with the ball height, so
   the same bucket gets a higher weight for the matching action.

Every play is recorded when the bot jumps (ground or aerial), and the reward
is written 1.3 s later (goal + touch). Saves are debounced: the stats file is
written at most every 5 seconds, not on every play.

## Offline training

`tools/train_bandit.py [plays]` runs GROUND vs AERIAL plays in the ball
simulator (`tools/sim.py`) and writes `trained/policy.json`. The script loads
it at start when the local brain is empty.

Result of `python tools/train_bandit.py 4000`: 24 buckets, 8000 episodes
(4000 ground + 4000 aerial). Ground and aerial both convert about 82 - 83% on
the open post in the simulator, so the trained policy is a **neutral prior**
(about 0.92 reward for both actions in every bucket). The real signal comes
from online play, where the rival, the keeper and the ping change the outcome.

## Self-play curve (sanity check only)

`tools/selfplay.py` runs a small bandit against a fixed rival (83% win chance
per shot) and prints the win rate after N training plays:

| plays | win rate |
|---|---|
| 0 | 14.4% |
| 100 | 12.6% |
| 500 | 12.5% |
| 2000 | 15.1% |
| 4000 | 13.2% |

This is a **toy model**: the rival is a constant, so the curve is flat and it
is not a measurement of real skill. It only checks that the bandit code runs
and does not blow up. A real curve needs live matches (the stats file keeps
the win rate and the learned cells).

## Reset

`RESET` in the STATS tab clears stats, brain, opponent model, history,
highlights and rank history. `Stats.reset()` does the same from the console.
