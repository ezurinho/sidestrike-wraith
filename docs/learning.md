# Online learning (bandit + opponent model)

Learning is **off by default**. Turn on **AI Brain** and **Learning** in the
AUTO tab to use it.

## What the bot learns

1. **Bandit table** (`Stats.data.brain`, saved in the stats JSON):
   bucket = zone (defend / mid / attack) + ball height (ground / high) +
   distance (near / far) + rival near (R / N) + ball speed (slow S / fast F,
   over 14 m/s) + deep defense (ball in our third D / other A). 96 buckets.
   Actions: `ground`, `aerial`.
   Outcome reward: 1.0 for a goal + 0.5 for a touch, 0 for a miss.
   The value of an action is `(s + 0.5) / (n + 1)` (a small prior so a new
   action is not zero). The plan search adds `(value - 0.5) * 0.8` to the
   score of ground and aerial plans, so a bucket that works gets picked more.
   Credit assignment: if the rival scores within 2.5 s after a recorded play,
   the same bucket and action get a -0.5 penalty, so risky plays that lead to
   a goal against lose value.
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

Result of `python tools/train_bandit.py 4000`: 96 buckets, 8000 episodes
(4000 ground + 4000 aerial). Ground and aerial both convert about 82 - 83% on
the open post in the simulator, so the trained policy is a **neutral prior**
(about 0.92 reward for both actions in every bucket). The real signal comes
from online play, where the rival, the keeper and the ping change the outcome.

The offline match simulator (`tools/match_sim.py`) shows the same thing from
the other side: with AI Brain on, aerials win the ball (4.5 of 5.0 tries per
match) and the bot wins 7-1-0 with 4.50 goals for and 1.25 against, close to
the safe ground play (7-0-1, 4.25 / 1.38). The learned bias is a small nudge,
not a replacement for the plan search.

## Self-play curve (sanity check only)

`tools/selfplay.py` runs a small bandit (96 buckets) against a fixed rival
(83% win chance per shot) and prints the win rate after N training plays:

| plays | win rate |
|---|---|
| 0 | 14.5% |
| 100 | 14.9% |
| 500 | 15.2% |
| 2000 | 15.2% |
| 4000 | 12.8% |

This is a **toy model**: the rival is a constant, so the curve is flat and it
is not a measurement of real skill. It only checks that the bandit code runs
and does not blow up. A real curve needs live matches (the stats file keeps
the win rate and the learned cells).

## Reset

`RESET` in the STATS tab clears stats, brain, opponent model, history,
highlights and rank history. `Stats.reset()` does the same from the console.

## Sim test with the bandit (v4.13)

`tools/match_sim.py` now runs the same bandit: bucket key, reward (1.0 goal +
0.5 touch), the -0.5 penalty when the rival scores within 2.5 s, and the rule
that drops the aerial when its value is under 0.42 and ground is better.
AI Brain, 24 matches, seeds 2000..2023:

| mode | W-D-L | goals for | goals against |
|---|---|---|---|
| learning off | 20-2-2 | 4.17 | 1.04 |
| learning on (all 24) | 22-0-2 | 4.33 | 0.875 |

Blocks of 8 matches with learning on: 7-0-1 (29 cells), 8-0-0 (36 cells),
7-0-1 (42 cells). The sim rival is simple, so the gain is small, but the
bandit does not hurt and the table fills up the way the game script expects.

## Exploration (v4.14)

The learned bonus gets a small random jitter (+-0.05) so the bot still tries
the other option now and then. 24 matches per run, AI Brain, learning on:

| explore | seeds 3000.. | seeds 4000.. |
|---|---|---|
| 0 | 16-4-4 (3.00 / 1.29) | 18-3-3 (4.04 / 1.29) |
| 0.05 | 22-1-1 (4.71 / 1.00) | 20-4-0 (3.42 / 1.00) |

More seeds with learning on (32, 3000..3031): 24-4-4 (3.06 for, 1.19 against)
against 20-8-4 (2.69 / 1.47) with learning off.
