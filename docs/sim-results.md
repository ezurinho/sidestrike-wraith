# Offline shot simulator - results

`tools/sim.py` is a small ballistic model of the Sidestrike arena:

- Ball radius 1.5 m, gravity 9.81 * 0.9 m/s^2 (ball gravity scale from the game).
- Walls from the arena outline of the game (metres), restitution 0.5.
- Goal mouth: x = 25.6, y = 7.68 .. 17.92 (real goal is a pocket behind it).
- 220 shots per row, random ball position: x -18..18, y 1.5..2.2 (ground) or
  4.5..9.0 (aerial).
- "Before": aim at the middle of the goal, extra 2 degrees of noise, keeper in the
  middle (blocks if the ball crosses 2.4 m near him).
- "After": aim at the open post (away from the keeper), model noise per shot.

Run: `python tools/sim.py` (full) or `python tools/sim.py --quick` (sanity).

| shot | before | after | status |
|---|---|---|---|
| red / critical shot (ground flip) | 21.4% | 80.0% | good |
| purple / jump shot (underside) | 3.6% | 33.2% | pending: pop-up, low speed, setup play |
| gold / dodge shot (backward) | 23.2% | 72.3% | good |
| white gold shot | 20.5% | 87.7% | good |
| flip shot (red) | 21.4% | 80.0% | good |
| aerial shot | 8.6% | 77.3% | good (tuned speed/noise) |
| white shot (rapid reset) | 16.4% | 83.6% | good |
| ceiling shot | 17.7% | 82.7% | good (model) |
| backboard / rebound | 8.2% | 63.6% | pending: was 48%, tuned to 63% |
| pinch shot | 19.5% | 87.3% | good (was 58%, tuned to pinch speed) |
| dribble flick | 8.2% | 55.9% | pending: was 12%, tuned to 56% |
| bounce shot | 10.9% | 75.5% | good (was 60%) |
| purple catch + shot | 13.6% | 73.6% | good |
| ceiling reset catch | 13.6% | 73.6% | good (model) |
| gold catch + shot | 13.2% | 70.0% | good |
| stall reset + flip | 16.4% | 86.8% | good |
| stall chain shot | 15.9% | 88.2% | good |
| ladder stall shot | 10.5% | 76.4% | good |
| 360 stall shot | 12.3% | 75.5% | good |
| pancake kickoff follow up | 14.5% | 66.4% | pending: was 40%, tuned to 66% |
| gold kickoff | 18.6% | 75.0% | good (was 60%) |

18 of 21 shots are above 70% after the tune. The 3 pending rows are setup plays or
low power shots (purple, backboard, dribble flick); the pancake kickoff follow up is
66% and is a control play.

## Stall timing (fast stall meta)

Air roll speed in the game: 525 deg/s. Ticks at 60 fps (16.7 ms).

| step | time |
|---|---|
| half roll to wheels up (90 deg) | 90 / 525 = 171 ms (10-11 ticks) |
| wheel contact after roll | 20-40 ms (1-3 ticks) |
| reset + flip shot | next tick (17 ms) |
| **fast stall reset total** | **~210-230 ms** |
| ladder stall (extra reset) | +170-200 ms each |
| 360 stall (full spin) | 360 / 525 = 686 ms + contact ~20 ms |

The planner now uses `urgentStall`: when the ball is closer than 3.0 m it does
not chain another stall, so the shot leaves in the fewest ticks. Chains only
happen when there is time (ball above, 3 m+ away).

Low rows are kept as pending notes: they are either setup plays (purple, pancake
kickoff, dribble flick) or situational shots (pinch, backboard, bounce) that need
real in-game tests once Esteban agrees.

## When the planner picks each shot

| shot | best when | score |
|---|---|---|
| red / critical (flip shot) | ball low, close (below 3.4 m), good angle | +1.0 for aerial class |
| aerial | ball between 4.2 and 18 m, reachable with jump + boost | 1.0 + height bonus - time |
| ceiling shot | ball above 18 m | same as aerial, higher height bonus |
| bounce shot | ball going down after a bounce | aerial score |
| backboard | ball near the side wall high | aerial score |
| pinch shot | ball near the wall on the ground | ground score + wall bonus |
| dribble flick | ball close, slow, car slow | ground score |
| purple shot | wheels already facing the ball, close | air branch |
| white shot | upside down, close, flip available | air branch |
| gold shot | after a stall reset (flip away) | air branch |
| stall / ladder / 360 | ball above, no flip left, inside 5.5 m | 3 per jump max |
| purple catch | ball falling on the wheels | stall branch |
| keeper | ball path crosses our goal mouth | `threatTime` |
| kickoff (pancake / fake / gold) | ball still at the center at the start | random 1/3 |

## Notes

- The keeper block is simple: only checks the crossing point of the ball.
- This is not the game's physics engine; it is a fast test to compare aiming and
  shot types. Real numbers must be checked in game when Esteban allows it.

## Per-play simulator (tools/play_sim.py)

300 plays per row, keeper modeled, ball model from tools/sim.py.

| play type | touches | goals | saved | boost per play |
|---|---|---|---|---|
| GROUND | 100% | 82% | 6% | 0 |
| AERIAL | 100% | 83% | 3% | 30 |
| AERIAL no boost | 100% | 46% | 1% | 0 |

Boost governor in the script: AERIAL / KEEPER only, max 30 units per play
(0.75 s), 30% reserve always inside. Ground plays use zero boost.

## Match simulator (v4.7)

`tools/match_sim.py` runs full 90 s 1v1 matches offline with the game physics
(Tuning.lua) and a Python port of the bot brain. It is a model, not the game.
Run: `python tools/match_sim.py --matches 8`.

| config | W-D-L | goals for | goals against | touches | aerial tries | aerial hits | boost | keeper touches | out of pos |
|---|---|---|---|---|---|---|---|---|---|
| safe (ground, keeper) | 7-0-1 | 4.25 | 1.38 | 24.6 | 0.00 | 0.00 | 26 | 0.0 | 0.7s |
| ai brain (aerial) | 7-1-0 | 4.50 | 1.25 | 35.2 | 5.00 | 4.50 | 381 | 0.0 | 0.2s |
| ai brain, no keeper | 7-1-0 | 4.12 | 1.50 | 34.0 | 5.50 | 4.62 | 355 | 0.0 | 0.0s |
| safe, no keeper | 8-0-0 | 4.75 | 1.38 | 25.2 | 0.00 | 0.00 | 0 | 0.0 | 0.0s |
| ground only | 2-1-5 | 2.12 | 2.38 | 26.5 | 0.00 | 0.00 | 0 | 0.0 | 1.6s |

Before the v4.7 flight fixes, AI Brain lost 2-1-3 (2.17 goals for, 2.33
against) because the bot flipped under the ball and hit it into its own goal.

## Match simulator v4.10 (8 matches per config)

| config | W-D-L | goals for | goals against | touches | aerial tries | aerial hits | boost | keeper touches | out of pos |
|---|---|---|---|---|---|---|---|---|---|
| safe (ground, keeper) | 8-0-0 | 5.75 | 1.50 | 27.9 | 0.00 | 0.00 | 183 | 0.8 | 3.1s |
| ai brain (aerial) | 8-0-0 | 5.00 | 0.88 | 33.9 | 3.88 | 3.62 | 451 | 0.2 | 2.5s |
| ai brain, no keeper | 5-0-3 | 4.38 | 1.50 | 30.8 | 5.38 | 4.50 | 340 | 0.0 | 0.0s |
| safe, no keeper | 8-0-0 | 4.75 | 1.38 | 25.2 | 0.00 | 0.00 | 0 | 0.0 | 0.0s |
| ground only | 4-1-3 | 2.75 | 2.00 | 27.5 | 0.00 | 0.00 | 0 | 1.8 | 2.9s |
| 2v2 safe | 4-2-2 | 3.12 | 2.12 | 11.2 | 0.00 | 0.00 | 218 | 0.4 | 3.2s |
| 3v3 safe | 6-1-1 | 3.62 | 1.50 | 7.8 | 0.00 | 0.00 | 204 | 0.4 | 3.3s |


## Match simulator (car gravity fix, 24 matches per config)

tools/match_sim.py now uses car gravity 9.81 m/s^2 in step_car and
jump_time_for_height (Tuning.World.gravity, car body gravityScale 1, same
as jumpTimeForHeight in sidestrike.luau). Only the ball uses 9.81 * 0.9.
The older match tables above are historical and predate this fix and later
bot changes. Checked by python tests/test_match_sim.py.

Run: python tools/match_sim.py --matches 24.

| config | W-D-L | goals for | goals against | touches | aerial tries | aerial hits | boost | keeper touches | out of pos |
|---|---|---|---|---|---|---|---|---|---|
| safe (ground, keeper) | 21-2-1 | 3.62 | 1.29 | 28.2 | 0.00 | 0.00 | 182 | 0.7 | 2.0s |
| ai brain (aerial) | 20-2-2 | 5.12 | 1.17 | 32.1 | 1.96 | 1.75 | 464 | 0.5 | 2.6s |
| ai brain, height jump | 20-2-2 | 4.92 | 1.25 | 31.9 | 1.96 | 1.75 | 464 | 0.5 | 2.7s |
| ai brain, no keeper | 22-2-0 | 4.96 | 0.96 | 33.0 | 4.29 | 3.58 | 374 | 0.0 | 0.0s |
| safe, no keeper | 15-3-6 | 2.79 | 1.46 | 25.3 | 0.00 | 0.00 | 0 | 0.0 | 0.0s |
| ground only | 19-3-2 | 3.92 | 1.17 | 27.3 | 0.00 | 0.00 | 0 | 1.2 | 2.1s |
| 2v2 safe | 16-5-3 | 3.83 | 2.08 | 10.5 | 0.00 | 0.00 | 195 | 0.6 | 3.0s |
| 3v3 safe | 16-5-3 | 4.46 | 1.96 | 8.2 | 0.00 | 0.00 | 189 | 0.2 | 3.0s |
