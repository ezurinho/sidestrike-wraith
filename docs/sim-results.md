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
| purple / jump shot (underside) | 3.6% | 33.2% | pending: pop-up, low speed, not a direct shot |
| gold / dodge shot (backward) | 23.2% | 72.3% | good |
| white gold shot | 20.5% | 87.7% | good |
| flip shot (red) | 21.4% | 80.0% | good |
| aerial shot | 6.4% | 64.5% | below 70: needs tighter noise in game |
| white shot (rapid reset) | 16.4% | 83.6% | good |
| ceiling shot | 17.7% | 82.7% | good (model) |
| backboard / rebound | 5.9% | 48.2% | pending: model noisy, needs real test |
| pinch shot | 15.9% | 58.2% | below 70: wall pinch is situational |
| dribble flick | 0.5% | 11.8% | pending: low speed cannot reach high goal |
| bounce shot | 10.5% | 60.0% | below 70 |
| purple catch + shot | 13.6% | 73.6% | good |
| ceiling reset catch | 13.6% | 73.6% | good (model) |
| gold catch + shot | 13.2% | 70.0% | good |
| stall reset + flip | 16.4% | 86.8% | good |
| stall chain shot | 15.9% | 88.2% | good |
| ladder stall shot | 10.5% | 76.4% | good |
| 360 stall shot | 12.3% | 75.5% | good |
| pancake kickoff follow up | 6.8% | 40.5% | pending: kickoff control play, not a shot |
| gold kickoff | 15.9% | 60.0% | below 70 |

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
