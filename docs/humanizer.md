# Humanizer (input humanization) and rank presets

## Why

Game bots are usually caught by behaviour, not by one single input:

- **Too regular timing**: the same delay on every action (bot detection looks at
  timing variance and periodic patterns).
  Sources: *You Are a Game Bot!* (NDSS 2017), HelpShift "Botting in Gaming".
- **Repeated action sequences**: the exact same move order again and again
  (self-similarity / periodic pattern analysis).
- **Inhuman precision**: every shot on the exact same pixel, no misses.
- **Input rate / remote spam**: far more inputs per second than a person.
- **Impossible values**: instant direction changes, teleports, stick outside range.

## What Sidestrike Wraith does

Toggle **Humanizer** and the **Legit Level** selector (low / normal / high):

- Stick tremor: band-limited noise (about 8 Hz, smoothed instead of white
  noise) added to the stick while it is in use, values are never the same
  twice (0.018 - 0.045 depending on level). The amplitude drops by half at
  full stick (proprioceptive damping) and decays to zero when idle. Sources:
  Vectree aim kinematics (white noise looks different from real tremor),
  SigmaDrift (tremor damped during fast movement).
- Stick smoothing: the stick moves toward the target along a short curve
  instead of snapping (0.5 per tick normal, 0.42 high, 0.6 low). A full
  reversal takes 2 ticks (about 0.07 s). Source: tateware "AI Aim Assist
  vs Traditional Aimbot 2026" (smoothing curve instead of a snap).
- Reaction hold: when the stick target jumps to a new direction (more than
  0.8), the stick stays where it was for a random 80 to 150 ms (low 60 to
  110 ms, high 100 to 180 ms) before the smoothing starts. The hold is
  right skewed like real players: mostly near the low end (80 to 111 ms
  normal) and 15% of the time an extra 0 to 38 ms, never over the max.
  Source: 0xDI/game-input-bypass humanizer.py (reaction delay layer, 80 to
  150 ms) and RawCheats humanized aimbot guide 2026 (reaction variance).
- Legit Level scales everything: low = 0.9x reaction, 0.8x fail rate, tremor
  0.018, pause every 60-120 s; normal = 1.0x / 1.0x, tremor 0.03, pause every
  28-60 s; high = 1.1x / 1.2x, tremor 0.045, pause every 14-30 s.
- Stall timing: the half roll (side flip) waits a small delay after the jump
  or the reset: low 60 ms, normal 40 ms, high 20 ms. Legit Level also caps the
  stall chain: low 1 stall, normal 2, high 3 (the stall drill still allows 5
  when Humanizer is off).
- When Humanizer is on, the Home hero line shows "HUMANIZER LOW / NORMAL /
  HIGH" in place of the keeper state.
- Reaction delay per ground jump: the rank preset value (150 - 300 ms) with
  an ex-Gaussian spread like real players: base + (-20 .. +20 ms) plus an
  exponential tail with mean 30 ms (a few slow reactions). Source: Vera
  "What If Your Inputs Could Vouch for You?" (reaction time is a
  distribution, Gaussian plus exponential tail). The brain asks
  `jumpGate(now)` before it commits a jump, so a blocked press never marks
  the jump as done.
- Flip presses in the air skip the reaction cooldown: the delay is for the
  first jump only, so the bot still flips at the ball. The stall jump uses the
  same gate, so a blocked press never starts a stall.
- Random failures: with `failRate` the bot drops the next ground jump
  (constant, never perfect).
- Real pauses: every 14 - 120 s (level) the bot stops for 0.5 - 2 s.
- Rate limits: the main loop runs at 30 Hz (20 Hz in low power mode), the stick
  only goes out when it really changes (quantized to 0.02), no remote spam.
- No teleport and no jump in place: only normal inputs through `Controls.sample`
  and the game's own `Input` remote.

## Rank presets

The preset selector picks `reaction`, `failRate`, `precision`, `mechLevel` (which
mechanics are allowed), `aggro`, `stickPower` and `stickSpeed`.

- Ranks confirmed from Esteban's Ranked 2v2 ladder screenshot:
  `Rush Legend` (1700+), `Apex III` (1560-1699), `Apex II` (1440-1559),
  `Apex I` (1320-1439), `Hyperdrive III` (1220-1319), `Hyperdrive II` (1120-1219).
  Lower tiers are not confirmed yet; `Unranked` is used for the lowest preset.
- `mechLevel`: 0 = only ground / jump, 1 = adds dash + kickoff play, 2 = adds
  stalls / gold shots, 3 = everything (white shot, 360 stall, gold kickoff).
- `reaction` ranges follow reaction-time research:
  - population simple visual reaction time ~ 200 - 250 ms
    (Woods et al. 2015, mean 231 ms; Kosinski review, ~190 ms light stimuli);
  - elite gamers ~ 150 - 200 ms (WPI paper "Game Player Response Times").
  - Unranked uses 300 ms (slow), Rush Legend uses 155 ms (elite band).
- `precision` and `failRate` are **design targets** (not measured data): they
  scale the crosshair error and the chance of a dropped jump.

| preset | reaction | failRate | precision | mechLevel | aggro |
|---|---|---|---|---|---|
| Safe | 0.30 s | 0.20 | 0.85 | 0 | 0.50 |
| Unranked | 0.30 s | 0.20 | 0.45 | 0 | 0.30 |
| Hyperdrive II | 0.24 s | 0.10 | 0.65 | 1 | 0.55 |
| Hyperdrive III | 0.22 s | 0.07 | 0.75 | 2 | 0.65 |
| Apex I | 0.19 s | 0.04 | 0.87 | 3 | 0.78 |
| Apex II | 0.18 s | 0.03 | 0.90 | 3 | 0.82 |
| Apex III | 0.17 s | 0.025 | 0.93 | 3 | 0.86 |
| Rush Legend | 0.155 s | 0.01 | 1.0 | 3 | 1.0 |

## Sources

- Woods et al. 2015, *Factors influencing the latency of simple reaction time*:
  https://pmc.ncbi.nlm.nih.gov/articles/PMC4374455/
- Kosinski, *A Literature Review on Reaction Time*:
  https://facultypsy.hope.edu/psychlabs/exp/reactiontime/docs/RT_Literature_Review.pdf
- Claypool et al., *Game Player Response Times*:
  http://web.cs.wpi.edu/~claypool/papers/reaction-time/paper.pdf
- ReactionBench gamer data: https://reactionbench.com/gamer-reaction-times
- *You Are a Game Bot!* (NDSS 2017):
  https://www.ndss-symposium.org/wp-content/uploads/2017/09/you-are-game-bot-uncovering-game-bots-mmorpgs-via-self-similarity-wild.pdf
- HelpShift, *Botting in Gaming*: https://www.helpshift.com/glossary/what-is-botting-in-gaming/
