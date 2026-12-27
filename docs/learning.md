# Online learning (bandit + imitation + opponent model)

## What the bot learns

1. **Bandit table** (`Stats.data.brain`, saved in the stats JSON):
   bucket = zone (defend / mid / attack) + ball height (ground / high) +
   distance (near / far) + rival near (R / N). Actions: `ground`, `aerial`.
   Outcome reward: 1.0 for a goal + 0.5 for a touch, 0 for a miss.
   Choice is epsilon-greedy (15% explore) with an incremental average
   `(s + 0.5) / (n + 1)` (UCB-like prior).
2. **Opponent model** (`Stats.data.opp[userId]`): goals and whether the goal came
   from a high ball (aerial) or a low ball; used to label the rival in the panel.
3. **Imitation hooks**: goals from rivals are saved with the ball height, so the
   same bucket gets a higher weight for the matching action.

## Offline training

`tools/train_bandit.py [plays]` runs GROUND vs AERIAL plays in the ball simulator
(tools/sim.py) and writes `trained/policy.json`. The script loads it at start when
the local brain is empty.

Result of `python tools/train_bandit.py 400`: 24 buckets; AERIAL and GROUND both
around 83% goals on the open post, so the bandit learns to keep aerial only when
the ball is high and the rival is not near.

## Reset

`RESET` in the stats panel (or `Stats.reset()` in the console) clears brain + stats.
