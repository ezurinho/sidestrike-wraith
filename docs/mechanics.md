# Sidestrike Soccer mechanics (notes)

Simple notes from RLSideSwipe / Sidestrike guides. Sources at the end.

## Shots

- **Red shot (power shot)**: front flip into the ball. The most used shot.
  In Sidestrike Wraith: `AERIAL` flip and `FLIP SHOT` (jump + flip into the ball).
- **Purple shot (underside shot)**: wheels face the ball, then jump with no stick.
  The ball pops up and the car falls back. Good to defend / recover.
- **Gold shot (backward shot)**: flip away from the ball and hit it with the back.
  Pops the ball over a rival and keeps you in place.
- **White shot**: flip into the ball midair while upside down. Faster and stronger.

## Flip reset / stall

- **Flip reset**: touch the ball with all four wheels in the air. It gives the flip back.
- **Stall reset**: line up the center of the car with the center of the ball, jump
  (twice if from the ground), half roll so the underside faces the ball, wait
  for the wheels hit (white flash), half roll again and jump to chain.
- **Half roll**: the default Roll button is the side flip (`sflip`): 180 deg
  at 2100 deg/s, applied in the same tick (`sideFlipInstant`). The held air
  roll (`roll` / `rroll`) is slower: 525 deg/s, 343 ms for 180 deg.
- **Stall chain**: do stall after stall. Hold jump ~0.2 s so the ball travels
  further and the car reaches it again. If the car goes off center, feather
  boost to realign before the next stall. Use it to carry the ball forward
  without boost and finish with a gold shot (flip away) or a purple shot
  (neutral jump, underside to the ball).
- **Ladder stall / 360 stall**: chains in a row (up / around the ball).
  They need fast and clean half roll taps.
- In Sidestrike Wraith: `STALL` (jump + side flip to face the wheels to the
  ball), `RESET` (wait for the wheel touch), `LADDER STALL` (chain after a
  reset: half roll back up, jump + side flip again), `360 STALL` (chain 2+),
  `GOLD SHOT` / `PURPLE SHOT` after a stall when the ball is close and lined
  up with the goal. Chain limit: 3 in a match, 5 in the stall drill, and
  less with Humanizer (low 1, normal 2, high 3).

## Movement

- **Speed flip / dash**: jump then flip forward to move faster. Used to recover
  and to reach the ball first.
  In Sidestrike Wraith: `DASH`.
- **Double jump**: second jump in the air gives extra height and reach.
- **Air roll**: `Controls.sample` field 6 / 7 (`roll` / `rroll`) is the held air
  roll (525 deg/s). Field 8 (`sflip`) is the side flip (2100 deg/s, instant),
  the default Roll button. The bot uses `sflip` for the stall half roll.
- **Wall and ceiling**: the walls curve up; a car can ride them and jump from them.
  The ceiling can be used with jump taps. Not automated yet.

## Kickoff

- **Pancake**: jump and land the wheels on the ball, keep it there.
- **Fake**: drive to the ball and turn back, let the rival hit it into you.
- In Sidestrike Wraith: it drives and hits the ball toward the open post, then
  follows the rebound with `SETUP` and an aerial hit.

## Keeper and defense

- Do not sit deep in the goal forever. Shadow the ball and clear it.
- Clear with a gold shot when you want to stay back.
- Do not jump at where the ball is now; aim at where the ball will be.
- In Sidestrike Wraith: `KEEPER` uses the predicted ball path (game physics) to
  pick an intercept point before the goal line, and the plan value `threat`
  goes up when the ball will cross our goal mouth.

## Boost

- Boost regens fast on the ground and in the air after a short delay.
- Save boost for the shot and for the dash; do not burn it for nothing.

## Sources

- Flip Reset wiki: https://rlsideswipe.fandom.com/wiki/Flip_Reset
- Turbo stall chain (Aoeah): https://www.aoeah.com/news/964--rocket-league-sideswipe-turbo-stall-chain--tips-training-routines--how-to-stall-chains
- Sideways stall chain (mtmmo): https://www.mtmmo.com/news/1083--rocket-league-sideswipe-sideways-stall-chain-guide-best-tips-steps--training-routines-to-do
- Sidestrike Soccer updates (Nov 20 and Nov 30 2026): https://sidestrike-soccer.wiki/updates
- Purple Shot wiki: https://rlsideswipe.fandom.com/wiki/Purple_Shot
- Stall guide (Aoeah): https://www.aoeah.com/news/833--rocket-league-sideswipe-stall-guide--how-to-stall-in-sideswipe-touch--controller
- Kickoff guide (Aoeah): https://www.aoeah.com/news/729--rocket-league-sideswipe-kickoff-guide--top-3-best-kickoffs-in-rl-sideswipe
- Defense guide (Aoeah): https://www.aoeah.com/news/779--rocket-league-sideswipe-defense-guide--best-defending-tips-and-tricks-in-rl-sideswipe
- Shot types: https://gamerjournalist.com/rocket-league-sideswipe-shot-types-red-purple-gold-guide/
- Ceiling shot: https://learnrl.com/mechanics/ceiling-shot

## More mechanics (from guides)

- **Turtling**: jump, half air roll, then hold jump. The car stays upside down and
  falls slower. Used to stall in the air and to face the wheels to the ball.
  In Sidestrike Wraith: the `STALL` action rolls to wheels-up and holds position.
- **Purple flick**: ball on the roof, jump, half air roll, then purple shot (jump with
  no stick). It flicks the ball up and beats a close defender.
- **Killipop**: purple flick followed by a fast aerial. Sneaky attack.
- **Ceiling stall / pinch**: drive up the wall to the ceiling; tap jump to stay
  on the ceiling and wait for the ball. A ceiling pinch hits the ball with the side
  of the car while driving on the ceiling. Not automated yet.
- **Handcams**: fast 360 air rolls around the ball to line up a shot or a stall.
- **Maktuf reset**: manual flick to get a reset. The wiki says it is a slower
  stall and only used for freestyling, so it is not automated.
- **Shadow defense**: follow the attacker on the same speed instead of sitting deep
  in the goal; block the shot path and clear.
- **Purple bounce**: same as purple shot but on the ground, it pops the ball up.
- **Kickoff pancake / fake**: jump on the ball and stay over it (pancake), or drive
  to the ball and turn back (fake) so the rival hits it into you.

## Shot catalog (coverage)

| shot | how | in Sidestrike Wraith |
|---|---|---|
| red / critical shot | front flip into the ball | `FLIP SHOT` |
| purple / jump shot | wheels face the ball, neutral jump | `PURPLE SHOT` |
| gold / dodge shot | flip away from the ball | `GOLD SHOT` |
| white gold shot | white shot (rapid reset) then gold | `WHITE SHOT` then `GOLD SHOT` |
| white shot (rapid reset) | flip into ball upside down, get reset | `WHITE SHOT` |
| aerial shot | jump, boost, flip into the ball | `AERIAL` |
| ceiling shot | play the ball high near the ceiling | `CEILING SHOT` (named when ball y >= 18) |
| backboard / rebound | hit the side wall and follow the rebound | `BACKBOARD` |
| pinch shot | hit the ball against the wall | `PINCH SHOT` |
| dribble flick | push the ball and flick it | `DRIBBLE FLICK` |
| bounce shot | hit the ball after it bounces | `BOUNCE SHOT` |
| purple catch | catch the falling ball on the wheels | `PURPLE CATCH` |
| ceiling reset catch | stall near the ceiling | part of `STALL`/`LADDER STALL` (not a full ceiling ride) |
| gold catch | catch and flip away | `GOLD SHOT` after reset |
| stall reset | jump, side flip (half roll), wheels hit, flip back | `STALL` + `RESET` |
| stall chain | more stalls in a row | `LADDER STALL` (max 3, 5 in the stall drill) |
| 360 stall | spin while stalling | `360 STALL` (chain 2+) |
| stall to gold | stall, then flip away from the ball | `GOLD SHOT` after a stall |
| stall to purple | stall, then neutral jump | `PURPLE SHOT` after a stall |
| pancake kickoff | jump and stay over the ball | `PANCAKE KICKOFF` |
| fake kickoff | drive in and back off | `FAKE KICKOFF` |
| gold kickoff | jump and flip away at kickoff | `GOLD KICKOFF` |

Status: all names are in the planner and shown in the panel. Ceiling ride, pinch and
ceiling reset catch are simplified versions: the engine physics is used, but they
are not validated in a live match yet (see docs/sim-results.md).

## Pinches (details)

- **Wall pinch**: push the ball against the side wall with the car so it squeezes
  out fast (Kuxir pinch style). In Sidestrike Wraith: `WALL PINCH` drives at the
  ball from the field side when the ball is near x = +-21 m on the ground.
- **Ceiling pinch**: hit the ball while it touches the ceiling. Named
  `CEILING PINCH` when the ball is above y = 22 m.
- **Ground pinch**: come down over the ball as it touches the floor and flip.
  Named `GROUND PINCH` when the ball is below the car inside 3.3 m.

## Fast stall timing

- Held air roll: 525 deg/s -> 180 deg = 343 ms. Side flip (`sflip`): 2100 deg/s
  -> 180 deg = 86 ms, and `sideFlipInstant` applies it in the same tick.
- Jump hold: `jumpForceTime` 0.25 s; the bot holds ~0.22 s (the "A ~0.2 s" in
  the trainer). Ideal stall: hold jump ~0.2 s, then LT (side flip), wheels
  touch -> reset. Fast stall reset total ~ 210-230 ms.
- The trainer measures the time from the last stall input (jump or side flip)
  to the reset: 150-320 ms = PERFECT, under 150 ms = TOO FAST, over 320 ms =
  TOO SLOW, and |ball x - car x| > 1 m = OFF CENTER.
- If the ball is closer than 3 m the planner skips the extra chain and flips now.
- Sidestrike Soccer updates: Nov 20 2026 (flips no longer bounce cars upward
  when they hit the floor, wall, nose or roof) and Nov 30 2026 (faster and
  more accurate stalls, Roll button, optional combined Jump and Boost).

## Boost rules (v4.6)

- Boost tank: 30 units. It refills on the ground at 30 per second and does not
  refill in the air. One boost tick costs 40 * (1/30) = 1.33 units, so a full
  tank is about 0.75 s of boost.
- Reserve: the bot never boosts below 30% (30 units) of the game boost meter.
- Only in the air: `AERIAL` and `KEEPER` states. Ground attack never boosts.
- Alignment: in the air the bot boosts only when the closing speed toward the
  ball is under 14 m/s (it is not already flying at the ball fast).
- Keeper: may boost to get back to the goal.

## Jump gate (v4.6)

- `jumpT` is reset to -99 when the car is on the ground for 0.45 s, so the bot
  can jump again (before 4.6 it could only jump once).
- With Humanizer on, a ground jump passes `jumpGate(now)` first: reaction
  delay + random miss. A blocked press never sets `jumpT`.
- Flip presses in the air skip the reaction cooldown.

## Flight and flip alignment (v4.7)

- The hit impulse goes along the line from the car center to the ball center
  (Vehicle.actionShot; Tuning.lua `dodgeShotForceMinScaler = 20`,
  `jumpShotForceMinScaler = 15`). A touch from the front of the ball sends it
  back toward your own goal, and a flip from under the ball sends it straight
  up.
- Rule: the bot only flips when the contact normal points at the goal
  (`nAlign = dot(normal, ball -> goal) > 0.85`). Otherwise it steers around
  the ball to a point 2.4 m behind it (`steerBehind`) instead of flying
  through it.
- Boost in the air only when aligned (`nAlign > 0.5`) or far from the ball
  (`d > 5`).
- Ground flip shot: jumps at 2.8 m (was 3.4 m) and only when behind the ball
  (`align > 0.5`), so the flip hits the ball forward, not up.
- Chase fallback: when the ball is on the ground and the bot is in front of it
  (`align < 0.2`) it goes around the ball.

## Jump height and keeper block (v4.7)

- Tuning.lua: gravity -9.81, jumpImpulseScale 4, jumpForceScale 24,
  jumpForceTime 0.25, boostForceScale 21.5, boostBurnRate 40, maxBoostFuel 100.
- A held jump without boost reaches about 5.2 m (car center); with boost about
  10.2 m. The goal mouth is 7.68 - 17.92 m, so the top of the goal is out of
  reach from the ground.
- Keeper block: when the predicted ball path crosses our goal mouth, the bot
  stands 2.5 m in front of the goal line at the crossing point (x fixed, y
  clamped to 0.9 - 10.5 m). It jumps with boost only when the crossing height
  is reachable and the time to the crossing matches `jumpTimeForHeight(y)`
  (solved from the jump + boost equations). It never jumps at unreachable high
  balls (that used to hit the ball up into the goal).

## Offline match simulator (v4.7)

`tools/match_sim.py` runs 90 s 1v1 matches at 30 Hz with 2 physics substeps.
It uses the same gravity, jump, boost, ball caps and arena walls as the game
(Tuning.lua and ArenaProfile), a Python port of `decide()` and a simple rival
chaser. It is a model, not the game: use it to compare settings, not as proof
of live results.

Results with 8 matches per config (seed 1000 + match number):

| config | W-D-L | goals for | goals against | touches | aerial tries | aerial hits | boost | keeper touches | out of pos |
|---|---|---|---|---|---|---|---|---|---|
| safe (ground, keeper) | 7-0-1 | 4.25 | 1.38 | 24.6 | 0.00 | 0.00 | 26 | 0.0 | 0.7s |
| ai brain (aerial) | 7-1-0 | 4.50 | 1.25 | 35.2 | 5.00 | 4.50 | 381 | 0.0 | 0.2s |
| ai brain, no keeper | 7-1-0 | 4.12 | 1.50 | 34.0 | 5.50 | 4.62 | 355 | 0.0 | 0.0s |
| safe, no keeper | 8-0-0 | 4.75 | 1.38 | 25.2 | 0.00 | 0.00 | 0 | 0.0 | 0.0s |
| ground only | 2-1-5 | 2.12 | 2.38 | 26.5 | 0.00 | 0.00 | 0 | 0.0 | 1.6s |

What the simulator showed (before -> after the v4.7 fixes):

- AI Brain with aerials lost 2-1-3 (2.17 goals for, 2.33 against) because the
  bot flipped under the ball and hit it into its own goal. After the flip
  alignment and `steerBehind` fixes it wins 7-1-0 (4.50 for, 1.25 against).
- The ground flip shot cut goals from 4.17 to 2.33 when it jumped at 3.4 m.
  With the 2.8 m jump and `align > 0.5` gate it is close to the safe ground
  play again.
- The keeper block never touched the ball in the simulator: the normal chase
  reaches the ball before it becomes a goal threat. It still helps the AI
  Brain config (1.25 vs 1.50 goals against without keeper).

## Defense: clear direction (v4.9)

- Near-goal zone: if the ball is within 7 m of our goal line and below 12 m,
  the bot plays keeper even when the predicted path is not heading in yet.
- In the air while defending the bot pushes the ball away from our goal:
  direction u = (ball - own goal center) / len. It steers behind the ball on
  the goal side (`steerBehind` with u) and only flips when the contact normal
  points along u (nAlign > 0.85). Before it flew at the ball and a flip sent
  the ball into our own goal.
- Sim (8 matches per config, tools/match_sim.py): safe 8-0-0 (5.75 for, 1.50
  against, 0.8 keeper touches), ai brain 7-1-0 (3.88 for, 1.12 against),
  ground only 4-1-3 (2.75 / 2.00). The keeper block now touches the ball
  (0.8 - 1.8 per match; before 0).

## 2v2 in the match simulator (v4.9)

`tools/match_sim.py` now runs 2v2 too (`team_size: 2` in a config): a teammate
uses the same brain and a second rival chases. The support rotation is the
same rule as the game: if a teammate is closer to the ball by more than the
margin `4.5 - 2.5 * aggro`, the bot goes to a home spot behind the ball
(x = ball - 7 toward our side, y = 2) and shows SUPPORT.

16 matches per config:

| config | W-D-L | goals for | goals against | touches |
|---|---|---|---|---|
| 2v2 support on | 11-3-2 | 3.75 | 1.62 | 11.0 |
| 2v2 support off | 11-3-2 | 4.31 | 1.69 | 9.6 |
| 2v2 brain on | 6-1-1 | 4.38 | 1.38 | 17.6 |
| 2v2 brain off | 6-2-0 | 4.88 | 1.25 | 16.2 |

Rotation costs a little scoring in this model (the bot leaves the ball) and
saves a little defense; the late-join rule stays on because in 3v3 and 2v2 the
game needs the cover, but it is tuned to keep the bot near the play.

Keeper sweep (8 matches per row, AI Brain):

| setting | W-D-L | goals for | goals against | keeper touches |
|---|---|---|---|---|
| near_goal 0 (off) | 7-0-1 | 4.00 | 1.25 | 0.0 |
| near_goal 4 | 6-2-0 | 3.38 | 1.00 | 0.2 |
| near_goal 7 (default) | 7-1-0 | 3.88 | 1.12 | 0.0 |
| near_goal 10 | 6-2-0 | 3.50 | 1.38 | 0.4 |
| block_depth 1.5 | 6-1-1 | 3.88 | 1.62 | 0.6 |
| block_depth 2.5 (default) | 7-1-0 | 3.88 | 1.12 | 0.0 |
| block_depth 3.5 | 4-2-2 | 3.12 | 1.25 | 0.5 |

The defaults (7 m, 2.5 m) hold up: no other value was clearly better in this
model.

## Aerial attack sweep (v4.10)

24 matches per row, AI Brain + mechanics 3 + keeper:

| jump_bp | W-D-L | goals for | goals against | aerial tries | aerial hits |
|---|---|---|---|---|---|
| 7.2 (before) | 16-5-3 | 3.42 | 1.29 | 3.88 | 3.50 |
| 9.0 (now) | 18-4-2 | 3.92 | 0.79 | 3.92 | 3.71 |
| 11.0 | 18-4-2 | 3.92 | 0.79 | 3.92 | 3.71 |

8-match sweep (AI Brain): jump_t 0.5 -> 15-1-0 with almost no aerials (it only
jumps when the ball is very close in time), jump_t 0.9 -> 3.62 / 1.50;
closing 8 -> fewer aerials (2.75 tries), closing 20 -> more tries but fewer
hits; flip_bp 2.2 -> too many flips (11 tries, 3.12 / 1.50); flip_align 0.92
-> 2.38 / 1.38 (too strict). Defaults kept: jump_t 0.72, closing 14,
flip_bp 2.8, flip_align 0.85.

The simulator now runs 1v1, 2v2 and 3v3 (team_size in the config).

## Kickoffs (v4.10)

The match simulator now plays the kickoff strategies too (kick_strat in the
config: SIMPLE, FAKE, GOLD, PANCAKE). 16 matches per strategy, AI Brain:

| kickoff | W-D-L | goals for | goals against |
|---|---|---|---|
| SIMPLE (drive and hit) | 14-0-2 | 4.50 | 0.94 |
| FAKE (drive in, back off) | 13-3-0 | 4.69 | 0.94 |
| GOLD (jump, flip away) | 12-4-0 | 3.44 | 0.94 |
| PANCAKE (jump on the ball) | 5-0-11 | 2.62 | 4.19 |

Pancake loses the kickoff in the model (the bot is in the air when the rival
hits the ball), so the bot no longer picks it: with mechanics on it picks FAKE
(55%) or GOLD (45%).

## Kickoff sweep (v4.11)

16 matches per row, AI Brain:

| setting | W-D-L | goals for | goals against |
|---|---|---|---|
| GOLD gold_bp 2.4 (now) | 14-0-2 | 4.50 | 0.94 |
| GOLD gold_bp 3.2 (before) | 12-4-0 | 3.44 | 0.94 |
| GOLD gold_bp 4.0 | 7-4-5 | 1.81 | 1.25 |
| FAKE fake_d 3.4 | 12-3-1 | 3.38 | 0.94 |
| FAKE fake_d 4.6 (kept) | 13-3-0 | 4.69 | 0.94 |
| FAKE fake_d 6.0 | 13-0-3 | 3.31 | 1.31 |
| FAKE fake_t 0.3 | 8-3-5 | 3.19 | 1.31 |
| FAKE fake_t 0.5 (kept) | 13-3-0 | 4.69 | 0.94 |
| FAKE fake_t 0.8 | 14-1-1 | 5.94 | 1.31 |

gold_time (0.4 / 0.6 / 0.9) does not change the result.

## Team defense (v4.11)

One keeper rule tested: in 2v2 and 3v3 only the teammate closest to our goal
plays the keeper block. 16 matches per config:

| config | W-D-L | goals for | goals against |
|---|---|---|---|
| 3v3 default | 14-1-1 | 4.38 | 1.69 |
| 3v3 one keeper | 13-1-2 | 4.12 | 2.00 |
| 2v2 default | 11-3-2 | 3.75 | 1.62 |
| 2v2 one keeper | 9-3-4 | 2.81 | 1.94 |

Not adopted: in this model two defenders near the ball stop more shots than
one.

## Support margin sweep (v4.12)

2v2, 16 matches per row (support margin = how much closer a teammate must be
to take the ball):

| margin | W-D-L | goals for | goals against |
|---|---|---|---|
| 0.0 | 12-2-2 | 4.25 | 1.88 |
| 2.0 | 11-3-2 | 3.75 | 1.62 |
| 3.25 (aggro 0.5) | 13-1-2 | 4.75 | 2.19 |
| 5.0 | 12-3-1 | 4.69 | 2.06 |

All close; the aggro based margin stays.

## Ground game sweep (v4.14)

Ground plan offset (how far behind the ball the bot aims before the hit),
16 matches per row.

| ground_off | safe W-D-L | safe goals | AI Brain W-D-L | AI Brain goals |
|---|---|---|---|---|
| 1.9 | 15-0-1 | 3.69 / 0.94 | 14-1-1 | 4.56 / 1.06 |
| 2.35 (kept) | 15-0-1 | 4.69 / 1.25 | 14-0-2 | 4.50 / 0.94 |
| 2.8 | 11-2-3 | 3.38 / 1.75 | 12-4-0 | 3.50 / 0.88 |

2.35 stays the default: 1.9 scores less in safe and 2.8 loses the ball.

## Spacing sweep (v4.15)

2v2, 16 matches per row first, then 24 for the top two:

| support_x | 16-match W-D-L | goals | 24-match W-D-L | goals |
|---|---|---|---|---|
| 4.0 (now) | 11-1-4 | 4.25 / 1.44 | 18-2-4 | 4.17 / 1.50 |
| 7.0 (before) | 11-3-2 | 3.75 / 1.62 | 17-4-3 | 4.04 / 1.75 |
| 10.0 | 12-1-3 | 3.75 / 1.75 | - | - |

The support spot is closer to the ball now (4 m behind it instead of 7 m):
the bot covers the middle earlier without leaving the play.

## Aerial defense sweep (v4.15)

Keeper jump margin (how early the keeper may jump), AI Brain, 16 matches:

| keep_margin | W-D-L | goals for | goals against | keeper touches |
|---|---|---|---|---|
| 0.0 | 14-0-2 | 4.69 | 0.94 | 0.50 |
| 0.05 (kept) | 14-0-2 | 4.50 | 0.94 | 0.50 |
| 0.15 | 13-1-2 | 4.38 | 0.88 | 0.50 |

No clear change; the margin stays at 0.05 s.

## Mirror self-play (v4.16)

`selfplay: True` makes the rival use the same brain (same keeper block,
aerials, boost governor and kickoff). 12 matches:

| config | W-D-L | goals for | goals against |
|---|---|---|---|
| AI Brain mirror | 7-3-2 | 2.08 | 1.25 |
| safe mirror | 4-3-5 | 0.75 | 0.92 |
| AI Brain vs simple chaser | 11-0-1 | 4.75 | 0.75 |

In the mirror the bot is about even (20-17 goals over 12 matches), so the
brain holds up against itself and the defense is not the weak side. Mirror
matches are low scoring (0.75 - 2 goals per match): the keeper block and the
near-goal zone cut most shots.

## Mechanics audit (v4.16)

What the planner really does today:

| mechanic | state |
|---|---|
| ground hit to the open post | real (plan search, offset 2.35 m behind the ball) |
| aerial hit (jump, boost, flip aligned) | real (plan search + align gate) |
| keeper block + clear | real (near-goal zone 7 m, block 2.5 m, timed jump) |
| air clear while defending | real (clear direction from the goal, steer behind) |
| stall / flip reset chain, 360 stall | real (mech level 2+, air roll) |
| wall pinch | real (branch near |x| > 21 on the ground) |
| flip shot | real (bp < 2.8, align > 0.5, mech level 1+) |
| dash / speed flip | real (mech level 1+, d > 9.5) |
| kickoff fake / gold | real (fake 55%, gold 45%, mech level 1+) |
| support rotation, shadow defense | real |
| bounce shot | real branch: ground point right after a bounce (bonus 0, the normal score decides) |
| ceiling shot | real branch: aerial plan with the ball at 8 m or higher |
| backboard | real branch: aerial plan with the ball at the wall (|x| > 22) |
| dribble flick | real branch: jump-flip at 2.8 - 3.6 m, car slow, rival near the ball |
| purple shot | real only when the car is upside down (me us -1) |
| fast fall | real (Lua): stick down when the ball is 3 m below and far |
| purple bounce | real (Lua): jump with no stick when the ball is right above |
| ceiling ride, wall ride | not automated |

So the planner uses every shot that needs a different decision, and the
labels that only change the name are listed above.

## Label mechanics turned into branches (v4.17)

Sim measurements (16 matches, AI Brain):

| change | W-D-L | goals for | goals against |
|---|---|---|---|
| bounce bonus 0.25 | 13-2-1 | 4.00 | 0.88 |
| no bounce bonus (kept) | 14-1-1 | 4.50 | 0.81 |
| aerial reach cap 10.5 m | 13-2-1 | 4.00 | 0.88 |
| no cap / cap 30 (kept) | 15-0-1 | 4.38 | 0.75 |
| dribble flick without gates | 0-2-10 | 1.67 | 5.67 |
| dribble flick with gates (kept) | 13-2-1 | 4.00 | 0.88 |
| dribble flick off | 13-2-1 | 4.00 | 0.88 |

So the branches exist and are reachable, but in this model the bounce bonus
and the reach cap hurt and the gated flick almost never fires. They stay as
branches with safe defaults.

## Rival styles (v4.18)

`rival_style` in the match simulator: chaser (default), aerial (jumps for
high balls 85% of the time) and keeper (stays in front of its goal, blocks
and only leaves it when the ball is close). 12 matches per row:

| rival | bot | W-D-L | goals for | goals against |
|---|---|---|---|---|
| chaser | AI Brain | 12-0-0 | 5.58 | 0.58 |
| chaser | safe | 12-0-0 | 5.08 | 1.33 |
| aerial | AI Brain | 9-3-0 | 3.67 | 0.92 |
| aerial | safe | 11-0-1 | 5.50 | 0.92 |
| keeper | AI Brain | 11-1-0 | 2.33 | 0.25 |
| keeper | safe | 10-2-0 | 1.67 | 0.00 |

The aerial rival is the hardest (more draws) and the keeper rival cuts the
score (2.33 goals per match against it), but the bot still wins most games.
Aim At Post against the keeper rival: 2.50 goals for and 0.50 against (2.33 /
0.25 without), so it is about even in this model.

## Aerial rival diagnosis (v4.18)

24 matches per row, AI Brain, rival styles:

| rival | reach cap | W-D-L | goals for | goals against |
|---|---|---|---|---|
| chaser | 30 m | 20-3-1 | 4.50 | 0.79 |
| chaser | 10.5 m | 20-2-2 | 3.88 | 0.75 |
| aerial | 30 m | 21-3-0 | 3.96 | 1.12 |
| aerial | 10.5 m | 20-4-0 | 3.92 | 1.04 |

The aerial rival is only a little harder than the chaser (more draws, +0.3
goals against). The goals against it come from the bot flying high for an
aerial and landing late, and from the keeper being away from the goal when
the rival heads the ball.

Tried against the aerial rival (16 matches): keeper jump boost gate 0 / 10 /
30 -> same result (13-3-0); longer look-ahead only for the threat (2 s instead
of 1.3 s) -> 9-3-0 (3.50 / 1.00) vs 9-3-0 (3.67 / 0.92), no change; aerial
reach cap 10.5 m -> see above, no change. Nothing moved the numbers, so the
planner keeps its defaults.

## Fast fall and purple bounce (v4.23)

- Fast fall: Vehicle.lua fires a "fastfall" event when the stick points down
  (within 17.5 degrees) and the car falls faster than 450 UU/s (4.5 m/s); the
  event has a 0.4 s buffer. The bot sets the stick straight down in the air
  when the ball is 3 m below the car, the car is falling and the ball is 4 m+
  away (so it does not cancel a flip), and labels it FAST FALL.
- Purple bounce: with the ball right above the car (inside 1.6 m, 1.4 - 4.5 m
  up) the bot jumps with no stick, which pops the ball up. Needs AI Brain and
  mechanics level 1.
- The match simulator does not model these two branches yet; they are only
  in the Lua brain.

## Team modes with AI Brain (v4.30)

12 matches per row, AI Brain + mechanics 3 + keeper:

| mode | support | W-D-L | goals for | goals against |
|---|---|---|---|---|
| 2v2 | on | 12-0-0 | 5.50 | 0.92 |
| 2v2 | off | 8-3-1 | 3.33 | 1.50 |
| 3v3 | on | 8-2-2 | 3.17 | 1.50 |
| 3v3 | off | 9-1-2 | 4.42 | 2.58 |

With the brain the rotation clearly pays: fewer goals against in both modes
(2v2 -0.58, 3v3 -1.08 per match) for a little less scoring.

## Shot Trainer and Session Summary (v4.33)

- Shot Trainer: one shot at a time from the 16-shot catalog. The trainer
  forces mechanics level 3, turns off the keeper and auto queue, and adds
  the shot branches: purple / white shot (half roll upside down with the
  side flip, then neutral jump or flip), gold shot (flip away), flip shot at
  3.2 m, dash at 6 m, dribble flick without a rival nearby, bounce shot
  bonus, aerial / ceiling / backboard bonus, and kickoff strategy forced for
  gold / fake kickoff. Stall chain and stall to gold / purple use the stall
  branch.
- Progress: attempts are counted when the shot action fires; a hit is a
  ball touch (or a reset for STALL CHAIN) within 1.5 s, or a goal. Hits,
  attempts and best streak are saved per shot in Stats.data.shots.
- Session Summary: stalls, best chain, goals, saves and shots used per shot
  are counted during the session. On stop the script saves
  Stats.data.lastSession, increments Stats.data.sessions and prints one
  SESSION line. ABOUT shows the last session card.
- Coach: the match report adds shots used and two tips (try the Shot Trainer
  when many shots and no goals; shots are landing when goals come from
  shots). The shot trainer shows its own coach line.

## Warmup routine and Rank Goal (v4.34)

- Warmup Routine: 2:30 in three phases: free play (45 s), catalog shots
  (60 s, 4 shots x 15 s: FLIP SHOT, PURPLE SHOT, GOLD SHOT, AERIAL) and
  stall chain (45 s). During the warmup the bot plays with the full brain
  (mechanics 3, no keeper, no auto queue) and the phases control the shot
  trainer / stall drill. The countdown pauses outside a match (lobby,
  results). At the end the summary (time, shots hit / attempts, goals,
  stalls, best chain) is shown, printed and saved in Stats.data.lastWarmup.
- Rank Goal: the game profile exposes the ranked entry (label, mmr, games,
  placed) in ClientState.profile.ranked[size] (or "m" for mutators). The
  goal is one of the ladder names (Hyperdrive II up to Rush Legend). Progress
  is tiers climbed from the start rank to the goal, or MMR current / goal
  when the goal MMR is known from rank history (entries now store mmr). The
  goal, start rank and start MMR are saved in Stats.data.rankGoal.

## Multi-user, real FPS and ping, UI redesign (v4.35)

- Multi-user: the local player is read from Players.LocalPlayer (DisplayName
  or Name). Stats are saved per player in sidestrike-wraith-stats-<UserId>.json;
  an old single file is moved to the first player that loads it.
- FPS: RenderStepped counts frames every second; the average is state.fps and
  the worst of the last 5 seconds is state.fpsMin.
- Ping: Stats.Network.ServerStatsItem["Data Ping"]:GetValue() (the game's own
  network stat), with ClientState.netRtt as fallback.
- Rank name: the game rank label, then LocData.rankLabel({games, mmr,
  placed}), then the MMR thresholds (1120 Hyperdrive II, 1220 Hyperdrive III,
  1320 Apex I, 1440 Apex II, 1560 Apex III, 1700 Rush Legend). Placement
  labels like "3/5" are ignored.
- UI: "Night Signal" palette: deep navy glass, lime accent, cyan secondary,
  mint / gold / coral states, lime hero with dark text, GothamBlack titles
  with fallback, line strokes, sidebar indicator bar.

## Volleyball net, aerial jump timing and arena bounds (v4.47)

- Volleyball net (ArenaProfile.lua ModeData.volleyball): a ball-only
  forcefield box at x = 0 from 0.525 m to 8.225 m (corners -110..660 UU
  lifted by 1.625 m). Ball radius 150 UU = 1.5 m, so the ball center must
  cross above 9.725 m. The net spline (StaticLevel) runs 1.625..4.925 m,
  so cars drive under it. The goal is the floor on the other side
  (score = "touch", touches within BR): team 2 floor x 5.624..20.969 m,
  team 1 floor x -20.79..-6.05 m, y -3.4..0.21 m.
- Bot: volleyClearY = 8.225 + 1.5 + 0.25 = 9.975 m. volleyLob scans hit
  angles 30..85 deg at 16 m/s and picks the one that crosses x = 0 above
  clearY and lands inside the opponent's floor box (fallback 1.0, 15.5).
  volleyCrosses checks the predicted path (the prediction world uses the
  same arena, so a low ball bounces off the net wall and never crosses).
  From the own side the bot aims the lob (NET POP); on their side it aims
  at their floor (SPIKE); if the ball is already going over, LET IT GO.
  The keeper block is off in volleyball so the lob plan saves the ball.
- Aerial jump timing: jumpTimeForHeight models the held jump (impulse 4,
  force 24 for 0.233 s) plus boost (21.5 m/s^2) against gravity
  9.81 * gravityScale. aerialJumpLead = max(jumpTimeForHeight + 0.06 s,
  0.72 s): low balls keep the old 0.72 s and bp < 9.0, high balls jump
  earlier with a sideways limit min(12, 14.5 * lead + 2) * reach and a
  25 m height limit. Rise times: 4.2 m 0.34 s, 6.5 m 0.50 s, 10 m
  0.71 s, 15 m 0.97 s, 20 m 1.19 s, 25 m 1.39 s. Hoops and volleyball
  predict 240 steps (2 s) instead of 156 (1.3 s).
- Arena bounds: ArenaProfile.variant keeps extent in UU (standard +-3328,
  top 2688, goalLine 2560; hoops -3082.64..3082.19, top 2603.5; volley
  -3389.07..3379.93, top 2756.6). arenaBounds converts to metres, keeps
  1 m in front of the goal line when there is one, and 1.5 m inside the
  walls otherwise. searchPlan uses the bounds and clamps ground approach
  points to the floor (0.6) instead of rejecting them.
- Mutator reach: mutReach = clamp((ballScale + vehicleScale) / 2, 0.6,
  2.0) scales the contact distances (ground hit 3.3, flip 3.3, flip shot
  2.8, dribble flick 2.8..3.6, purple bounce 1.6 / 1.4..4.5, wall pinch
  3.4, aerial sideways reach).

## Ping jitter, rank notes, profile stats and Shot Trainer acts (v4.48)

- Jitter: ClientState.jitterWindow holds the last 2 s of snapshot age
  (server time minus snapshot time). ClientState.stepInterp widens the
  interp buffer by max - min + 0.035 s (0.055..0.16 s) once there are 12
  samples. pingJitter returns the spread in ms with the same gate.
  netLead = 0.05 + clamp(ping / 2000, 0, 0.15) + clamp(jitter / 2000, 0,
  0.08) is the new aim lead (42 ms ping + 18 ms jitter = 0.080 s).
- Rank results: res.rank carries reduced (teammate left), boosted
  (underdog bonus), shielded (top / both / mates) and mmr (the new
  rating). rankResultLines adds the MMR total with the change and one
  toast per loss note.
- Game profile: profile.stats has matches, wins, goals, assists, saves,
  shots, winStreak and lostStreak. progressFromProfile copies all of them
  and profileStatsText shows them in the Game profile card and Copy Stats.
- Boost tank: Vehicle.lua caps fuel at maxBoostFuel * mut.maxBoostScale
  (100 * scale; below 0 = infinite). boostReserve scales the 30 fuel
  reserve (10 near the ball) by the same scale, clamped 0.25..4.0.
- Shot acts: ActionPredict.lua emits "fx" act events for aerial (airT >=
  0.35 s, ball speed > 30, ball y > 10 studs), fliphit and powershot
  (flip hit, speed > 12). The bot records them for my slot and the Shot
  Trainer counts a hit when the matching act arrives after the shot
  started; the 3.2 m touch check stays as a fallback.

## Match drop label, freeplay and drill toasts (v4.65)

- Match drop (ResultsScreen.lua fillRewards): a normal toolbox drop shows
  "Match Drop"; first win shows "First Win Of The Day". rewardText says
  "TOOLBOX  match drop".
- Practice note (ClientHUD.lua): "Practice Is Waiting For You" in
  freeplay. The bot toasts it once when freeplay starts (no drill).
- Retry shot (ClientHUD.lua): the pause grid shows "Retry Shot" in a
  drill. The bot toasts it once when ClientState.drill is set.

## Ranked tag, replay hint and spectate toast (v4.64)

- Ranked session (ClientHUD.lua): session.ranked is true in ranked
  matches. matchTag returns "RANKED" for the live status.
- Replay (ClientHUD.lua): the replay has a "Stop Watching" button.
  phaseStatus REPLAY adds "  ·  Stop Watching skips".
- Spectating (ClientHUD.lua): session.spectating shows "You Are Watching
  This Match". The bot toasts it once when spectating starts.

## Ranked leave note, session map fallback and pause toast (v4.63)

- Leave button (ClientHUD.lua): ranked matches show "Leave (Counts As A
  Loss)". The Queue Type dropdown says "Leaving ranked counts as a loss."
- Freeplay map (ClientHUD.lua refreshMapBtn): ClientState.session.map is
  the freeplay map id. mapLabel falls back to it when arenaId is empty.
- Pause note (ClientHUD.lua): "The Match Keeps Running For Everyone Else"
  while the pause menu is open in a match. The bot toasts it once when
  ClientState.paused turns true during a match.

## Scorer title, forfeit note, daily reset toast and freeplay labels (v4.62)

- Scored By banner (ClientHUD.lua): roster[slot].name, roster[slot].title.text
  (title-cased) and roster[slot].streak. goalSpeedText takes an optional
  info table and adds the title and "streak N" for other players' goals.
- Leave button (ClientHUD.lua): "Leave (Counts As A Loss)". forfeitText
  adds "leaving counts as a loss" to the forfeit vote toast.
- Daily limit reset (ResultsScreen.lua): "Daily Limit Has Reset". When
  crateWhy is "cap", the bot stores the reset time (86400 - now % 86400)
  in state.dailyResetAt and toasts "DAILY LIMIT  toolbox reset ready"
  once it passes.
- Freeplay HUD (ClientHUD.lua): "No Clock" and "No Score". freeplayText
  adds "No clock  ·  No score".

## Toolbox limit reset, drill guard and dodge count (v4.61)

- Daily toolbox limit (ResultsScreen.lua): when crateWhy is "cap" the
  toolbox card shows "Daily Limit Reached · Resets In {time}" with
  86400 - server time % 86400 formatted as Xh Ym or Ym. rewardText adds
  the same reset time to the reward toast.
- Drill, course and showcase (ClientHUD.lua): ClientState.drill,
  ClientState.course and ClientState.showcase are set while the game's
  own drill, course or showcase runs; readEnv keeps Auto Play off then.
- Dodge fx (ClientWorld.lua u385.dodge): args (x, y, vx, vy, slot); the
  fx listener counts dodges for your slot in state.match.dodges.

## Mode word goal toast and event points (v4.60)

- Mode words (Modes.lua): soccar "GOAL!", hoops "BASKET!", heatseeker
  "GOAL!", volleyball "POINT!", mutators "GOAL!". ClientHUD.lua shows the
  mode word in the goal phase; goalSpeedText uses it for hoops and
  volleyball.
- Event points (CarBallConfig.Points, ActionPredict.lua): shot 20, aerial
  20, fliphit 30, powershot 40, save 50, assist 50, goal 100, reset 0.
  The fx listener adds aerial/fliphit/powershot/save/goal for your slot
  to state.match.points.

## Premium pass hint, profile fallback and touch flag (v4.59)

- Premium pass (HomeScreen.lua): profile.premium, profile.running and
  profile.tier (top-level fields) drive the "Premium Would Have Given You"
  popup when the pass is not premium and still running.
  premiumPassText(premium, running, tier) builds the toast.
- Profile fallback: profileProgress uses profile.tier, profile.premium and
  profile.running when profile.season is not a table.
- Touch (ClientState.lua settings): settings.touch (default false) is the
  touch controls flag; gameSettingsText shows it on the extras line.

## Season end, VIP perk and zoom clamp (v4.58)

- Season (HomeScreen.lua Seasons.leftText): profile.season.endsAt is the
  season end time and profile.season.running false means ended.
  seasonEndText(endsAt, now, running) builds "Season ends in <dur>" or
  "Season ended".
- VIP perk (HomeScreen.lua): profile.perks.shopplus == true is the VIP
  offer with +25% XP and extra daily items.
- Camera zoom (ClientState.lua): CAM_ZOOM_MIN 0.8, CAM_ZOOM_MAX 1.4;
  gameSettingsText clamps camZoom to that range.

## Settings extras, double bolts and phase toasts (v4.57)

- Settings extras (ClientState.lua defaults): goalFlashes true,
  freeplayMusic false, lockJoystick false, rollButtonAir false.
  gameSettingsText shows them on the sixth line.
- Double bolts (ResultsScreen.lua refreshDouble): profile.stats.doubleBolts
  > 0 shows the Double button; the price is
  profile.shop.prices.double_bolts. doubleBoltsText(count, price) builds
  the note.
- Phase toasts (ClientHUD.lua): "Go!" when state.phase goes from Countdown
  to Play; "Full Time" when state.phase reaches End.

## Lost streak, inventory, scorer name and starter hint (v4.56)

- Lost streak (HomeScreen.lua offerStreakRestore): profile.stats.lostStreak
  is the lost win streak (popup when >= 2); profile.shop.prices.streak_restore
  is the restore price. lostStreakText(lost, price) builds the toast.
- Inventory (ClientState.lua owned/equipped): profile.owned[id] == true
  marks owned items; profile.equipped[slot] = id marks equipped items.
  ownedText(owned, equipped) counts both.
- Goal scorer (ClientHUD.lua Scored By): roster[scorerSlot].name is the
  scorer name; goalSpeedText adds it for other players' goals.
- Starter hint (ClientMenu.lua firstToolboxWaiting, HomeScreen.lua pip):
  profile.tutorialDone ~= true shows the tutorial pip; tutorialDone ==
  true and profile.openedToolbox == false with profile.drawTier or a
  crate count > 0 means a first toolbox is waiting.

## Player title, join gift, audio line and party names (v4.55)

- Profile title (ClientMenu.lua): profile.title is a title id; the game
  shows it with Titles.get and LocData.title(id). profile.persistent ==
  false shows the Not Saved warning. youExtraText(titleLabel, persistent)
  returns "  ·  Title <name>" and/or "  ·  Not saved".
- Join gift (HomeScreen.lua showJoinGift): profile.joinGift is an item id;
  the name comes from LocData.item(id). joinGiftText(gift, itemName)
  returns "JOIN GIFT  <item>" or "JOIN GIFT  ready". The bot shows one
  toast per gift id (state.joinGiftSeen).
- Audio settings (ClientState.settings): volume, musicVol, goalVol,
  pinVol are 0..1 (default 1); matchMusic is a boolean (default on).
  gameSettingsText shows them as percentages on the fifth line.
- Party members (ClientMenu.lua onParty): party.members[i].name holds the
  member name. partyNames(party) joins up to four names with ", " and
  partyWaitLine adds them in parentheses after PARTY OF n.

## Game settings, freeplay, own goal and toolbox pick (v4.54)

- Game settings (ClientState.lua settings): gameSettingsText(s) shows
  camera, zoom, smooth, side, aim, roll, stick roll, jump boost, effects,
  low fx, shake, goal fx, music, quick chat, popups, trades and help.
  Defaults: auto, 1.0, normal, left, stick, hold, on, off, high, off, on,
  all, on, on, on, on, on.
- Freeplay (NetBridge.lua step, ClientState.lua): localSim is true in
  freeplay, localUnlimited is the game's infinite boost, freeplayGoals is
  the Goals: On/Off toggle. freeplayText(localSim, unlimited, goalsOn)
  returns "Not in freeplay" or "Freeplay  ·  Infinite boost  ·  Goals on".
  The boost governor skips the 30 unit tank and the 30% reserve when
  localUnlimited is true.
- Own goal (ClientHUD.lua): the goal toast says OWN GOAL when the scorer
  slot is not in the roster (scorerSlot 0 or nil).
- Interp (ClientState.stepInterp): ClientState.interp is the current
  interpolation delay (0.055..0.16 s); interpText shows it in ms.
- Toolbox pick (ClientState.lua cratePick): cratePickText(p) returns
  "TOOLBOX  new item", "TOOLBOX  duplicate", "TOOLBOX  crate" or
  "TOOLBOX  item".
- Private match (ClientMenu.lua): matchTag adds session.code, bots on/off
  and botSkillName(session.botSkill) (Easy / Normal / Hard / Insane).
- Shot acts (ClientWorld.lua u385): fx "powershot" and "fliphit" (slot at
  arg 5) are logged for the Shot Trainer like "critical" and "dodgehit".

## Reward drops, save, notices and ranked ranks (v4.53)

- Reward (ResultsScreen.lua): rewardText adds BOOST +N (bonusCoins),
  TOOLBOX +1 / TOOLBOX  first win / TOOLBOX  daily limit (crate,
  crateWhy), TOOLBOXES +N (extraCrates) and BLUEPRINT +1 (blueprint).
  Stats.data.rewards.coins adds reward.coins + reward.bonusCoins;
  lastReward keeps the drop fields.
- Save (ClientWorld.lua u385.save): fx "save" (slot) sets state.saveFx;
  saveText(mine, mate) returns "SAVE  big block", "SAVE  teammate" or
  "SAVE  rival"; step() toasts once per save.
- Notices (ClientState.lua): "notice" (text, kind) -> noticeText ->
  "BADGE  <text>" or "NOTICE  <text>"; "announce" ({ text, name }) ->
  announceText -> "ANNOUNCE  <name>: <text>". Both listeners are removed
  in stop().
- Ranked ranks (ClientMenu.lua profile.ranked): rankEntryLabel(entry)
  reads a string entry or table label/name/tier/rank, else rankFromMmr
  (mmr); rankedRanksText(ranked) builds "1V1 ...  ·  2V2 ...  ·  3V3 ...
  ·  MUTATORS ..." for keys "1", "2", "3", "m". The Queue page shows it
  in the Ranked ranks paragraph.

## Hit stats, reset confirmation, rival title and tutorial guard (v4.52)

- Hit fx (ActionPredict.lua onTouch): fx "hit" (x, y, approach speed,
  ball speed, slot, angle) fires for the local slot when the approach
  speed is over 8 m/s (0.12 s cooldown). The fx listener stores
  state.fxHit and adds match hits, topHit and topBall; hitText(hits,
  topHit) returns "  |  hits %d  top %d m/s" (empty before the first
  hit) and the Coach line adds it after touches. The Shot Trainer counts
  a hit when state.fxHit.t >= shot startedAt.
- Flip reset fx (CARNET_LocalPlay.lua, Vehicle.applyBallReset): fx
  "flipreset" (slot, ball x, ball y) fires on the local car ballreset
  event. stallReset(counterReset, fxAt, lastFxAt, lastResetAt, now)
  counts a reset when the jump / dodge counters come back or the fx
  event is new, once in a 0.25 s window; decide() uses it for the stall
  chain and state.shotResetAt.
- Shot acts (ActionPredict.onActionShot): fx "critical" (dodge shot) and
  "dodgehit" (jump shot) are logged for the local slot; FX_SHOT_ACTS adds
  "critical" to the flip shots and adds STALL TO GOLD / STALL TO PURPLE.
- Rival card (ClientHUD.lua roster): titleCase(s) title-cases title.text;
  rivalText(name, rec, info) adds "  ·  Title  ·  streak N" before the
  goals when present.
- Tutorial guard (ClientState.isTutorial): sessionState returns TUTORIAL
  for session.tutorial and readEnv requires not session.tutorial.
- Goal toast (CARNET_LocalPlay goal fx): goalSpeedText(ev, myTeam, mode,
  mySlot) returns "  ·  YOU" when ev.team == myTeam and ev.slot == mySlot.

## Results next action, replay and pause status, ping warning and mutator timing (v4.51)

- Results (ResultsScreen.lua setButtons): kind private -> rematch when
  canRematch, else wait for host; kind tournament -> back to bracket (no
  queue); partyFollower -> wait for the party leader; matchServer ->
  nextMatch; ranked -> playRanked ({ mutators = true, sizes = {} } for
  mutators, else teamSize); else playPublic { size, mode }.
  nextQueueAction(res, session) returns act, arg, wait text; manageQueue
  calls ClientState.act(act, arg) and decide() shows the action text.
- Replay (ClientWorld.lua startReplay/stepReplay): ClientState.replaying
  is true only while the replay plays; state.replay is true for the whole
  Goal phase and state.skipped when skipped. phaseStatus(st, myTeam, now,
  replaying) returns REPLAY score only when st.replay and not st.skipped
  and replaying, else GOAL score with the scorer team.
- Pause (ClientHUD.lua): ClientState.paused is true while the pause menu,
  help or settings is open (the match keeps running). decide() shows
  PAUSED / MENU OPEN.
- Ping (ClientHUD.lua, CARNET_Client.lua): MAX_RTT = 0.3 s; the game
  shows "Ping {ms} ms · Too High To Play" when netLive and netRtt > 0.3.
  netWarnMs returns the RTT in ms, pingText returns "320 ms  ·  Too high
  to play".
- Queue (QueueStrip.lua playlistName): queue.modes with more than one
  mode and not ranked -> "Minigames {sizes}"; the bot shows MINIGAMES
  1V1/2V2.
- Mutators: World.lua starterStep uses mut.starterHelp (1 or 2) ->
  Starter help. Vehicle.lua tickBoost: boost force 21.5 *
  boostStrengthScale, no velocity added when the speed along the boost
  direction (0.8 * stick + 0.2 * car forward, or car forward with no
  stick) is >= maxBoostSpeed 2200 UU/s (22 m/s). jumpTimeForHeight and
  aerialJumpLead take boostScale; the 0.72 s floor applies to balls below
  9 m; boostAlong checks the speed cap in the boost governor.

## Car speed, session guards, goal speed and win rate (v4.50)

- Car speed: carSpeed(mut) returns 17.25 m/s for mut.vehicle == "medpace"
  (Tuning.VehicleVariants.medpace.maxDriveSpeed 1725 UU/s, used by hoops
  and volleyball) and 14.5 m/s otherwise (standard 1450 UU/s). decide()
  sets bounds.speed = carSpeed(w.mut) for searchPlan: aerial reach
  d / (speed + 1.0) + 0.35 and ground d / (speed + 0.5) + 0.10 (same as
  the old 15.5 / 15.0 at 14.5). The beaten check divides by
  carSpeed(w.mut) and aerialJumpLead takes speed as a 6th argument: the
  sideways limit is min(12 * speed / 14.5, speed * lead + 2) * reach.
- Session guards: readEnv requires not session.replay, not
  session.spectating, not session.testDrive and not st.practice.
  sessionState(session, practice) returns REPLAY, SPECTATING, TEST DRIVE,
  FREEPLAY or PRACTICE; decide() shows it when auto play is off and sets
  WATCHING for replay and spectating.
- Match tag: matchTag(kind, practice) returns PRIVATE, TOURNAMENT or
  PRACTICE; the live status is TAG  score (PRACTICE alone when practice).
- Goal speed: the fx listener stores the "goal" event (team, scorerSlot,
  speed m/s) in state.goalFx; goalSpeedText returns GOAL  N km/h  ·
  YOUR TEAM / OTHER TEAM (hidden in hoops and volleyball, speed > 0).
- Win rate and balance: profileStatsText adds (N%) after wins when
  matches > 0; rewardText adds Balance N from reward.totalCoins.
- You card: refreshYou uses session.mode (or state.mode) while
  session.phase == "match", else the queued mode.

## Live phases, forfeit vote, mutator flags and map (v4.49)

- Phases (ClientWorld/ClientHUD): state.phase is Countdown (phaseEnd -
  server time, 3 s), Play, Goal (scorer team 1/2, replay, skipped) or End
  (Full Time). phaseStatus returns KICKOFF N · score, GOAL score · YOUR
  TEAM / OTHER TEAM, REPLAY score or FULL TIME score; decide() uses it
  when the bot is not playing and sets GET READY / GOAL / REPLAY / FULL
  TIME as the action. The 30 s and 10 s toasts fire once per match in
  Play (not in overtime).
- Forfeit: ClientState "forfeit" event { votes, needed, voted, expiresIn }
  -> forfeitText -> toast FORFEIT VOTE  votes/needed  ·  open the menu to
  vote when not voted.
- Mutators: carCollision -> Car bumps, ball cube/puck -> Ball cube / Ball
  puck, seek -> Seek, goaltend noBoostAndJump -> Goal lock. World.lua
  blocks boost, jump and side flip inside the own goal with that mutator.
- Queue: queue.follower -> "leader queued" in the Queue status line.
- Map: ClientState.arenaId / customMap -> mapLabel -> You card Map line.
- Boost: the keeper jump, keeper boost, plan boost and fallback boost
  checks use boostReserve(w.mut, 10) (30 * maxBoostScale, clamped
  0.25..4.0) instead of the fixed 30.

## No rewards toast, freeplay reset hint and coach render (v4.66)

- No rewards toast: when the results event has no reward table and the
  match was not ended early and not finished by a bot, the bot toasts
  `NO REWARDS  no toolbox this match` (ResultsScreen.lua "No Rewards This
  Match" / "No Toolbox").
- Freeplay reset hint: the freeplay toast now says `FREEPLAY  practice is
  waiting for you  ·  reset car and ball in the game menu` (ClientHUD.lua
  "Reset Car And Ball").
- Coach render: the Stats render Coach card adds a second line `event pts
  190  ·  dodges 4  ·  power 2  flip 5`, same as the panel Coach line.

## Load crash fix and runtime diagnostics (v4.67)

- Load crash: `pushCmd` was a `local function` with fields (`pushCmd.fire`,
  `pushCmd.neutral`, `pushCmd.mirror`) and `step` was a `local function`
  with `step.clock`. Luau does not allow fields on functions, so the script
  errored at load since 4.55.0. `pushCmd` is now a callable table
  (`setmetatable({}, { __call = ... })`) and the step clock is
  `state.stepClock`.
- Step error capture: the Heartbeat callback does `local ok, err =
  pcall(step)`; on error it calls `pushCmd.neutral()`, stores
  `state.lastError = tostring(err)` and warns `step error: ...` once per
  new message.
- Game state: every second step builds `game ok  ·  session <phase>  ·
  state <phase>  ·  world ok/none  ·  car ok/none  ·  ball x y` plus the
  last error and sends it to the Home `Game state` card
  (`UI.setGameState`). `diagText()` adds state phase, overlay, paused,
  car, ball, last error, game line and hook status.
- Hook check: every 2 s step checks `Controls.sample ~= state.hook` and
  re-hooks it, warning once (`Controls.sample was replaced, re-hooked`).
- Init notice: if the init pcall fails, the bot warns `game not ready: ...`
  and shows a small ScreenGui notice with the error for 12 s.
- Empty modules: if ClientState.session, ClientState.state,
  ClientState.profile, ClientState.queue and NetBridge.client are all nil
  after 12 s, the bot warns once.
- `getgenv().SidestrikeWraith.diag()` returns `diagText()`.

## Game state card and party invite (v4.68)

- Game state: every second step builds `session <phase>  ·  state <phase>
  ·  world ok/none  ·  car ok/none  ·  ball x y` and adds `queue`,
  `party N` (ClientState.partySize > 1), `tourney` (ClientState.tourney),
  `afk` (ClientState.afk), `rejoin` (ClientState.rejoin) and `last error
  ...` when they apply. The card title is `Game state  ·  OK` when the
  client world and car are there, `WAIT` when they are not, and `ERROR`
  when a step error was saved. `UI.setGameState(txt, title)` sets both.
- Party invite: `ClientState.on("partyInvite", ...)` stores the payload in
  `state.partyInviteFx`; step toasts `PARTY INVITE  <name>` (name, from,
  sender or host in a table, or a plain string) or `PARTY INVITE  someone
  invited you`. The listener is removed on stop and the toast resets on a
  new match.
- Harness: `tools/offline_harness.lua` drives a fake 1v1 match and checks
  the auto play path end to end: attack direction (ball at +8, 60/60 ticks
  toward it), defend direction (ball at -8, 60/60 ticks back), Auto Play
  off (0 moved), Goal phase (0 moved), Auto Queue in the lobby
  (`ClientState.act("playPublic", ...)`), re-hook of Controls.sample and
  Controls.sample restored on stop.

## Aerial Lab (v4.70)

- Bands: `Stats.aerialBand(py)` returns 1 (low, under 4 m), 2 (mid, 4 to
  8 m) or 3 (high, over 8 m) from the predicted ball height at the jump.
- Leads: `Stats.AERIAL_OFFS = { -0.08, 0, 0.08 }` seconds added to the
  aerial jump lead (clamped to 0.15 s minimum). `Stats.aerialPick(tries,
  best)` uses the best lead 2 of every 3 tries and explores the next
  candidate on the third (tries 0, 3, 6, ...).
- Counts: `Stats.aerialRecord(d, band, cand, hit)` adds one try to the
  band and the lead, and one hit when the game sends a hit event within
  1.5 s of the jump. A try with no hit after 1.5 s is a miss. The table
  lives in `Stats.data.aerial` (saved in the stats file).
- Tune: after each match `Stats.aerialTune(d)` picks the best lead by
  smoothed hit rate `(hits + 1) / (tries + 2)` (ties keep the current
  best) and stores `best` and `offset`.
- Card: STATS `Aerial Lab` shows `hits h/t  ·  low h/t  mid h/t  high h/t`
  and `best lead +0.08 s  ·  games N`. Reset Aerial Lab clears it.
- Sim: `python tools/match_sim.py --aerial-lab --matches 12` runs the
  three leads with the height jump lead and prints the table.

## Aerial Lab polish and course toasts (v4.71)

- Aerial Lab text: `hits 5/9 (56%)  ·  low 2/4  mid 3/4  high 0/1` and
  `best lead +0.08 s  ·  games 3`. `Stats.aerialData` repairs a saved
  table on load: missing bands or leads are created, numbers are read with
  `tonumber`, `best` is clamped to 1..3 and `tries` / `games` never go
  below 0. `Stats.aerialRecord` clamps the band and lead index too.
- Course and showcase: `ClientState.course` (map test run, ClientHUD
  CourseHUD / "Back To Editor") and `ClientState.showcase` stop the bot
  like drills and freeplay. Step toasts `COURSE  map test run, the bot
  waits` and `SHOWCASE  the bot waits` once when they open, and the Game
  state line adds `course` and `showcase`.

## Aerial Lab per band (v4.72)

- Each band in `Stats.data.aerial.bands[i]` now has `cands` (three leads
  with tries and hits), `best` and `offset`. The global `cands`, `best`
  and `offset` stay for the overall line.
- `Stats.aerialBestOf(cands, cur)` picks the best lead by smoothed hit
  rate `(hits + 1) / (tries + 2)` and keeps `cur` on a tie.
  `Stats.aerialBest(d)` uses it on the global leads; `Stats.aerialTune(d)`
  uses it on every band and on the global leads.
- `Stats.aerialLead(d, band)` returns the offset of the band's best lead
  (clamped to 1..3). The aerial jump uses the band's best lead:
  `cand = Stats.aerialPick(ad.tries, ad.bands[band].best)` and
  `lead = max(0.15, lead + Stats.AERIAL_OFFS[cand])`.
- `Stats.aerialRecord` counts the try and the hit on the band, the band's
  lead and the global lead.
- Card: `hits 5/9 (56%)  ·  low 2/4  mid 3/4  high 0/1` and
  `lead low 0 s  ·  mid +0.08 s  ·  high 0 s  ·  games 3`.

## Bump counter and coach tip (v4.73)

- Game event: ActionPredict.lua `carbump` plays `bump` with (x, y, 20,
  slotA, slotB); `slotOf("bump", ...)` returns my slot when either car is
  mine, so the client only sends bumps that involve the local player.
- Bot: the fx listener adds `m.bumps` for `ev == "bump"` when `d` or `e`
  is my slot. The match table starts with `bumps = 0`.
- COACH: the second line adds `bumps N` when N > 0 (after dodges).
- TIP: when `bumps >= 3` the tip is `keep space from the rival, you got
  bumped` (after the boost tip, before the goals tip).

## Auto Queue connection guard (v4.74)

- `manageQueue(now)` reads `state.lastPing` (readPing: NetStats Data Ping
  or ClientState.netRtt) and `state.lastJitter` (pingJitter of
  ClientState.jitterWindow), both refreshed every second in step.
- Pause: ping > 250 ms or jitter > 90 ms. The first time it toasts
  `AUTO QUEUE PAUSED  ping <ms> ms` (or `jitter <ms> ms`) and returns
  before any `ClientState.act` call, so no queue is joined.
- Resume: ping <= 180 ms and jitter <= 60 ms (hysteresis so a shaky line
  does not flap). It toasts `AUTO QUEUE RESUMED` and queues again.
- Live card: while paused and not in a queue, the status is `QUEUE PAUSED`.
- Harness: `tools/offline_harness.lua` sets the mock ping to 400 ms and
  checks that Auto Queue sends nothing (`QUEUEBAD act=none`), then back to
  42 ms and checks `playPublic` is called again.

## Auto Queue guards: game ready and ranked (v4.75)

- Game ready: `manageQueue` returns early while `ClientState.profile`,
  `ClientState.remotes` and `NetBridge.client` are all nil, so the bot
  never calls `ClientState.act` before the game modules have data.
- Ranked guard: when `CONFIG.queueType == "ranked"`, `manageQueue` pauses
  if ping > 180 ms or jitter > 60 ms (toast `RANKED PAUSED  ping <ms> ms`
  or `jitter <ms> ms`, once) and resumes with `RANKED RESUMED` when the
  line is clean. Casual keeps the 250 ms / 90 ms limits from 4.74.
- Live card: `QUEUE PAUSED` shows while either guard holds the queue.
- Harness: ping 200 ms with ranked -> no act (`RANKEDBAD act=none`), ping
  42 ms -> `playRanked`; empty modules -> no act (`READYBAD act=none`),
  modules back -> `playPublic`.

## Missing field guards and last error clear (v4.76)

- `decide`: `me = w.cars and w.cars[slot]`, `ball = w.ball`; when `me`,
  `me.body` or `ball` is nil it sets status `WAITING  game data` and
  returns neutral input (no error).
- `goalShape(w, idx)`: checks `w.arena`, `arena.goals` and the goal
  before calling `goalBox`.
- Car loops (`pickTarget` aim post, opponent list, teammate check,
  opponent model): `ipairs(w.cars or {})` and `car.body and
  car.body.active`.
- Other reads: `meB and bb` before the touch distance, `if bb then
  state.lastBallHigh = ...`, `carC and carC.body and bb`, `meB and bb`
  in the play touch check, `w.cars ~= nil` in readEnv.
- Heartbeat: on a successful step, `state.lastError = nil`, so the Game
  state card goes back to `OK` after a short error.
- Harness: 11 robustness probes null out roster, state, profile,
  settings, mut, ball, car, arena, car body, session and client; every
  probe must end with `last error none`.

## Kickoff Lab (v4.78.0)

The bot counts the next goal within 8 s after each kickoff, for or
against, and saves it per kickoff strategy in `Stats.data.kick` (wins,
losses, tries, best). `Stats.kickPick` picks the best of FAKE / GOLD 2
of every 3 kickoffs and tries the other one on the third, so both keep
getting data. The STATS tab shows a Kickoff Lab card and a Reset
Kickoff Lab button; the COACH tip warns when you lose more than half of
4 or more kickoffs. First touch is not used: the FAKE kickoff lets the
rival touch first on purpose. Offline table: docs/research.md (FAKE
97%, GOLD and SIMPLE 94%, PANCAKE 33%).

## Best win stat

Copy Stats adds a `BEST WIN` line and Copy Diag adds `best win ...`
from `Stats.bestWinText(Stats.data.matches)`. `Stats.bestWin` scans the
saved match list (last 20, capped at 200 entries) and returns the win
with the highest goal margin; a tied margin goes to the higher score.
`Stats.bestWinText` formats it as `4-1  ·  +3  ·  G3 S1` (plus `  MVP`
when the match was an MVP) or `No wins yet` when the list has no win.

## Auto Queue connection guard pure helpers and off reset (v5.2)

- `Stats.queueGuard(ping, jitter, wasBad)` returns `(bad, event)` with the
  same thresholds as `manageQueue` (pause at ping > 250 ms or jitter > 90 ms,
  resume at ping <= 180 ms and jitter <= 60 ms). `event` is `"paused"`,
  `"resumed"` or `""` so the caller only toasts on the transition. Nil or
  string numbers are handled with `tonumber`; no data never pauses.
- `Stats.rankedGuard(ping, jitter, ranked)` returns true only when `ranked`
  is exactly true and ping > 180 ms or jitter > 60 ms.
- Turning Auto Queue off while `state.queueBad` or `state.rankedBad` is set
  now clears both flags (plus `state.partySize` / `state.partyNames`) in
  `step`, so the lobby status returns to `LOBBY` instead of staying on
  `QUEUE PAUSED` after the line recovers. Turning Auto Queue back on queues
  again without restarting the script.
- Tests: `tools/func_test.py` covers `Stats.queueGuard` and
  `Stats.rankedGuard` (thresholds, boundaries, hysteresis, nil and string
  inputs). `tools/offline_harness.lua` pauses with ping 400 ms, recovers at
  42 ms with Auto Queue off, checks `QUEUE PAUSED` is gone and no action is
  sent (`GUARDOFF paused=true cleared=true off=none`), then re-enables Auto
  Queue and checks `playPublic` (`GUARDBACK act=playPublic`).

## Flip resets and empty-tank concessions (v5.3)

- Flip resets: the `fx` handler counts each `flipreset` event for our slot
  once in `state.match.flipResets` and `state.session.flipResets`. The
  COACH line adds `  |  flip resets N` after the stalls segment only when
  `N > 0`. Match history stores `fr` from `Stats.matchExtra`; `Stats.matchLine`
  appends ` FR%d` when `fr > 0`, and `Stats.lastMatchText` adds `  FR %d`
  when `fr > 0` (old saves without `fr` read as 0).
- Copy Stats adds a `FLIPS` section from the pure `Stats.flipTotal(matches)`
  helper, which sums numeric `fr` over the last 20 stored matches and
  ignores nil/non-numeric values. The line reads
  `FLIP RESETS  N in the last M matches` and is omitted when the total is 0.
- Empty-tank concessions: when the rival score rises, the stats block reads
  our car boost from `w.cars[c.slot or ClientState.mySlot].boost`, increments
  `state.match.conceded`, and also increments `state.match.concededEmpty`
  when boost is 10 or less. `Stats.coachTip` adds the branch
  `you conceded on an empty tank, keep 30% to get back` after the
  `m.empty >= 2` branch, so earlier tips keep priority. The COACH line adds
  `  |  conceded N (empty M)` only when `M > 0`. Match history stores `ce`,
  and `Stats.matchLine` appends ` CE%d` when `ce > 0`.
- Tests: `tools/func_test.py` covers `Stats.flipTotal` (numeric-only sum,
  nil and empty input, 20-match cap), `Stats.matchLine` `FR`/`CE` tokens
  and zero omission, `Stats.lastMatchText` `FR`, `Stats.coachTip` empty-tank
  branch/fallthrough/priority, and `Stats.record` storing/defaulting
  `fr`/`ce`.

## Goal speed record and the three speed badges (Atlas proposal 3)

- `state.goalFx.speed` is no longer thrown away after the goal toast. When a
  goal is ours (`not ownNow`, `goalFx.team == myTeamNow`), is not hoops or
  volleyball, and has speed above 0, the step handler stores
  `Stats.data.speed = { best, last, badges }` with
  `kmh = math.floor(speed * 3.6 + 0.5)`. Own goals, rival goals, hoops and
  volleyball, and zero speed leave the record untouched. The match record
  also keeps `state.match.topGoalKmh` (highest goal speed this match).
- `Stats.goalSpeed(data, speed, team, myTeam, mode, own)` is the pure record
  update: it returns the same table when the goal does not count and a fresh
  `{ best, last, badges }` table otherwise, so callers can test for a change.
  `Stats.speedKmh(speed)` holds the km/h rounding rule.
- `Stats.speedBadges(best, seen)` checks 60 / 80 / 95 km/h and returns unseen
  names plus updated seen flags (`rocket`, `thunder`, `barrier`). `Stats.record`
  calls it on every match result and appends the names to the existing
  `MILESTONE` toast path, so Rocket Shot, Thunderbolt and Sound Barrier each
  fire once and never again; `Stats.reset` clears `Stats.data.speed`.
- Display: COACH appends `  |  top goal N km/h` through `Stats.topGoalText`
  when `m.topGoalKmh > 0`. `Stats.matchExtra` passes `gs = topGoalKmh` into
  the match entry and `Stats.matchLine` appends ` GS%d` only when `gs >= 60`.
  Copy Stats adds `SPEED  best N km/h  ·  last N km/h  ·  Rocket Shot done  ·
  Thunderbolt 0/1  ·  Sound Barrier 0/1` (`Stats.speedText`) when a best is
  stored. Old saves without `speed` behave as before.
- Tests: `tools/func_test.py` covers km/h rounding, best/last updates, skipped
  own/rival/hoops/volleyball/zero goals, 59/60/79/80/95/96 badge boundaries
  and the seen-flag repeat suppression, `Stats.record` badge hits and `gs`
  storage, `Stats.matchLine` `GS` at 60/59/96, `Stats.topGoalText`,
  `Stats.speedText`, and `Stats.reset` clearing `speed`.
## Top ball speed in Coach and match history (Atlas proposal 1)

- `hitText(hits, topHit)` stays the hits/approach line and
  `Stats.ballTopText(hits, topBall)` appends `  |  ball top N m/s` once there is
  at least one hit and `topBall` is at least 8 m/s (rounded with
  `math.floor(v + 0.5)`). `topBall` is `state.match.topBall`, already tracked
  from the game's `"hit"` fx event. The COACH line concatenates
  `hitText(m.hits, m.topHit) .. Stats.ballTopText(m.hits, m.topBall)`, so
  matches without a ball speed above 8 read exactly as before.
- `Stats.matchExtra` passes
  `tb = math.floor(((state.match and state.match.topBall) or 0) + 0.5)`;
  `Stats.record` stores `tb = tonumber(extra.tb) or 0` in each match entry, so
  old saves default to 0.
- `Stats.matchLine` appends ` TB%d` only when `tb >= 8`, after the MVP token.
  Copy Stats HISTORY and Copy Diag history pick it up through `matchLine`.
- `Stats.lastMatchText` appends `  TB %d m/s` only when `tb >= 8`, after the
  assists token and before MMR/MVP/mode, so Copy Last Match shows it.
- Tests: `tools/func_test.py` covers `ballTopText` and the combined Coach
  hit line (rounding, the 8 m/s floor, zero hits), `matchLine` with
  `tb = 27/8/7/0` and full fields, `lastMatchText` placement with
  assists/MMR/MVP and the 8 m/s floor, and `Stats.record` storing `tb` with a
  default of 0.

## Rank badges, starter badges and overtime record (v5.8)

- Rank badge tracker: the four ranked badges are "reach Nitro / Velocity /
  Overdrive / Hyperdrive in any ranked playlist". `Stats.rankBadgeTier(label)`
  reads a rank label in lowercase: `nitro` 1, `velocity` 2, `overdrive` 3,
  `hyperdrive` 4; `apex` and `rush legend` also count as 4 (they sit above
  Hyperdrive). Placement counters (`3/5`), `-` and empty labels return 0.
  `Stats.rankBadgeLevel(ranked, ranks)` scans `profile.ranked` keys `1`, `2`,
  `3` and `m` through `rankEntryLabel` and every `r` in the saved rank
  history (`Stats.data.ranks`, last 12), and returns the highest tier.
- Tracking: the stats block in `step()` runs `Stats.rankBadgeLevel` every
  second. When the level is higher than `Stats.data.rankBadge` (highest ever,
  saved in the stats file and cleared by `Stats.reset`), it stores the new
  level, marks the save dirty, and fires one `MILESTONE  <name>` toast per
  crossed badge through `Stats.newRankBadges(from, to)` (Nitro Rank, Velocity
  Rank, Overdrive Rank, Hyperdrive Rank). Apex and Rush Legend labels unlock
  the Hyperdrive badge too.
- Display: `Stats.rankBadgeText(level)` returns
  `RANK BADGES  Nitro Rank done  ·  Velocity Rank done  ·  Overdrive Rank 0/1  ·  Hyperdrive Rank 0/1`.
  It shows in the new STATS **Badges** card, in Copy Stats, Copy Badges,
  Copy Progress and Copy Diag. The old STATS Milestones card keeps its own
  list.
- Starter badge checklist: `progressFromProfile(prof)` now also keeps
  `joined` (true when the profile table exists), `tutorialDone` and
  `openedToolbox` from the same profile fields the starter hint already
  reads. `Stats.starterBadgeList(p)` returns the six early badges in order
  (Welcome, Tutorial Graduate, First Goal, First Win, First Save, Toolbox
  Opener) with a `done` flag: joined, tutorialDone, goals >= 1, wins >= 1,
  saves >= 1, openedToolbox. `Stats.starterBadgeText(p)` returns
  `STARTER BADGES  Welcome done  ·  Tutorial Graduate 0/1  ·  ...` or `""`
  when the profile was never seen. No new toasts (old accounts would fire
  all six at once).
- Overtime record: `Stats.otRecord(matches)` counts the saved matches with
  `ot == 1` (or `true`) into wins, losses and draws; entries without `w` or
  `d` are ignored. `Stats.otText(matches)` formats
  `OVERTIME  2W 1L  ·  3 games` (plus `1D` when there are draws; `1 game`
  for one), or `""` when there is no overtime. It shows in the Win rate
  card desc, Copy Stats and Copy Badges.
- Copy Badges (STATS > Actions) copies the starter checklist, rank badges,
  speed badges and overtime record as one short text block.
- Tests: `tools/func_test.py` covers starter badge flags/list/text,
  `progressReport` with the starter and rank badge lines, rank tier/level
  parsing, `newRankBadges`, `rankBadgeText`, `Stats.reset` clearing
  `rankBadge`, and `otRecord` / `otText`. `tools/offline_harness.lua`
  checks the rank badge and starter badge lines in the live diag while the
  real script runs. `tools/ui_mount.py` checks the Badges card, the
  overtime line on the Win rate card, and the Copy Stats / Copy Progress /
  Copy Badges output.
