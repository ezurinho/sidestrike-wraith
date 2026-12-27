# Offline shot simulator - results

`tools/sim.py` is a small ballistic model of the Sidestrike arena:

- Ball radius 1.5 m, gravity 9.81 * 0.9 m/s^2 (ball gravity scale from the game).
- Walls from the arena outline of the game (metres), restitution 0.5.
- Goal mouth: x = 25.6, y = 7.68 .. 17.92 (the real goal is a pocket behind it).
- 220 shots per row, random ball position: x -18..18, y 1.5..2.2 (ground) or
  4.5..9.0 (aerial).
- "Before": aim at the middle of the goal, extra 2 degrees of noise, keeper in
  the middle (blocks if the ball crosses 2.4 m near him).
- "After": aim at the open post (away from the keeper), lower noise.

| mechanic | aim center (before) | aim open post (after) |
|---|---|---|
| ground hit (no boost) | 0.5% | 0.5% |
| ground hit + boost | 3.6% | 16.4% |
| flip shot (red) | 21.4% | 80.0% |
| aerial flip | 6.4% | 64.5% |
| gold shot | 23.2% | 72.3% |
| stall reset + flip | 16.4% | 86.8% |
| ladder stall shot | 10.5% | 76.4% |
| 360 stall shot | 12.3% | 75.5% |

Notes:

- Ground hits without a flip cannot reach the elevated goal (real goal mouth
  is 7.68 m high).
- The keeper block is simple: it only checks the crossing point of the ball.
- This is not the game's physics engine; it is a fast test to compare aiming
  and shot types. Real numbers must be checked in game when Esteban allows it.

Run:

```
python tools/sim.py
```
