# Sidestrike Wraith v5.8.0

Free auto play script for **Sidestrike Soccer** on Roblox. No key, no ads.

Safe by default: only **Auto Play** and **Auto Keeper** are on. Every advanced
feature starts off. Turn on what you want in the panel; your choices are saved.

## Quick start (3 steps)

1. Open **Sidestrike Soccer** in Roblox.
2. Open **Potassium** and paste this line in the console:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/ezurinho/sidestrike-wraith/main/loader.luau"))()
```

3. Press **Execute**. The panel opens in the center of the screen.

The loader always downloads the newest version, so you paste it only once.

## Loader safety

- The loader is small and always fetched fresh from `main`.
- It pins the script to one fixed tag (`v5.8.0`) and checks the SHA-256 of
  the downloaded file with a pure Lua SHA-256 before `loadstring`.
- If the hash does not match, the loader warns and runs nothing.
- Each release updates the tag and hash in `loader.luau`.

## What it does

- **Auto Play** (on): the bot drives to the ball and hits it toward the goal.
- **Auto Keeper** (on): when the ball is heading to your goal, or it is close
  to the goal (7 m), the bot moves to the ball's crossing point 2.5 m in front
  of the goal and blocks it. It jumps with boost only when the ball's height
  is reachable. In the air while defending it goes behind the ball on the goal
  side and clears it outward, never into our goal. The goal line is signed
  per side, so the blue side (team 1) and the orange side (team 2) both
  defend the right goal.
- **AI Brain** (off): advanced play. Aerials, flip shots, dashes, kickoff
  plays, stalls, pinches, wall pinch and shadow defense. In the air the bot
  goes around the ball to get behind it and only flips when the hit points at
  the goal. Off = simple ground chase and hit toward the goal.
- **Agent** (off): autonomous brain with no LLM. Watches ping, jitter, loss
  and win streaks, form and weak shots; decides a preset, Tilt Guard, queue
  hold, Auto Queue or Shot Trainer; and learns from every match result
  (wins raise an action's value). The Home Agent card shows the last action
  and why. See `docs/agent.md`.
- **Stall chain** (AI Brain + mechanics 2+): jump, hold jump ~0.2 s and half
  roll with the side flip (the default Roll button, `sflip`) so the wheels
  face the ball. On the wheel touch (reset) the bot half rolls back up and
  jumps again to chain (up to 3 in a match, 5 in the stall drill). When the
  ball is close and lined up with the goal it skips the chain and takes the
  shot: purple shot (upside down, neutral jump) or gold shot (flip away).
- **Aim At Post** (off): looks at the keeper and aims at the open post.
- **Learning** (off): online bandit that learns which play works in each
  situation. 96 buckets: zone, height, distance, rival near, ball speed and
  deep defense (ball in our third). A play followed by a goal against gets a
  penalty (see `docs/learning.md`).
- **Humanizer** (off): reaction delay, stick tremor, random misses, pauses,
  and a small delay before the stall half roll (low 60 ms, normal 40 ms, high
  20 ms). Legit Level also caps the stall chain (low 1, normal 2, high 3).
  See `docs/humanizer.md`.
- **Ground Only** (off): never jumps or boosts.
- **Defense Only** (off): stays in front of your goal and only defends.
- **Sounds** (off): plays a short ping on every notification (win, loss, goal).
- **Training** (off): no keeper, no auto queue; shows a drill score. The
  Drill selector picks what to practice: free, aerial, keeper, stall, attack
  (never defends) or defense (always defends). STATS shows the drill score
  plus goals (attack), saves (defense) or the best stall chain and last timing
  (stall). In the stall drill the bot can start the chain from the ground
  (jump twice, then half roll) and chains up to 5 stalls.
- **Stall chain trainer** (STATS): shows the ideal timing (`A ~0.2 s + LT`),
  the current chain, the best chain, the last timing in ms, 5 chain bars and
  feedback (PERFECT, TOO FAST, TOO SLOW, OFF CENTER, PURPLE CATCH, CHAIN xN).
  Best chain and total stalls are saved to disk.
- **Shot Trainer** (off, TRAIN tab): trains one shot at a time. Pick a shot
  from the catalog (16 shots: flip, purple, gold, white, aerial, ceiling,
  backboard, pinch, dribble flick, bounce, stall chain, stall to gold, stall
  to purple, gold kickoff, fake kickoff, dash). The card shows the name, the
  timing, the keys, a hint and live feedback (READY, GO, HIT!, GOAL!, MISS),
  plus hits / attempts, best streak and a hit bar. Each shot in the catalog
  shows its saved hits / attempts. Progress is saved to disk. Feedback has
  its own colors (blue GOAL, white HIT / GO, orange MISS) and sounds when
  Sounds is on (higher ping for a hit, two-tone for a goal, low ping for a
  miss). The hit bar turns bright blue at 70% and mid blue at 40%.
- **Warmup Routine** (TRAIN tab, Start / Stop Warmup button): a 2:30 automatic warmup in
  three phases: free play (45 s), catalog shots (60 s, 4 shots x 15 s: flip,
  purple, gold, aerial) and stall chain (45 s). The TRAIN header shows the
  countdown and the phase; the button turns into STOP. The countdown pauses
  in the lobby and in results. At the end it shows and prints a summary
  (time, shots hit / attempts, goals, stalls, best chain) and saves it to
  disk (Stats.data.lastWarmup). During the warmup the bot plays with the
  full brain (mechanics 3, no keeper, no auto queue).
- **Session Summary**: when you stop the script (UNLOAD, End or stop()) it
  saves the session (stalls, best chain, goals, saves, shots used per shot,
  minutes) and prints one line to the console. The ABOUT tab shows the last
  session card and how many sessions are saved.
- **Rank Goal** (QUEUE tab, off by default): pick a target rank (Hyperdrive
  II up to Rush Legend). STATS shows a Rank goal card with the current rank
  and MMR, the goal, a progress bar and the progress text (tiers climbed, or
  MMR current / goal when the goal MMR is known from rank history), plus the
  games played since the goal was set. When the goal is reached it shows a
  toast. The rank name is read from the game's own rank label, or worked out
  from the MMR thresholds (1120 Hyperdrive II, 1220 Hyperdrive III, 1320
  Apex I, 1440 Apex II, 1560 Apex III, 1700 Rush Legend). The goal and its
  start rank / MMR are saved to disk (Stats.data.rankGoal).
- **Everyone can use it**: the script reads the local player (DisplayName or
  Name) and greets you by your name. Stats, rank, MMR, reaction log, shots,
  session and warmup are saved in a file per player
  (`sidestrike-wraith-stats-<UserId>.json`), so two people on the same PC
  never share numbers. An old single file is moved to the first player that
  loads it.
- **Real FPS and ping**: FPS is measured from RenderStepped every second
  (average and the worst of the last 5 seconds as the recent minimum). Ping
  comes from the game network stats (`Stats.Network.ServerStatsItem["Data
  Ping"]:GetValue()`), with the client RTT as fallback. Both refresh every
  second and change color (white good, orange bad).
- **Shot Auto Next** (off, Toggles): after 3 hits in a row the Shot Trainer
  moves to the next shot in the catalog.
- **Copy Diag** (About): copies a short text dump of what the script sees
  (session phase, ranked profile fields, rank label / MMR, goal, shots) to
  the clipboard. It is also printed when the script stops. Useful to check
  the real game fields without guessing.
- **Match history**: the last 20 matches per player are saved (W/L/D, score,
  goals, saves, stalls, best chain, overtime, duration, MMR before and
  after, time). STATS shows the last 6 with the MMR change (blue +, orange
  -) and OT / duration when the game sends them. HOME shows the last 6
  results as a FORM strip. The MMR after is filled in when the ladder
  updates after the match.
- **Mini HUD**: a compact strip with FPS, ping, W-L and streak for playing
  without the big panel. Press Mini HUD in Home (or About), the Mini HUD key
  (default `F2`) or the Hide key (default `RightShift`): panel -> mini ->
  hidden. Click the strip to open the panel again; the small x hides it.
- **Key editor**: TUNE tab. Click a keybind (Auto Play, Hide Panel, Mini HUD,
  Warmup), then press any key. Keys are saved per player. If the key is
  already used by another action, the two actions swap keys. `End` always
  unloads.
- **Export / Import all + Reset player**: ABOUT tab, Backup section. Export
  All copies settings and stats as one JSON text to the clipboard. Import
  All reads it back (settings and stats). Reset Player clears only this
  player's file (click twice). Export Model / Import Model in Tune still
  copy only the learned model.
- **Auto Queue** (off): queues the next match with the chosen mode, size and
  type. Backs off when the queue does not start. On the results screen it
  does the same as the game's button: Rematch in private matches when the
  host can start one, wait for the host or the party leader, stay in
  tournaments, Next Match on a match server, ranked or the same mode again.
- **Profiles** (one click): Safe, Aggro, Defense, Farm.
- **Rank Presets**: Safe, Unranked, Hyperdrive II, Hyperdrive III, Apex I,
  Apex II, Apex III, Rush Legend.
- **Coach**: after every match the panel shows a report with the result and
  score, goals, saves, aerials hit, stalls and best chain, shots used,
  touches, time out of position and boost spent, plus one tip (stay near the
  goal, skip aerials, realign before the next stall, chain the stall with
  jump ~0.2 s + LT, nice stall chain, try the Shot Trainer, shots are
  landing, run sooner, save boost, keep going).
- **Heat row**: 6 cells in STATS show where the bot touched the ball in the
  last match.
- **Highlights**: goals, saves and results are saved with time and score.
  **Copy Last Clip** copies the last three clips with their timestamps so you
  know where to cut the recording.
- **Stats**: wins, losses, win %, streak, goals, saves, avg goals, best streak,
  games per mode, today line, last 8 results, rank and last rank change,
  rank history line (last 5 ranks), maps line (wins and losses per arena)
  and the learned cells count. **Copy Stats** copies the whole summary.
- **Rank badge tracker**: reads the ranked labels (Nitro, Velocity, Overdrive,
  Hyperdrive; Apex and Rush Legend count as Hyperdrive) from the profile and
  the saved rank history. Each new badge fires one `MILESTONE  <name>` toast
  and is saved (`Stats.data.rankBadge`). STATS shows a **Badges** card with
  `RANK BADGES  Nitro Rank done  ·  Velocity Rank 0/1  ·  ...`; Copy Stats,
  Copy Badges, Copy Progress and Copy Diag include it.
- **Starter badge checklist**: Welcome, Tutorial Graduate, First Goal, First
  Win, First Save and Toolbox Opener, read from the profile flags and stats.
  STATS **Badges** card, Copy Progress, Copy Stats, Copy Badges and Copy Diag
  show `STARTER BADGES  Welcome done  ·  Tutorial Graduate 0/1  ·  ...`.
- **Overtime record**: `Stats.otRecord` / `Stats.otText` count the saved
  overtime matches (`OVERTIME  2W 1L  ·  3 games`). It shows on the Win rate
  card, Copy Stats and Copy Badges.
- **Copy Badges** (STATS > Actions): copies the starter checklist, rank
  badges, speed badges and overtime record as one short text block.
- **Rival card**: shows the rival name and what the bot learned about them.
- **Export / Import model**: copy the learned model to the clipboard or load
  one from the clipboard.
- **Update check**: at start the script compares its version with the repo and
  shows a notice in the header when a newer version is ready.
- **Keybinds**: Auto Play, Hide Panel, Mini HUD and Warmup keys can be changed in the TUNE tab (press SET, then any key).
- **Ball prediction**: uses the game's own physics to see where the ball goes.
- **Ping aware**: the ball lead grows with your ping (up to +150 ms), so hits
  land later on high ping. The panel shows ping and FPS on the Home card.
- **Modes**: 1v1, 2v2, 3v3, casual and ranked; hoops, heatseeker, volleyball
  and snow day use the real goal shape. The aim follows the mode: hoops
  aims at the rim center (one ball radius above the ring), volleyball aims
  low at the middle of the opponent's floor, and soccar, heatseeker and
  mutators keep the goal aim. In 2v2 / 3v3 the bot rotates and supports a
  teammate that is closer to the ball.
- **Low power**: if FPS drops below 28 the loop slows down and predicts less.
- **Reaction time log**: time from the ball entering 10 m to the first jump,
  flip, boost or touch. STATS shows the average, the last one and the last 8.

## Panel

![Home page](docs/renders/ui-v5-home.png)

![STATS page](docs/renders/ui-v5-stats.png)

![Mini HUD](docs/renders/ui-v5-mini.png)

Wraith UI panel (see [docs/ui.md](docs/ui.md)): the hand-made match sheet
library in this repo (`wraith-ui.luau`), fetched from the release tag with
a jsDelivr mirror. Cream paper, ink rules and one accent block, sharp
corners, no glass and no gradients. Oswald headings, Roboto Mono data and a
Special Elite W. Print details: crop marks at the corners, a ledger margin
rule, numbered tabs (`01`..`07`) with an ink block on the active tab, a
4 px accent square on every section label, ruler ticks on sliders and
progress bars, `ON` / `OFF` labels on toggles and a footer sheet index
(`06 / 07  ·  WINS, RANK AND COACH`). Tabs run across the top (Home,
Toggles, Queue, Tune, Train, Stats, About); the top bar drags the window.
If the library cannot be downloaded, a small paper notice appears and the
bot keeps running without a panel.

- **Home**: Live card (status with match tag PRIVATE / TOURNAMENT /
  PRACTICE, action, clock when the title has none, score with OT in
  overtime, profile / AI Brain / keeper line), Session card (live W/L,
  goals, saves, kickoffs, assists, stalls, landings, tilts, minutes),
  Agent card (agent state, last action and why, decisions and wins),
  Quick Actions (Copy Loader,
  GitHub, Mini HUD, Unload), Server card (players, ping with the game's
  Too high to play warning, jitter, FPS, boost used, running for), You
  card (executor, device, version, matches, mode from the live match or
  the queue, map), Game profile card (win streak, lost streak, matches and
  wins with win rate from the game profile), Mutators card (active
  mutators or Standard rules, Starter help), Game Mode dropdown, Form card
  (last 6 results) the Daily card (progress bar for today's wins vs your
  daily goal with today's wins, losses, goals and the day streak) and the
  Progress card (level, XP bar, Bolts, Season Pass tier with Premium,
  daily and weekly challenges, session XP).
- **Toggles**: Auto Play, Auto Keeper, AI Brain, Agent, Aim At Post, Learning,
  Humanizer, Ground Only, Defense Only, Sounds, Training, Shot Auto Next,
  with icons and one-line descriptions, a Safe defaults note and a Current
  Setup card (profile, rank preset, AI Brain, Humanizer, Kickoff, Tilt
  Guard, Auto Queue, Ground Only, Defense Only) and a Copy Setup button.
- **Queue**: Auto Queue, Auto Queue Limit (stop after N matches, 0 = no
  limit), Rotate Modes (next mode after every match), Mode, Team Size, Type,
  Legit Level, Rank Preset, Profile, Rank Goal, Daily Goal (wins per day,
  0 = off), a Rank Goal note and the Ladder card with the current rank in
  brackets.
- **Tune**: Stick Power and Stick Speed sliders, Audio (Sound Volume), Window
  (UI Scale, 0.8 to 1.2), Theme (Accent: Blue, Orange, Green, Purple),
  4 keybinds (Auto Play, Hide Panel, Mini HUD, Warmup; click, then press a
  key), Export Model and Import Model buttons, the Player card and a How
  keys work card.
- **Train**: Warmup card with Start / Stop Warmup button (countdown and last
  warmup summary), Shot Trainer toggle, Shot dropdown, the shot card (name,
  timing, keys, hint, live feedback), the Hit rate progress bar (hits /
  attempts, best, streak), the Shot list card with saved hits / attempts,
  a Reset Shot Stats button and the Drill dropdown.
- **Stats**: Win rate progress bar (W / L / streak / best / goals / saves /
  avg, plus the overtime record), Rank card, Match history card (last 6:
  W/L/D, score, goals / saves / stalls, overtime, duration, MMR change),
  Mode records card (wins and losses per mode), Action stats card (shots,
  power shots, flip hits, aerials, assists), Rank
  goal progress bar, Coach card, Rival card,
  Reaction time card, Learning card, Maps card, Rank history card, Stall
  Chain Trainer card, Heatmap card, Last clip card, Milestones card (10
  Wins, 100 Wins, Regular, Veteran, 100 Goals, Goal Machine, Playmaker, The
  Wall, Win Streak, plus Hoops Win, Heatseeker Win, Volleyball Win and Hat
  Trick, plus Level 10, Level 25, Level 50, Season Pass Tier 20 and Tier
  40), Badges card (starter checklist and rank badges) and Actions (Copy
  Last Clip, Copy Stats, Copy Badges, Copy Last Match, Copy Week Report,
  Copy Progress, Reset Agent, Reset Stats).
- **About**: version and update check, Loader card, Last session card
  (stalls, best chain, goals, saves, shots, minutes, shots used, sessions
  saved), Recent sessions card (last 5 sessions with time, W/L, minutes
  and XP), Earnings card (total XP, Bolts, Pass XP, matches and the last
  match reward), Actions (Copy Loader, Copy Repo Link, Copy Session,
  Unload), Backup
  (Export All, Import All, Reset Player, Reset Agent, Copy Diag) and a Note card.

Keys: Auto Play (default `LeftShift`), Hide Panel (default `RightShift`),
Mini HUD (default `F2`), Warmup (default `F3`) and `End` to unload the
script. Drag the top bar to move the window. The window scales on small
screens, and the UI Scale slider in Tune changes it by hand. The top bar
shows a small version tag. Reset Stats and Reset Player ask first in a
dialog (Cancel / Reset).

New in 5.8.0:

- **Wraith UI polish + tab fix**: the tab buttons used to sit on top of each
  other at the same spot; now they line up side by side with sheet numbers.
  Active tab is an ink block with paper text and an accent bar; new crop
  marks, ledger rule, accent squares, footer sheet index, toggle `ON`/`OFF`
  labels with a sliding knob, integer slider readouts, ruler ticks, dropdown
  arrow flip and selected `▸` marker, keybind listening accent, button
  chevron slide and press state, dialog accent bar and toast rule.
  `tools/ui_lib_test.py` grows to 72 checks; preview PNGs redrawn.
- **Rank badge tracker**: Nitro, Velocity, Overdrive and Hyperdrive rank
  badges from the ranked labels and rank history; one `MILESTONE` toast per
  new badge; saved in `Stats.data.rankBadge`; shown in the new STATS
  **Badges** card, Copy Stats, Copy Badges, Copy Progress and Copy Diag.
- **Starter badge checklist**: Welcome, Tutorial Graduate, First Goal, First
  Win, First Save and Toolbox Opener from profile flags and stats; shown in
  the Badges card, Copy Progress, Copy Stats, Copy Badges and Copy Diag.
- **Overtime record**: `Stats.otRecord` / `Stats.otText` (`OVERTIME  2W 1L  ·  3 games`)
  on the Win rate card, Copy Stats and Copy Badges. New **Copy Badges**
  action in STATS.
- Tests: func_test 1801 checks (+50), ui_lib_test 72 checks (+32),
  ui_mount and the offline harness check the new lines; loader pinned to
  v5.8.0.

New in 5.7.0:

- **Wraith UI panel**: the WindUI dependency is gone. The panel is the
  hand-made match sheet library in `wraith-ui.luau`: paper, ink, one accent
  block, Oswald and Roboto Mono, flat toggles, sliders, dropdowns, keybinds,
  progress bars, dialogs and toasts. The mini HUD and the fallback notice
  match. See `docs/ui.md`.
- **Season rollover recap**: when the season id or end time changes, the
  season that just ended is saved (`Stats.data.lastSeason`, last 5 in
  `Stats.data.seasons`). STATS adds `LAST SEASON  level 14  ·  pass tier 20`
  and the panel toasts `SEASON RECAP ...` once.
- Tests: `tools/ui_lib_test.py` (40 checks) + func_test 1751 checks. Loader
  pinned to v5.7.0.

New in 5.6.0:
- **Top ball speed**: COACH appends `| ball top N m/s` through the new
  `Stats.ballTopText(hits, topBall)` when the best hit of the match sends the
  ball at 8 m/s or more (rounded). Match history stores `tb`; `Stats.matchLine`
  appends ` TB%d` and Copy Last Match adds `  TB N m/s` at 8+.
- **Agent glass pass**: the Home Agent card, Agent toggle, Reset Agent button,
  AGENT toasts and the `AGENT HOLD` queue strip use the midnight-indigo purple
  `#B06CFF` styling. AGENT toasts use the `bot` icon, the
  `Sidestrike Wraith  ·  Agent` title and at least 3.2 s on screen; plain
  toasts keep the adaptive `ACCENTS.toastDuration` timing.
- **Research round 2**: `docs/research.md` adds the confirmed 33-badge table
  (Rocket Shot 60 / Thunderbolt 80 / Sound Barrier 95 km/h, rank and starter
  badges), the NEW SEASON event window (Sat Jan 2 2027 19:00-20:00 UTC) and
  three buildable proposals.
- **GitHub Actions CI**: the workflow template at `docs/ci-workflow.yml`
  (plus `docs/ci.md`) runs `tests/check.py`, `tools/run_harness.py` and
  `tests/test_match_sim.py` on windows-latest after normalizing line endings;
  Luau 0.751 is fetched by the workflow. It installs as
  `.github/workflows/ci.yml` once the repo token has `workflow` scope.
- Tests: func_test grows to 1741 checks. Loader pinned to v5.6.0.

New in 5.5.0:
- **Flip reset counter**: the `fx` handler counts each `flipreset` event once
  per match and session. COACH adds `| flip resets N`; match history stores
  `fr` (shown as `FR N` in Copy Stats via `Stats.flipTotal` over the last
  20 matches); `Stats.matchLine` appends ` FR%d` and Copy Last Match adds
  `FR N`.
- **Empty-tank concessions**: rival goals count our boost at the moment of
  the concession; at 10 or less it counts as an empty-tank goal. Copy Coach
  adds `| conceded N (empty M)`, the Coach tip says
  `you conceded on an empty tank, keep 30% to get back`, and match history
  stores `ce` shown as `CE N`.
- **Goal speed record + speed badges**: our goals save best/last km/h in
  `Stats.data.speed`; Rocket Shot (60 km/h), Thunderbolt (80) and Sound
  Barrier (95) fire one MILESTONE toast each; COACH adds
  `| top goal N km/h`, history stores `gs` shown as ` GS%d` at 60+ and
  Copy Stats adds a `SPEED` line. Reset Stats clears it.
- Tests: func_test grows to 1722 checks. Loader pinned to v5.5.0.

New in 5.4.0:
- **Match sim car gravity fix**: `tools/match_sim.py` now uses car gravity
  9.81 m/s^2 in `step_car` and `jump_time_for_height` (`CAR_G`, matching
  Tuning.World.gravity and car gravityScale 1 / `jumpTimeForHeight` in
  sidestrike.luau); only the ball keeps 9.81 * 0.9. The gravity checks live
  in tests/test_match_sim.py (5 checks) and docs/sim-results.md adds a
  fresh 24-match-per-config table (safe, ai brain, no keeper, ground only,
  2v2 and 3v3).
- Tests: tests/test_match_sim.py adds 5 gravity checks. Loader pinned to
  v5.4.0.

New in 5.3.0:
- **Best win stat**: Copy Stats adds a `BEST WIN` line and Copy Diag adds
  `best win ...`, both from `Stats.bestWinText(Stats.data.matches)`.
  `Stats.bestWin(list)` scans the saved matches and picks the win with the
  highest goal margin (a tied margin goes to the higher score);
  `Stats.bestWinText` formats it as `4-1  ·  +3  ·  G3 S1` (plus `  MVP`
  when that match was an MVP) or `No wins yet`.
- **Midnight indigo glass**: the UI failure fallback is now a 336 x 100
  midnight indigo glass card (`#0A0E1A` fill, r12, `#283456` outline,
  blue-violet accent bar and brand tile) with the version heading, note,
  orange `UNLOAD` button and toast line. The mini HUD matches the glass
  look. Toasts now size their duration to the text through
  `ACCENTS.toastDuration`, `ACCENTS.toastLine` and `ACCENTS.seq`.
- **Research round**: docs/research.md adds the 5.2.0 research pass
  (December season schedule, market notes and four buildable proposals).
- Tests: func_test adds 12 checks (best win) and 10 checks (toast timing;
  1677 total), ui_mount covers both, render_ui4 redraws the fallback and
  mini HUD renders. Loader pinned to v5.3.0.

New in 5.2.0:
- **Auto Queue connection guards as pure helpers**:
  `Stats.queueGuard(ping, jitter, wasBad)` returns `(bad, event)` with
  hysteresis: pause at ping over 250 ms or jitter over 90 ms, resume only
  when ping is back at 180 ms or less and jitter at 60 ms or less. `event`
  is `paused`, `resumed` or empty, so the toasts fire once per transition.
  `Stats.rankedGuard(ping, jitter, ranked)` flags ranked queues above
  180 ms ping or 60 ms jitter. `manageQueue` uses both helpers.
- **Auto Queue off clears paused state**: turning Auto Queue off clears
  `queueBad`, `rankedBad`, `partySize` and `partyNames`, so the lobby
  status returns to `LOBBY` instead of staying `QUEUE PAUSED` after the
  line recovers. Turning Auto Queue back on queues again without a reload.
- Tests: func_test adds 16 checks (1655 total). The offline harness covers
  the guard reset and re-enable (`GUARDOFF`, `GUARDBACK`). check.py adds
  5.2.0 needles. Loader pinned to v5.2.0.

New in 5.1.0:
- **Autonomous Agent** (Toggles -> Agent, off by default): a small brain with
  no LLM that runs inside the bot loop. It observes ping, jitter, loss and
  win streaks, recent form and the weakest shot; decides one action per
  situation (pause queue, Tilt Guard, profile Safe / Defense / Aggro, Auto
  Queue on, Shot Trainer on the weak shot, or keep setup); acts on the bot
  settings and the queue; and learns from the next match result.
- **Learns from results**: each decision is saved as pending with its
  context and action. On match end it gets a reward (win 1, draw 0.5,
  loss 0) and updates `pol[context][action]` (n and sum). Value is
  `(s + 0.5) / (n + 1)`, starting at 0.5. The agent exploits the best value
  and explores a random action 25% of the time, so it keeps learning which
  action wins more in each situation. Memory is saved to disk.
- **Home Agent card**: `Agent: ON  ·  last: profile Defense  ·  why: form 1W 3L  ·  W  ·  decisions 12  ·  wins 8 (67%)`.
  The card updates from the step loop through `UI.setAgent`.
- **Queue hold and Tilt Guard**: while ping is bad the agent holds the
  queue for 2:00 (`AGENT HOLD 1:30` in Queue status, queue paused). On a
  tilt run it turns Tilt Guard on and pauses 10:00 once per loss run.
- **Reset Agent** button (Stats tab): clears the agent memory and pending
  decision. Copy Stats adds the agent line; Copy Diag adds `agent ...`.
- **Panel and renders**: Home adds the Agent card, Toggles adds the Agent
  toggle with a bot icon, Stats adds Reset Agent; new renders for Home,
  Toggles and About (Reset Agent in Backup).
- **Research note**: no new web search (daily limit); docs/research.md says
  which existing notes were used (docs/learning.md bandit, docs/agent.md).
- Tests: func_test adds 64 checks (1639 total). ui_mount checks the Home
  Agent card, the Agent toggle default off, Reset Agent and the Copy Stats
  agent line. check.py adds 5.1.0 needles and the agent default false.
  Loader pinned to v5.1.0.

New in 5.0.0:
- **New look: midnight indigo glass.** The panel theme and the renders
  moved from flat charcoal to a deep indigo palette with blue-violet
  accents, gradient brand tile, gradient active tab pill, accent ticks
  and letter-spaced section labels, card top highlights, gradient
  toggles, sliders and progress bars. New accent values: Blue `#4D9FFF`,
  Orange `#FF7A3D`, Green `#2BD576`, Purple `#B06CFF`. Destructive
  buttons use a warm gradient.
- **Cleaner progress bars**: the Win rate and Hit rate bars no longer
  repeat the percent in the title (the bar shows the percent label).
- **Design skills applied**: anti-slop-ui, impeccable, frontend-design,
  better-typography, better-colors, better-layout, ui-ux-pro-max and
  ui-design-principles (read from the Captain skills folder).
- **Research note**: no new web search (daily limit); docs/research.md
  says which notes and skills were used. WindUI stays as the library:
  it is the active, MIT, modern sidebar library picked in docs/ui.md.
- Tests: func_test 1575 OK (accent color checks updated to the new
  palette). ui_mount OK. check.py adds 5.0.0 theme needles. Loader
  pinned to v5.0.0.

New in 4.99.0:
- **Reaction line in Copy Stats and Copy Diag**: `Stats.reactText` is
  the pure text for the Reaction time card (used by `UI.setReact`);
  Copy Stats adds a `REACTION` line and Copy Diag adds `reaction ...`
  when reaction times were logged.
- **Reset Shot Stats button**: Train adds a Reset Shot Stats button
  under the Shot list. It clears every shot's hits, attempts and best
  and resets the card, hit rate bar and streak.
- **Tilt Guard note total when off**: the Toggles note now shows
  `Pauses so far: N.` also when the toggle is off.
- **Match line and history in Copy Stats and Copy Diag**:
  `Stats.matchLine` formats one match (used by the Match history
  card); Copy Stats adds a `HISTORY` line with the last 6 matches and
  Copy Diag adds `history ...`.
- **Research note**: no new web search (daily limit); docs/research.md
  says which existing notes were used.
- Tests: func_test adds 7 checks (1575 total). ui_mount checks the
  Reaction time card, Copy Stats REACTION and HISTORY lines and the
  Reset Shot Stats button. check.py adds 4.99.0 needles. Loader pinned
  to v4.99.0.

New in 4.98.0:
- **Match history opens newest first**: the panel used to show the 6
  oldest saved matches at open; `Stats.recentMatches(list, n)` builds
  the newest-first list and both the open render and `Stats.summary`
  use it.
- **Assists in match history and last match**: match records save
  assists (`a`); the Match history line adds ` A1` when the match had
  assists and `Stats.lastMatchText` (Copy Last Match, diag) adds
  `  A1`.
- **Tilt Guard note shows all-time pauses**: `Stats.tiltDesc` takes
  the total pauses as a 4th arg and adds ` Pauses so far: N.`; the
  step passes `Stats.data.tilts`.
- **Session card best chain**: the Home Session card adds
  `best chain x2` when the session has a stall chain
  (`Stats.sessionLive`).
- **Copy Diag last session line**: Copy Diag adds `last session ...`
  (`sessionCopyText`) when a session was saved.
- **Research note**: no new web search (daily limit); docs/research.md
  says which existing notes were used.
- Tests: func_test adds 9 checks (1568 total). ui_mount checks the
  Match history first line with assists. check.py adds 4.98.0
  needles. Loader pinned to v4.98.0.

New in 4.97.0:
- **All-time tilt pauses**: every Tilt Guard pause adds to
  `Stats.data.tilts`; the Copy Stats TILT line adds `  ·  total 5`
  (`Stats.tiltCopy` 5th arg) and Copy Diag `tilt guard` adds
  `total N`. Reset Stats clears it.
- **Copy Setup button**: Toggles adds a Copy Setup button under the
  Current Setup card. It copies `Stats.setupLine(CONFIG)` and shows
  `SETUP COPIED`.
- **Session card MVPs**: the Home Session card adds `mvps 1` when the
  session has one (`Stats.sessionLive`).
- **Coach line in Copy Stats and Copy Diag**: the last Coach text is
  saved in `state.lastCoachTxt`; Copy Stats adds a `COACH` line and
  Copy Diag adds `coach  ...` with `  |  ` between the two lines.
- **Week report header tilts**: the last 7 days header adds
  `  ·  T 2` when those days had Tilt Guard pauses.
- **Research note**: no new web search (daily limit); docs/research.md
  says which existing notes were used.
- Tests: func_test adds 5 checks (1559 total). ui_mount clicks Copy
  Setup and checks the COACH and total lines in Copy Stats. check.py
  adds 4.97.0 needles. Loader pinned to v4.97.0.

New in 4.96.0:
- **Session card kickoffs and assists**: the Home Session card adds
  `kickoffs 4/6` and `assists 1` when the session has them
  (`Stats.sessionLive`), the same fields the saved session record
  already kept. Copy Stats SESSION and Copy Diag `session live` get
  them too.
- **Copy Stats setup and warmup**: Copy Stats adds a `SETUP` line
  (`Stats.setupLine`) and a `WARMUP` line when a warmup was done
  (`Stats.warmupLastText`), the same lines Copy Diag already had.
- **Auto Queue done in Queue status**: when Auto Queue reaches its
  limit, the Queue status card shows `AUTO QUEUE 5/5  ·  DONE`
  (`Stats.autoQueueText` with the done flag).
- **Current Setup card shows Ground Only and Defense Only**: the
  Toggles Setup card now lists all main choices (Ground Only,
  Defense Only added).
- **Copy Diag last match line**: Copy Diag adds `last match ...`
  (`Stats.lastMatchText`).
- **Research note**: no new web search (daily limit); docs/research.md
  says which existing notes were used.
- Tests: func_test adds 5 checks. ui_mount clicks Copy Stats and
  checks the SETUP, WARMUP, SESSION and TILT lines, and the Setup
  card Ground Only / Defense Only text. check.py adds 4.96.0 needles.
  Loader pinned to v4.96.0.

New in 4.95.0:
- **Tilt pause in Queue status**: while Tilt Guard holds the queue,
  the Queue status card adds `TILT PAUSE 9:30` (`Stats.queueTilt`).
- **Auto Queue Limit in Queue status**: when Auto Queue is on and a
  limit is set, the Queue status card adds `AUTO QUEUE 3/5`
  (`Stats.autoQueueText`).
- **Mini HUD tilt countdown**: while Tilt Guard holds the queue, the
  mini HUD shows the time left instead of the W/L text and `TILT`
  instead of the win streak (`Stats.tiltClock`), so the pause shows
  with the panel hidden.
- **Copy Diag auto queue line**: Copy Diag adds `auto queue on/off
  matches N limit M`.
- **Research note**: no new web search (daily limit); docs/research.md
  says which existing notes were used.
- Tests: func_test adds 9 checks. check.py adds 4.95.0 needles.
  Loader pinned to v4.95.0.

New in 4.94.0:
- **Learning card values**: the Stats Learning card now shows the
  average value of ground and aerial from the bandit table, like
  `LEARNED 41 of 192 cells  ·  ground 58%  aerial 51%`
  (`Learn.avgs` and `Learn.summary`).
- **Learning in Copy Stats and Diag**: Copy Stats adds a LEARNING
  line and Copy Diag adds a `learning` line with the same summary.
- **Week report tilts**: the day record counts Tilt Guard pauses
  (`dd.t`) and each week report line adds `T 2` when that day had
  tilt pauses.
- **Research note**: no new web search (daily limit); docs/research.md
  says which existing notes were used.
- Tests: func_test adds 8 checks. check.py adds 4.94.0 needles.
  Loader pinned to v4.94.0.

New in 4.93.0:
- **New Session resets session W/L**: the ALL line in the stats
  summary keeps a session W/L (`S 3W 2L`); New Session now clears
  `Stats.sessionW` and `Stats.sessionL` along with the rest.
- **Last warmup on Train**: after a reload the Warmup card shows the
  last warmup summary (`WARMUP DONE ...`) through
  `Stats.warmupLastText` instead of the default text.
- **Setup and warmup in Copy Diag**: Copy Diag adds a `setup` line
  from `Stats.setupLine` (profile, rank preset, brain, humanizer,
  kickoff, auto queue, ground only, defense only) and a `warmup`
  line with the last warmup summary.
- **Setup line adds Auto Queue**: the Current Setup card in Toggles
  now lists Auto Queue too.
- **Research note**: no new web search (daily limit); docs/research.md
  says which existing notes were used.
- Tests: func_test adds 4 checks. ui_mount checks the Setup line and
  the New Session reset of session W/L. check.py adds 4.93.0
  needles. Loader pinned to v4.93.0.

New in 4.92.0:
- **Home Session card**: the Home tab has a Session card with the
  live session counters: W/L, goals, saves, stalls, landings, tilts
  and minutes (`Stats.sessionLive`, updated by `UI.setSession`).
- **Copy Stats session and daily lines**: Copy Stats adds a SESSION
  line and a DAILY line (with the day streak), so a copied stats
  dump shows the current session and today.
- **Diag session line**: Copy Diag adds `session live ...` with the
  session counters; the harness TILT phase checks it after 3 losses.
- **New Session resets the queue limit**: the New Session button
  clears the Auto Queue Limit count (`state.sessionMatches`) and the
  limit flag so the new session starts with a fresh queue limit.
- **Research note**: no new web search (daily limit); docs/research.md
  says which existing notes were used.
- Tests: func_test adds 3 checks. ui_mount checks the Home Session
  card text. The harness TILT line checks the diag session line.
  check.py adds 4.92.0 needles. Loader pinned to v4.92.0.

New in 4.91.0:
- **Kickoff Lab hint**: with 6 or more kickoffs and less than half
  won, the Kickoff Lab card adds "you lose the kickoff a lot, try
  another kickoff".
- **Tilt Guard live note**: the Tilt Guard row in Toggles now shows
  the live state: "Queue paused 9:30. Losses in a row: 3." while
  paused, "Losses in a row: 2." after a loss, or "Off now." when the
  toggle is off (`Stats.tiltDesc`).
- **New Session button**: About adds a New Session button. It saves
  the current session to the session list and starts a fresh one
  without unloading the script (`Stats.saveSession` and
  `Stats.blankSession`). Unload now uses the same save function.
- **Daily tilts**: the Daily line on Home adds "Tilts 1" when Tilt
  Guard paused the queue today (`Stats.dailyText`).
- **Research note**: no new web search (daily limit); docs/research.md
  says which existing notes were used.
- Tests: func_test adds 15 checks. ui_mount checks the Tilt Guard
  live note and the New Session button. check.py adds 4.91.0
  needles. Loader pinned to v4.91.0.

New in 4.90.0:
- **Session landings**: each aerial landing and each wheels down
  landing is counted per session and saved in the session record.
  The end of session line, Copy Session and About add
  `landings 4/5` when the session had landings.
- **Tilt pauses counted**: every Tilt Guard pause adds one to the
  session and the record. The session lines add `tilts 1` when the
  guard paused the queue.
- **Copy Stats TILT line**: Copy Stats adds a TILT line with the
  guard state, the loss run, the pause time left and the session
  tilts (`Stats.tiltCopy`).
- **Coach loss run tip**: after 3 losses in a row the Coach tip is
  "3 losses in a row, take a short break" before the other tips.
- **Aerial Lab landing hint**: with 4 or more landings and less
  than half on the wheels, the Aerial Lab card adds "you land
  upside down a lot, flip back after the hit".
- **Research note**: no new web search (daily limit); docs/research.md
  says which existing notes were used.
- Tests: func_test adds 16 checks. The harness TILT2 line checks the
  session tilt count (diag adds `tilts N`). check.py adds 4.90.0
  needles. Loader pinned to v4.90.0.

New in 4.89.0:
- **Tilt Guard timer**: when the 10 minute pause ends by itself the
  queue resumes and the panel shows `TILT GUARD  queue resumed`.
- **Coach tip function**: the match tip is now one small function
  (`Stats.coachTip`) with tests for every tip, so the tip order can
  not drift by accident.
- **Landing tip**: a match with 2 or more aerial landings and less
  than half on the wheels gives the tip "land on your wheels, flip
  back after the hit".
- **Coach landings**: the COACH line adds `landings 4/5 down` when
  the match had aerial landings.
- **Research note**: no new web search (daily limit); docs/research.md
  says which existing notes were used.
- Tests: func_test adds 19 checks (all coach tips plus the landing
  tip). The harness TILT phase adds the timer resume (TILT2 and
  TILTEND). check.py adds 4.89.0 needles. Loader pinned to v4.89.0.

New in 4.88.0:
- **Tilt pause in the panel**: while Tilt Guard holds the queue, the
  Live card status shows a countdown like `TILT PAUSE 9:30` instead
  of `LOBBY`.
- **Recent sessions assists**: each line in About "Recent sessions"
  adds `assists 2` when that session had assists.
- **Copy Stats**: adds an `AERIALS` line with the Aerial Lab text
  (bands, best lead and landings).
- **Toggles setup line**: the Setup card adds Kickoff and Tilt Guard.
- **Research note**: the daily web search limit was reached, so
  docs/research.md notes that this round builds on the sources
  already collected and adds no new claims.
- Tests: func_test adds 5 checks (Tilt status text and rounds, Recent
  sessions assists with and without assists). The harness TILT phase
  now also checks the `TILT PAUSE` status. check.py adds 4.88.0
  needles. Loader pinned to v4.88.0.

New in 4.87.0:
- **Tilt Guard**: new toggle in Toggles (off by default). After 3
  losses in a row it pauses Auto Queue for 10 minutes and shows
  `TILT GUARD  queue paused 10:00`. A win or turning the toggle off
  resumes the queue. The diag text adds a tilt guard line.
- **Aerial landings**: the Aerial Lab now counts aerial landings and
  how many landed with the wheels down (`landings 4/5 wheels down`),
  so the landing is measured like the hit rate.
- **Research review**: docs/research.md has the 4.87.0 search notes
  (Sidestrike Soccer Skills, Sidestrike Soccer Mechanics, GINX
  dribbling, Rocket Boost on Sideswipe) and why no new movement rule
  shipped.
- Tests: func_test adds 9 checks (Tilt Guard pause and text, Aerial
  Lab landings). The harness adds a TILT phase (3 losses pause the
  queue, turning the toggle off resumes) and prints tilt=True. check.py
  adds 4.87.0 needles. Loader pinned to v4.87.0.

New in 4.86.0:
- **Session assists**: the results screen assists now count in the
  session. The session summary, Copy Session and About "Last session"
  add `assists 2` when you had assists, and the saved session record
  keeps them.
- **Coach assists**: the COACH line adds `assists 2` when the match
  had assists.
- **Pass Lab (sim only)**: `match_sim.py --pass-lab` measures a team
  pass rule in 2v2. In 24 matches the brain config did worse with
  passing (4.79 to 3.88 goals for, 1.58 to 1.75 against), so the bot
  does not pass on purpose. It is kept as a sim option only.
- **Research review**: docs/research.md has the 4.86.0 search notes
  (Sidestrike Soccer Passing guide, NK Games Sideswipe guide 2026,
  148apps Duos guide, ExitLag Sideswipe tips) and why no pass or
  movement rule shipped.
- Tests: func_test adds 5 checks (session assists in summary and copy
  text, with and without assists). check.py adds 4.86.0 needles.
  Loader pinned to v4.86.0.

New in 4.85.0:
- **Boost Lab**: the bot now checks your boost on every touch. The
  Boost Lab card shows touches, touches that kept 30% boost or more,
  and touches that arrived empty (10% or less), with a short hint.
- **Reset Boost Lab**: new button in Stats to clear the Boost Lab.
- **Coach tip**: after a match with 2 or more empty arrivals the tip
  says "you arrived empty, keep 30% boost for the run back".
- **Copy Stats and Diag**: both add a BOOSTS line with the Boost Lab.
- **Research review**: docs/research.md has the 4.85.0 search notes
  (Sidestrike Soccer Boost Guide, Sideswipe Soccer Defense and Saves,
  Sideswipe Soccer Boost Economy and Aerials, Kickoffs guide) and why
  no new movement rule was added.
- Tests: func_test adds 6 checks (Boost Lab empty, counts, text good,
  empty hint, low keep hint, nil boost). check.py adds 4.85.0 needles.
  Loader pinned to v4.85.0.

New in 4.84.0:
- **Saved session kickoffs**: the saved session record now keeps the
  kickoff wins and losses, so About "Last session", Copy Session and
  Recent sessions show `kickoffs 3/4` after a reload too.
- **Recent sessions kickoffs**: each line in About "Recent sessions"
  adds `kickoffs 3/4` when that session played kickoffs.
- **Live Kickoff Lab card**: the Kickoff Lab card and the Kickoff
  dropdown in Tune now update while you play, not only after a reset.
- **Kickoff dropdown hint**: the Kickoff dropdown in Tune shows the
  current auto pick, like "Auto uses fake (75% in 4 kickoffs)".
- **Research review**: docs/research.md has the 4.84.0 search notes
  (GINX best 2v2 kickoffs, TechRaptor Sideswipe tips, Path of Botting
  movement, Synthar changelog) and why no new mechanic was added.
- Tests: func_test adds 7 checks (Recent sessions kickoffs, Kickoff
  dropdown hint empty, best, forced and simple only). check.py adds
  4.84.0 needles. Loader pinned to v4.84.0.

New in 4.83.0:
- **Session kickoffs**: the session summary (About "Last session", Copy
  Session and the session toast) now shows `kickoffs 3/4` when there
  are kickoff results in the session.
- **Ex-Gaussian reaction**: the jump reaction delay is now a normal
  part (-20 to +20 ms) plus an exponential tail (mean 30 ms), like real
  player reaction times (Vera: reaction time is a distribution).
- **Research review**: docs/research.md has the 4.83.0 search notes
  (Vera ex-Gaussian reaction time, Sidestrike Soccer kickoff guide and
  practice guide) and why the kickoff boost burst, delayed challenge
  and angled deflection were skipped.
- Tests: func_test adds 6 checks (session kickoffs in summary and copy
  text, ex-Gaussian reaction mean, tail cap and rare tail). check.py
  adds 4.83.0 needles. Loader pinned to v4.83.0.

New in 4.82.0:
- **Band-limited tremor**: the humanizer tremor is now smoothed noise
  (about 8 Hz) instead of white noise, and the amplitude drops by half
  at full stick (proprioceptive damping). It still only applies while
  the stick is in use and decays to zero when idle.
- **Research review**: docs/research.md has the 4.82.0 search notes
  (Vectree aim kinematics, SigmaDrift tremor damping, game-input-bypass
  OU tremor, Sidestrike Soccer 1v1 guide) and why keeper off the goal
  line and kickoff first touch were skipped.
- Tests: func_test adds 2 tremor checks (smooth, smaller at fast stick).
  check.py adds 4.82.0 needles. Loader pinned to v4.82.0.

New in 4.81.0:
- **Kickoff selector**: new Kickoff dropdown in Tune. Auto (default)
  uses the Kickoff Lab best rate; FAKE, GOLD or SIMPLE forces that
  kickoff on every kickoff. The Kickoff Lab card, the diag line and
  Copy Stats say `forced gold  ·  set Kickoff to Auto to use the best
  rate` when a kickoff is forced.
- **Research review**: docs/research.md has the 4.81.0 search notes
  (Sidestrike Soccer wiki ball control and 2v2 rotation, Mogz mechanics
  list, gamebot.ai variance) and why tempo control, wave dash, super
  jump, wall catch and shadow speed matching were skipped.
- Tests: func_test adds 2 checks (forced and Auto kickoff text), the
  harness forces Kickoff = GOLD and checks the action is GOLD KICKOFF.
  check.py adds 4.81.0 needles. Loader pinned to v4.81.0.

New in 4.80.0:
- **Humanizer hold spread**: the reaction hold is now right skewed like
  real players: mostly near the low end (80 to 111 ms normal) and 15%
  of the time an extra 0 to 38 ms, never over 150 ms. Low 60 to 110 ms,
  high 100 to 180 ms.
- **Coach line**: the COACH report adds `|  kickoffs 3/4` when there are
  kickoff results.
- **Copy Stats**: the copied stats text adds a `KICKOFFS` line.
- **Research review**: docs/research.md has the 4.80.0 search notes and
  the match_sim result for the Slow kickoff (0% against the sim rival,
  so the bot does not pick it; the sim keeps the row as a reference).
- Tests: func_test adds 2 hold spread checks. check.py adds 4.80.0
  needles. Loader pinned to v4.80.0.

New in 4.79.0:
- **Humanizer reaction hold**: when the stick target jumps to a new
  direction (more than 0.8), the stick stays where it was for a random
  80 to 150 ms before the smoothing starts (low 60 to 110 ms, high 100
  to 180 ms). This is the reaction time layer from the game-input-bypass
  humanizer. Off when Humanizer is off.
- **Humanizer toggle text**: now says "Adds human-like delay, stick
  curve and mistakes."
- **Research review**: docs/research.md has the 4.79.0 search notes
  (reaction hold adopted; exponential easing, overshoot and idle drift
  skipped with reasons).
- Tests: func_test adds 4 humanizer hold checks, the harness turns the
  Humanizer on and checks the bot still moves with no error. check.py
  adds 4.79.0 needles. Loader pinned to v4.79.0.

New in 4.78.0:
- **Kickoff Lab**: the bot now counts the next goal within 8 s after
  each kickoff, per kickoff strategy (FAKE, GOLD, PANCAKE, SIMPLE). The
  STATS tab has a new Kickoff Lab card ("goals 7/10 (70%)  ·  fake 4/5
  gold 2/3  ·  best fake") and a Reset Kickoff Lab button. The bot
  picks the kickoff with the best rate 2 of every 3 kickoffs and tries
  the other one on the third, so both keep getting data.
- **Coach tip**: when you lose more than half of 4 or more kickoffs,
  the COACH tip says "try another kickoff, you lose the kickoff often".
- **Diag line**: the diagnostic text now shows the kickoff line too.
- Tests: func_test adds 16 Kickoff Lab checks, the harness plays a
  kickoff win and a kickoff loss, match_sim has a new `--kick-lab`
  table. check.py adds 4.78.0 needles. Loader pinned to v4.78.0.

New in 4.77.0:
- **Stick smoothing**: with Humanizer on, the stick now moves toward
  the target along a short curve instead of snapping. A full reversal
  takes 2 ticks (about 0.07 s). High level is a bit smoother (0.42 per
  tick), low level is a bit faster (0.6 per tick). Off when Humanizer
  is off.
- **Research review**: docs/research.md has the 4.77.0 search notes and
  the match_sim results for boost feathering and fast aerial (both
  rejected, the current boost governor stays).
- Tests: check.py adds 4.77.0 needles. Loader pinned to v4.77.0.

New in 4.76.0:
- **Quality pass**: the bot no longer errors when a game field is missing
  for a moment. `decide` checks the car, the car body and the ball (shows
  `WAITING  game data` and sends nothing), `goalShape` checks the arena
  and the goal, and every car loop checks `w.cars` and `car.body`.
- **Last error clears**: when a step succeeds again, `state.lastError` is
  cleared, so the Game state card goes back to `OK` after a short error
  instead of staying `ERROR` forever.
- **Harness robustness**: the offline harness now nulls out 11 game
  fields one at a time (roster, state, profile, settings, mut, ball, car,
  arena, car body, session, client) and checks that step never errors.
- Tests: check.py adds 4.76.0 needles. Loader pinned to v4.76.0.

New in 4.75.0:
- **Auto Queue waits for the game**: Auto Queue no longer calls the queue
  while the client modules are empty (no profile, no remotes and no
  NetBridge client). It waits until the game is loaded, then queues.
- **Ranked guard**: ranked queue is stricter than casual. It pauses when
  ping is over 180 ms or jitter is over 60 ms (toast `RANKED PAUSED  ping
  200 ms` or `jitter 80 ms`), shows `QUEUE PAUSED` in the Live card, and
  resumes with `RANKED RESUMED` when the line is clean again. Casual
  keeps the 250 ms / 90 ms limits.
- **Harness**: checks the ranked guard (ping 200 ms -> no act, ping 42 ms
  -> `playRanked`) and the game ready guard (empty modules -> no act,
  modules back -> `playPublic`).
- Tests: check.py adds 4.75.0 needles. Loader pinned to v4.75.0.

New in 4.74.0:
- **Auto Queue connection guard**: Auto Queue no longer joins a new queue
  while the connection is bad. It pauses when ping is over 250 ms or
  jitter is over 90 ms, toasts `AUTO QUEUE PAUSED  ping 320 ms` (or
  `jitter 120 ms`), and the Live card shows `QUEUE PAUSED`. It resumes
  when ping is back to 180 ms or less and jitter to 60 ms or less, with
  the toast `AUTO QUEUE RESUMED`.
- **Harness**: the offline harness now checks the guard too: with ping
  400 ms Auto Queue sends nothing (`QUEUEBAD act=none`), with ping 42 ms
  it calls `playPublic` again.
- Tests: check.py adds 4.74.0 needles. Loader pinned to v4.74.0.

New in 4.73.0:
- **Bump counter**: the bot now reads the game `bump` fx event (car bump
  between two cars, ActionPredict.lua `carbump`). Every bump that involves
  your car counts for the match and shows in the COACH line as `bumps N`.
- **Coach tip**: when the rival bumps you 3 times or more in a match, the
  TIP says `keep space from the rival, you got bumped`.
- **Render**: the Coach card second line adds `bumps 2`.
- Tests: check.py adds 4.73.0 needles. Loader pinned to v4.73.0.

New in 4.72.0:
- **Aerial Lab per band**: each height band (`low`, `mid`, `high`) now has
  its own lead counts and its own best jump lead. The bot uses the band's
  best lead 2 of every 3 tries and explores the next one on the third.
  After each match it tunes every band by smoothed hit rate `(hits + 1) /
  (tries + 2)` and saves the result.
- **Card text**: the STATS `Aerial Lab` card now shows the lead per band:
  `lead low 0 s  ·  mid +0.08 s  ·  high 0 s  ·  games 3`.
- Tests: func_test adds 8 per band checks (1407 total). check.py adds
  4.72.0 needles. Loader pinned to v4.72.0.

New in 4.71.0:
- **Aerial Lab polish**: the STATS card now shows the hit rate in percent
  (`hits 5/9 (56%)  ·  low 2/4  mid 3/4  high 0/1`) and the saved table is
  repaired on load (bad numbers, missing bands or leads, negative tries).
- **Course and showcase toasts**: the bot now says `COURSE  map test run,
  the bot waits` and `SHOWCASE  the bot waits` when the game opens a map
  test run or a showcase, the same way it already does for freeplay and
  drills. The Game state card adds `course` and `showcase`.
- Tests: func_test adds 7 Aerial Lab checks (1399 total). check.py adds
  4.71.0 needles. Loader pinned to v4.71.0.

New in 4.70.0:
- **Aerial Lab**: new STATS card that shows aerial hits and tries per
  height band (`low` under 4 m, `mid` 4 to 8 m, `high` over 8 m) and the
  best jump lead. The bot tries three jump leads (`-0.08 s`, `0 s`,
  `+0.08 s`): it uses the best lead 2 of every 3 tries and explores the
  next one on the third, so every lead keeps getting data. After each
  match it picks the best lead by smoothed hit rate `(hits + 1) /
  (tries + 2)` and saves it in the stats file.
- **Reset Aerial Lab**: new button in STATS Actions that clears the bands
  and the tuned lead.
- **Match simulator**: `python tools/match_sim.py --aerial-lab --matches 12`
  runs the three leads and prints tries, hits, hit rate and the best lead.
  In the sim the `0 s` lead wins (97% hits), `+0.08 s` is worse (82%).
- **Diagnostics**: `diag()` adds the Aerial Lab line.
- Tests: func_test adds 26 Aerial Lab checks (1392 total). check.py adds
  4.70.0 needles. Loader pinned to v4.70.0.

New in 4.69.0:
- **Docs and text pass**: README, docs and CHANGELOG checked for version
  4.68.0, the Game state card, the new toasts and the load crash fix, all
  in basic English. Panel and toast texts checked for typos.
- **Toast text**: `BAD RUN: AGGRO DOWN` is now `BAD RUN  aggro down`, the
  same style as the other toasts (label, two spaces, short note).
- **README tests**: the test list and the file list now include the
  offline harness (`tools/run_harness.py`, `tools/offline_harness.lua`),
  and the match test steps explain how to read the Game state card.
- Tests: check.py adds 4.69.0 needles. Loader pinned to v4.69.0.

New in 4.68.0:
- **Game state card**: the Home `Game state` card now has a status in the
  title (`Game state  ·  OK`, `WAIT` or `ERROR`) and a green OK pill in the
  render. The line shows `session match  ·  state Play  ·  world ok  ·
  car ok  ·  ball -0.5 1.5` plus `queue`, `party N`, `tourney`, `afk`,
  `rejoin` and `last error ...` when they apply.
- **Party invite toast**: the bot listens to the game `partyInvite` event
  and toasts `PARTY INVITE  <name>` (or `PARTY INVITE  someone invited
  you` when the name is missing).
- **Harness end to end**: `tools/run_harness.py` now covers the whole auto
  play path, not only the load: it checks that the bot drives toward the
  ball on the other side (60/60), drives back when the ball is on our side
  (60/60), stops when Auto Play is off (0 moved), stops during the Goal
  phase (0 moved), calls `playPublic` for Auto Queue in the lobby, re-hooks
  `Controls.sample` when the game replaces it, and gives `Controls.sample`
  back on stop.
- Tests: check.py adds 4.68.0 needles. Loader pinned to v4.68.0.

New in 4.67.0:
- **Load crash fixed**: `pushCmd` and `step` were functions with fields
  (`pushCmd.fire`, `step.clock`). Luau does not allow fields on functions,
  so 4.55.0 to 4.66.0 failed at load. `pushCmd` is now a callable table and
  the step clock lives in `state.stepClock`.
- **Step error capture**: the Heartbeat loop now saves the exact error in
  `state.lastError` and warns `step error: ...` once, instead of failing
  silent inside `pcall`.
- **Game state line**: the Home panel has a new `Game state` card that
  shows `game ok  ·  session match  ·  state Play  ·  world ok  ·  car ok
  ·  ball x y` and the last error. `getgenv().SidestrikeWraith.diag()`
  returns the same text for the console.
- **Hook check**: every 2 s the bot checks that `Controls.sample` is still
  its hook and re-hooks it if the game replaced it (warns once).
- **Init notice**: if the game modules are not ready, the bot warns and
  shows a small notice with the exact error for 12 s.
- **Empty modules warning**: if ClientState and NetBridge have no data
  after 12 s, the bot warns once.
- **Offline harness**: `tools/offline_harness.lua` + `tools/run_harness.py`
  run the real script in a mock Roblox sandbox with a fake 1v1 match and
  check that the bot moves, jumps and re-hooks.
- Tests: check.py adds 4.67.0 needles. Loader pinned to v4.67.0.

New in 4.66.0:
- **No rewards toast**: when a match ends with no reward and it was not
  ended early or finished by a bot, the bot toasts `NO REWARDS  no toolbox
  this match` (ResultsScreen.lua "No Rewards This Match" / "No Toolbox").
- **Freeplay reset hint**: the freeplay toast now says `FREEPLAY  practice
  is waiting for you  ·  reset car and ball in the game menu`
  (ClientHUD.lua "Reset Car And Ball").
- **UI**: the Stats render Coach card shows a second line with `event pts
  190  ·  dodges 4  ·  power 2  flip 5`, same as the panel Coach line.
- Tests: check.py adds 4.66.0 needles. Loader pinned to v4.66.0.

New in 4.65.0:
- **Match drop toolbox**: a normal toolbox drop now says `TOOLBOX  match
  drop` (ResultsScreen.lua "Match Drop").
- **Freeplay toast**: when freeplay starts the bot toasts `FREEPLAY
  practice is waiting for you` once (ClientHUD.lua "Practice Is Waiting
  For You").
- **Drill toast**: when the game's own drill starts the bot toasts `DRILL
  retry shot is in the game menu` once (ClientHUD.lua "Retry Shot").
- **UI**: the Home render shows the active Freeplay card with the new
  `No clock  ·  No score` labels.
- Tests: func_test adds the match drop label (1366 checks). check.py adds
  4.65.0 needles. Loader pinned to v4.65.0.

New in 4.64.0:
- **Ranked tag in the live status**: matchTag returns `RANKED` when
  session.ranked is true (ClientHUD.lua session.ranked).
- **Replay hint**: the replay status now says `REPLAY  2 - 1  ·  Stop
  Watching skips` (ClientHUD.lua "Stop Watching").
- **Spectate toast**: when you start watching a match the bot toasts
  `WATCHING  you are watching this match` once (ClientHUD.lua "You Are
  Watching This Match").
- Tests: func_test adds the ranked tag and replay hint (1366 checks).
  check.py adds 4.64.0 needles. Loader pinned to v4.64.0.

New in 4.63.0:
- **Ranked leave warning**: the Queue Type dropdown now says `Leaving
  ranked counts as a loss.` (ClientHUD.lua "Leave (Counts As A Loss)" for
  ranked matches).
- **Map fallback**: the You card Map line falls back to the freeplay map
  id in ClientState.session.map when arenaId is empty (ClientHUD.lua
  refreshMapBtn).
- **Pause toast**: when the pause menu opens during a match the bot
  toasts `PAUSED  the match keeps running for everyone else` once
  (ClientHUD.lua PauseNote).
- Tests: func_test adds the session map fallback (1364 checks). check.py
  adds 4.63.0 needles. Loader pinned to v4.63.0.

New in 4.62.0:
- **Scorer title and streak in the goal toast**: when another player
  scores, the goal toast now adds their roster title and win streak
  (`GOAL  95 km/h  ·  OTHER TEAM  ·  Ana  ·  Champion  ·  streak 3`,
  ClientHUD.lua ScoredBy: roster[slot].title.text and roster[slot].streak).
- **Forfeit vote loss note**: the forfeit vote toast now says `leaving
  counts as a loss` (ClientHUD.lua "Leave (Counts As A Loss)").
- **Daily toolbox reset toast**: when the daily toolbox cap is reached,
  the bot remembers the reset time and toasts `DAILY LIMIT  toolbox reset
  ready` once it passes (ResultsScreen.lua "Daily Limit Has Reset").
- **Freeplay card**: adds `No clock  ·  No score` (ClientHUD.lua freeplay
  HUD labels).
- **UI**: the Home render shows the You card extras (title, VIP, owned,
  equipped) and the season end line in the Game profile card.
- Tests: func_test adds the scorer title/streak, forfeit note and freeplay
  labels (1361 checks). check.py adds 4.62.0 needles. Loader pinned to
  v4.62.0.

New in 4.61.0:
- **Daily toolbox limit reset**: when the match reward hits the daily
  toolbox cap, the reward toast now says `TOOLBOX  daily limit  ·  resets
  in 5h 12m` (ResultsScreen.lua: 86400 - server time % 86400).
- **Drill, course and showcase guard**: Auto Play stays off while the
  game's own drill, course or showcase is active (ClientState.drill,
  course, showcase, ClientHUD.lua drillOwns / showcase).
- **Dodge count in COACH**: the fx listener counts your dodges (fx
  "dodge", slot arg 5, ClientWorld.lua u385.dodge) and the COACH line
  adds `dodges 4`.
- Tests: func_test adds the daily limit reset time (1353 checks).
  check.py adds 4.61.0 needles. Loader pinned to v4.61.0.

New in 4.60.0:
- **Mode word goal toast**: in Hoops and Volleyball the goal toast now
  shows the mode word from Modes.lua instead of hiding: `BASKET!  ·  YOUR
  TEAM`, `POINT!  ·  YOU`, `BASKET!  ·  OWN GOAL` (ClientHUD.lua goal
  phase). Soccar keeps `GOAL  95 km/h`.
- **Event points in COACH**: the fx listener counts the game's event
  points for your plays (aerial 20, fliphit 30, powershot 40, save 50,
  goal 100, CarBallConfig.Points / ActionPredict.lua) and the COACH line
  adds `event pts 190`.
- Tests: func_test adds the mode word goal toast (1350 checks). check.py
  adds 4.60.0 needles. Loader pinned to v4.60.0.

New in 4.59.0:
- **Premium pass hint**: when the season pass is not premium and still
  running, the bot shows `PREMIUM PASS  tier 12 rewards waiting` once per
  session (profile.premium, profile.running, profile.tier, HomeScreen.lua
  Premium Would Have Given You).
- **Profile fallback**: the Game profile card reads profile.tier,
  profile.premium and profile.running when profile.season is missing
  (HomeScreen.lua uses those top-level fields too).
- **Touch setting**: the Game settings extras line adds the touch
  controls flag: `Goal flashes on  ·  Freeplay music off  ·  Lock stick
  off  ·  Air roll off  ·  Touch off` (ClientState.settings.touch).
- **Smaller top-level code**: RANKS and RANK_GOALS moved inside makeUI
  and VOLLEY_CLEAR_Y inlined, to stay under the Luau register limit.
- Tests: func_test adds premiumPassText and the touch flag (1346 checks).
  check.py adds 4.59.0 needles. Loader pinned to v4.59.0.

New in 4.58.0:
- **Season end line**: the Game profile card and COPY PROGRESS add the
  season timer from profile.season.endsAt and profile.season.running
  (HomeScreen.lua Ends In / Season Ended): `Season ends in 12d 4h` or
  `Season ended`.
- **VIP perk in the You card**: when profile.perks.shopplus is true
  (HomeScreen.lua VIP offer, +25% XP) the You card adds `VIP +25% XP`.
- **Camera zoom clamp**: the Game settings card clamps camZoom to the
  game range 0.8..1.4 (ClientState.CAM_ZOOM_MIN / CAM_ZOOM_MAX).
- **Smaller top-level code**: KEYS and DRILLS moved inside makeUI and the
  unused SIZES table removed, to stay under the Luau register limit.
- Tests: func_test adds seasonEndText, the VIP line and the zoom clamp
  (1343 checks). check.py adds 4.58.0 needles. Loader pinned to v4.58.0.

New in 4.57.0:
- **More Game settings**: the Game settings card adds a sixth line:
  `Goal flashes on  ·  Freeplay music off  ·  Lock stick off  ·  Air roll
  button off` (goalFlashes, freeplayMusic, lockJoystick, rollButtonAir).
- **Double bolts note**: when the results screen offers Double Bolts
  (profile.stats.doubleBolts > 0, ResultsScreen.lua refreshDouble), the
  bot shows `DOUBLE BOLTS  ready  ·  120` once per match with the price
  from profile.shop.prices.double_bolts.
- **GO! and FULL TIME toasts**: the bot shows `GO!` when the match phase
  goes from Countdown to Play and `FULL TIME` when it reaches End, like
  ClientHUD.lua.
- **Smaller top-level code**: the one-line dbOu helper is inlined to stay
  under the Luau register limit.
- Tests: func_test adds doubleBoltsText and the sixth settings line (1333
  checks). check.py adds 4.57.0 needles. Loader pinned to v4.57.0.

New in 4.56.0:
- **Lost streak toast**: when the game profile has a lost win streak
  (profile.stats.lostStreak >= 2, HomeScreen.lua offerStreakRestore), the
  bot shows `STREAK LOST  3 wins  ·  restore 120` once per value, with the
  restore price from profile.shop.prices.streak_restore.
- **Inventory in the You card**: the You card now shows how many items
  you own and have equipped (`12 owned  ·  3 equipped`, profile.owned and
  profile.equipped, ClientState.lua owned/equipped).
- **Goal scorer name**: the goal toast adds the scorer name from the
  roster (`GOAL  95 km/h  ·  YOUR TEAM  ·  Ana`, ClientHUD.lua Scored By),
  except for your own goals and own goals.
- **Starter hint toast**: `TUTORIAL  not done yet` when profile.tutorialDone
  is not true, or `TOOLBOX  first one waiting` when the tutorial is done,
  profile.openedToolbox is false and a toolbox is waiting (profile.drawTier
  or profile.crates, ClientMenu.lua firstToolboxWaiting).
- **Smaller top-level code**: neutral, mirror and fire moved onto pushCmd
  to stay under the Luau register limit.
- Tests: func_test adds lostStreakText, ownedText, starterHintText and the
  goal scorer name (1329 checks). check.py adds 4.56.0 needles. Loader
  pinned to v4.56.0.

New in 4.55.0:
- **Player title and Not Saved in the You card**: the You card now shows
  the game profile title (`Title Champion`, profile.title via
  LocData.title, ClientMenu.lua) and `Not saved` when profile.persistent
  is false.
- **Join gift toast**: the bot watches profile.joinGift (item id,
  HomeScreen.lua showJoinGift) and shows `JOIN GIFT  <item name>` once per
  gift (LocData.item), or `JOIN GIFT  ready` when the name is not loaded.
- **Audio line in Game settings**: the Game settings card adds a fifth
  line: `Audio 100%  ·  Music 100%  ·  Goal 100%  ·  Pin 100%  ·  Match
  music on` (volume, musicVol, goalVol, pinVol, matchMusic).
- **Party names**: the Queue status party wait line now lists up to four
  party member names: `PARTY OF 3 (Ana, Bob, Cy)  ·  waiting for leader`.
- **Smaller top-level code**: warmup times in one WARMUP_T table, volley
  clear height in VOLLEY_CLEAR_Y, step clock on step.clock, FPS window,
  stop flag and job id in conns, remotes and loader command inlined, to
  stay under the Luau register limit.
- Tests: func_test adds youExtraText, joinGiftText, partyNames, party
  wait names and the audio line (1315 checks). check.py adds 4.55.0
  needles. Loader pinned to v4.55.0.

New in 4.54.0:
- **Game settings card**: the Tune page has a new Game settings card with
  the game's own settings (ClientState.settings): camera mode, zoom,
  smooth, side, aim, roll, stick roll, jump boost, effects, low fx, shake,
  goal fx, music, quick chat, popups, trades and help. It refreshes when
  the game settings change.
- **Freeplay card and infinite boost**: the Home page has a new Freeplay
  card with the freeplay state (ClientState.localSim, localUnlimited,
  freeplayGoals): `Freeplay  ·  Infinite boost  ·  Goals on` or `Not in
  freeplay`. In freeplay with infinite boost the bot skips the boost tank
  and the 30% reserve, so practice aerials use boost freely.
- **Own goal toast**: the goal toast says `GOAL  95 km/h  ·  OWN GOAL`
  when the scorer slot is not in the roster (scorerSlot 0 or nil), the
  same rule ClientHUD.lua uses for its Own Goal caption.
- **Interp line**: the Server card adds the game's interpolation delay
  (`Interp 85 ms`, ClientState.interp, 0.055..0.16 s).
- **Toolbox pick toast**: the bot listens to the game's `cratePick` event
  (ClientState.lua: { ok, kind, id, dupe }) and shows `TOOLBOX  new item`,
  `TOOLBOX  duplicate` or `TOOLBOX  crate`.
- **Private match tag**: the Live card tag adds the party code, bots
  on/off and the bot level (session.code, session.botFill, session.botSkill,
  ClientMenu.lua): `PRIVATE  ·  ABC123  ·  bots on  ·  Hard`.
- **Shot Trainer**: the hit fx `powershot` and `fliphit` (ClientWorld.lua
  u385) now confirm a shot too, like `critical` and `dodgehit`.
- Tests: func_test adds own goal, cratePickText, gameSettingsText,
  freeplayText, interpText, botSkillName, private match tag and the
  powershot / fliphit acts (1300 checks). check.py adds 4.54.0 needles.
  Loader pinned to v4.54.0.

New in 4.53.0:
- **Reward drops in the toast**: the match reward toast now shows the
  bolt boosts (`BOOST +12`), the toolbox (`TOOLBOX +1`, `TOOLBOX  first
  win` or `TOOLBOX  daily limit` when the daily cap is reached), extra
  toolboxes (`TOOLBOXES +2`) and a blueprint (`BLUEPRINT +1`) from the
  game results (ResultsScreen.lua reward.crate, crateWhy, extraCrates,
  blueprint, bonusCoins). Bolt boosts now count in the lifetime Bolts
  total and the last reward line.
- **Save toast**: the bot listens to the game's `save` fx event
  (ClientWorld.lua u385.save: "save", slot) and shows `SAVE  big block`
  for your own save, `SAVE  teammate` for a teammate and `SAVE  rival`
  for an opponent.
- **Server notices**: the bot listens to the game's `notice` event
  (ClientState.lua: text, kind) and shows `NOTICE  <text>` or
  `BADGE  <text>` for badge notices.
- **Admin announcements**: the bot listens to the game's `announce`
  event (ClientState.lua: { text, name }) and shows
  `ANNOUNCE  Admin: <text>`.
- **Ranked ranks line**: the Queue page has a new Ranked ranks card with
  your rank in every ranked queue (ClientState.profile.ranked keys 1, 2,
  3 and m, ClientMenu.lua): `1V1 APEX I  ·  2V2 HYPERDRIVE III  ·  3V3 -  ·
  MUTATORS -`. It refreshes with the game profile.
- Tests: func_test adds the reward drops, saveText, noticeText,
  announceText, rankEntryLabel and rankedRanksText (1274 checks).
  check.py adds 4.53.0 needles. Loader pinned to v4.53.0.

New in 4.52.0:
- **Hit stats from the game**: the bot now listens to the game's own `hit`
  fx event (ActionPredict.lua onTouch: x, y, approach speed, ball speed,
  slot, angle, only for hits over 8 m/s). The Coach line adds
  `hits 5  top 38 m/s` with the hit count and the top approach speed of
  the match, and the Shot Trainer counts a hit when the game fires `hit`
  after the shot starts, so fast touches count even when the car is not
  close to the ball.
- **Flip reset confirmation**: the bot also listens to the game's
  `flipreset` fx event (CARNET_LocalPlay.lua on the car ballreset event,
  Vehicle.applyBallReset). A stall reset now counts when the jump / dodge
  counters come back or when the game confirms the reset, counted once
  in a 0.25 s window, so the stall chain and the STALL CHAIN shot trainer
  are more reliable.
- **Flip shot confirmation**: the Shot Trainer also accepts the game's
  `critical` (dodge shot) and `dodgehit` (jump shot) fx events
  (ActionPredict.onActionShot). FLIP SHOT, GOLD SHOT, WHITE SHOT,
  DRIBBLE FLICK, PURPLE SHOT, STALL TO GOLD and STALL TO PURPLE now
  confirm with them.
- **Rival card title and streak**: the Rival card shows the rival's
  roster title and streak next to the name (ClientHUD.lua roster:
  title.text, streak), for example `RIVAL  shadow  ·  Rookie  ·
  streak 3  ·  3 goals (1 high)  ·  2W 1L`.
- **Tutorial guard**: the bot does not auto play in the tutorial session
  (ClientState.session.tutorial, ClientState.isTutorial) and the Live
  card shows TUTORIAL while auto play is off there.
- **Goal toast YOU**: when the local player touched the ball last and the
  local team scored (CARNET_LocalPlay goal fx scorerSlot), the goal toast
  says `GOAL  95 km/h  ·  YOU` instead of YOUR TEAM.
- Tests: func_test adds hitText, stallReset, titleCase, the rival title
  and streak, the tutorial session state, the YOU goal toast and the
  critical shot acts (1246 checks). check.py adds 4.52.0 needles.
  Loader pinned to v4.52.0.

New in 4.51.0:
- **Results screen next action**: Auto Queue now does the same as the game's
  results button (ResultsScreen.lua setButtons). Private matches click
  Rematch when the host can start one and wait for the host otherwise (no
  more leaving the party to queue public). Party followers wait for the
  party leader. Tournaments stay on the results screen (Back To Bracket)
  instead of leaving the bracket. Match server still clicks Next Match,
  ranked still queues ranked (mutators sends the mutators flag) and casual
  still queues the same mode and size. The Live card action shows REMATCH,
  NEXT MATCH, QUEUE, WAITING FOR HOST, WAITING FOR LEADER or BACK TO
  BRACKET while in results.
- **Replay and pause status**: the Live card now shows `GOAL  2 - 1  ·
  YOUR TEAM` during the goal lead and `REPLAY  2 - 1` only while the game
  is really playing the replay (ClientState.replaying), with the action
  GOAL or REPLAY. When the pause menu, help or settings is open the status
  shows PAUSED and the action MENU OPEN (the game keeps running for
  everyone else).
- **Ping too high warning**: the Server card and the mini HUD now show the
  game's own net RTT when it is too high to play (ClientState.netLive and
  netRtt over 0.3 s, ClientHUD MAX_RTT): the Server card shows
  `Ping 320 ms  ·  Too high to play` and the mini HUD ping shows the RTT
  in orange.
- **Minigames queue label**: when the game queue has more than one mode
  (queue.modes, QueueStrip.lua playlistName), the Queue status shows
  `MINIGAMES 1V1/2V2` instead of the single mode name.
- **Starter help and boost power**: the Mutators card shows Starter help
  (mut.starterHelp, World.lua starterStep). The aerial jump timing
  (jumpTimeForHeight and aerialJumpLead) now scales with the Boost power
  mutator (boostStrengthScale, Vehicle.lua tickBoost), and the boost
  governor skips boost when the car already moves at 22 m/s or more along
  the boost direction (maxBoostSpeed 2200 UU/s, 0.8 stick + 0.2 car
  forward), so no boost is wasted.
- Tests: func_test adds nextQueueAction, netWarnMs, pingText, boostAlong,
  the replaying phase status, the minigames queue label, Starter help and
  the boost power jump timing (1219 checks). check.py adds 4.51.0 needles.
  Loader pinned to v4.51.0.

New in 4.50.0:
- **Car speed per mode**: the bot now uses the real car top speed from the
  vehicle preset (Tuning.VehicleVariants). Standard is 1450 UU/s (14.5 m/s);
  medpace, used by hoops and volleyball, is 1725 UU/s (17.25 m/s). The plan
  search reach estimate, the "beaten to the ball" check and the sideways
  aerial jump limit all scale with it, so in hoops and volleyball the bot
  goes for balls it can really reach and stops giving up on balls it can win.
- **Replay, spectating and test drive safety**: auto play now stays off
  during a replay (session.replay), while spectating (session.spectating),
  in test drive (session.testDrive) and in practice (state.practice). The
  Live card shows REPLAY, SPECTATING, TEST DRIVE, FREEPLAY or PRACTICE and
  the action shows WATCHING for replay and spectating.
- **Match tag in the Live card**: private matches show `PRIVATE  2 - 1  1:12`,
  tournaments show `TOURNAMENT  ...` and practice shows `PRACTICE` (no
  score or clock). The countdown never shows 0 (same as the game HUD).
- **Goal speed toast**: the bot listens to the game's goal event (fx "goal",
  speed in m/s) and toasts `GOAL  95 km/h  ·  YOUR TEAM` (or OTHER TEAM).
  Hidden in hoops and volleyball, same as the game HUD.
- **Game profile win rate**: the Game profile card and Copy Stats now show
  the win rate next to the wins (`30 wins (63%)`).
- **Reward balance**: the reward toast now ends with the new bolt balance
  (`Balance 1250`) from the results screen.
- **You card live mode and clock**: the You card shows the mode of the match
  you are in (live mode) instead of the queued mode, and the Live card no
  longer repeats the clock when the title already shows it.
- Tests: func_test adds carSpeed, searchPlan bounds.speed, aerialJumpLead
  speed, matchTag, sessionState, goalSpeedText, the win rate, the reward
  balance and the countdown clamp (1163 checks). check.py adds 4.50.0
  needles. Loader pinned to v4.50.0.

New in 4.49.0:
- **Live match phases**: the Live card now shows what happens between
  plays: `KICKOFF  3  ·  0 - 0` during the countdown (phaseEnd - server
  time), `GOAL  2 - 1  ·  YOUR TEAM` (or OTHER TEAM) when a goal is
  scored, `REPLAY  2 - 1` during the goal replay and `FULL TIME  2 - 1`
  at the end. The action shows GET READY, GOAL, REPLAY or FULL TIME.
  Two toasts warn before the end: `30 SECONDS  push for the goal` and
  `10 SECONDS  last push` (once per match, not in overtime).
- **Mutators card and boost reserve**: the Mutators card now shows the
  flag rules too: Car bumps (carCollision), Ball cube / Ball puck (ball
  shape), Seek (heatseeker ball) and Goal lock (no boost or jump inside
  your goal). The boost reserve now scales with the mutator tank in
  every boost check (keeper jump, keeper boost, plan boost and the
  fallback), not only in the main governor.
- **Forfeit vote toast**: when a teammate starts a forfeit vote the bot
  toasts `FORFEIT VOTE  1/2  ·  open the menu to vote` (once per vote,
  from the game's forfeit event).
- **Queue follower note**: when the party leader queued and you are a
  follower, the Queue status line ends with `leader queued`.
- **You card map**: the You card on HOME now shows the current map
  (`Map STANDARD`, `Map HOOPS`, `Map VOLLEY` or `Map CUSTOM` from
  ClientState.arenaId / customMap). Stats.record also falls back to
  session.ranked when the result has no ranked flag.
- Tests: func_test adds phaseStatus, forfeitText, mapLabel, the new
  mutator flags, the follower queue line and the ranked fallback
  (1125 checks). check.py adds 4.49.0 needles. Loader pinned to v4.49.0.

New in 4.48.0:
- **Ping jitter**: the Server card now shows Jitter (ms) from the game's
  own snapshot window (ClientState.jitterWindow, the same spread the game
  uses to widen its interp buffer, 0.055 to 0.16 s). The aim lead adds
  half the jitter (up to 0.08 s) on top of half the ping, so the ball
  prediction stays on time on a shaky connection. The mini HUD ping turns
  orange when ping is over 120 ms or jitter is over 60 ms.
- **Rank result notes**: after a ranked match the toasts now show the new
  MMR total with the change (`MMR  1459  +18`) and the loss notes from
  the results screen: `LOSS REDUCED  teammate left`, `UNDERDOG BONUS`,
  `LOSS REDUCED  top scorer`, `LOSS REDUCED  top scorer, lower rated
  team` and `LOSS REDUCED  lower rated team`.
- **Game profile stats**: the Game profile card and Copy Stats now show
  wins, goals, assists, saves and shots from profile.stats next to the
  win streak and matches (`Win streak 3  ·  48 matches  ·  30 wins  ·
  120 goals  ·  40 assists  ·  25 saves  ·  210 shots`).
- **Mutator boost reserve**: the boost reserve scales with the mutator
  tank size (Vehicle.lua maxBoostScale: 100 * scale fuel, or infinite
  below 0). A 50% tank keeps 15 fuel (5 near the ball), a 200% tank
  keeps 60 (20 near the ball), so the bot does not starve or waste boost
  in mutator matches.
- **Shot Trainer game acts**: the bot listens to the game's own fx act
  events (ActionPredict.lua: aerial needs 0.35 s in the air, ball speed
  over 30 and ball y over 10 studs; fliphit and powershot come from a
  flip hit). AERIAL, CEILING SHOT and BACKBOARD count a hit when the game
  awards aerial; FLIP SHOT, GOLD SHOT, WHITE SHOT and DRIBBLE FLICK when
  it awards fliphit or powershot; PURPLE SHOT accepts any of the three.
  The touch check still works as a fallback.
- Tests: func_test adds pingJitter, netLead, boostReserve, fxActNames,
  fxActHit, the rank result notes and MMR total, and the full game
  profile record (1098 checks). check.py adds 4.48.0 needles. Loader
  pinned to v4.48.0.

New in 4.47.0:
- **Volleyball net**: the net is a ball-only wall at x = 0 up to 8.225 m
  and the ball radius is 1.5 m, so the ball must cross above 9.725 m.
  From your own side the bot now aims a lob over the net (volleyLob scans
  hit angles so the ball clears the wall and lands on their floor) and
  shows NET POP; on their side it spikes down at their floor (SPIKE).
  When the ball is already going over the net on its own, the bot lets
  it go (LET IT GO) instead of touching it. The keeper block is off in
  volleyball so the lob plan saves the ball.
- **Aerial jump timing**: the jump now uses the ball height
  (aerialJumpLead = jumpTimeForHeight + 0.06 s, never less than the old
  0.72 s) and the sideways limit grows with the lead time. Low aerials
  keep the 0.72 s timing, high balls (hoops rim, volleyball net, ceiling
  shots) jump earlier. Hoops and volleyball predict the ball 2 s ahead
  instead of 1.3 s.
- **Arena bounds**: the plan search uses the real arena size
  (arenaBounds from ArenaProfile extent: standard +-24.6 m, hoops
  -29.3..29.3 m, volleyball -32.4..32.3 m, top 25..26.6 m) instead of
  the fixed +-24.5 m and 12 m, so high balls and wide positions are
  planned. Ground approach points clamp to the floor instead of being
  rejected.
- **Mutators reach**: contact distances (ground hit, flip, flip shot,
  dribble flick, purple bounce, wall pinch, aerial sideways reach) scale
  with the mutator ball and car size (mutReach = (ballScale +
  vehicleScale) / 2, clamped 0.6 to 2.0).
- **Party wait and match server**: when you are in a party and not the
  leader, Auto Queue waits instead of trying to queue (status PARTY and
  a toast `PARTY  waiting for leader`). The Queue status line starts
  with `PARTY OF 3  ·  waiting for leader` and the Live card shows
  WAITING FOR LEADER. Match notes add `MATCH SERVER  next match` when
  the results screen offers Next Match.
- Tests: func_test adds volleyClearY, volleyCrosses, volleyLob, modeAim
  over the net, arenaBounds, mutReach, aerialJumpLead, partyWaitLine and
  the match server note (1056 checks). check.py adds 4.47.0 needles.
  Loader pinned to v4.47.0.

New in 4.46.0:
- **Heatseeker**: the ball prediction now copies the live seek state
  (seekTeam, seekSpeed, seekCd) into the prediction world, so the path
  curves toward the goal like the real ball. When the ball is flying at
  the other goal, the bot steps out of its line (LET IT GO) instead of
  blocking it; when it is flying at your goal, the bot touches it to send
  it back.
- **Overtime**: the Home Live card and the clock line show OT when the
  match is in overtime, and a toast says `OVERTIME  next goal wins` once.
- **Match notes**: private, challenge, tournament and party matches show
  a note after the match (PRIVATE MATCH, CHALLENGE MATCH, TOURNAMENT
  MATCH, PARTY MATCH  leader picks next).
- **Mutators**: the keeper jump timing uses the live gravity scale
  (mutators can change gravity), and the Home Mutators card lists the
  active mutators (Gravity 0.5 · Car 1.2 · Jumps 2) or Standard rules.
- **Season Pass Premium**: the Progress card and Copy Progress show
  `Pass Tier 8 Premium` when the season pass is premium.
- Tests: func_test adds seekPlan, pathHitsGoal, seekStepAside,
  liveScoreText, mutatorsText, gravity-scaled jump time, match kind notes
  and the Premium tag (1015 checks). ui_mount checks the Mutators card
  and the Premium tag. check.py adds 4.46.0 needles. Loader pinned to
  v4.46.0.

New in 4.45.0:
- **Defense Only fix**: the car waited at the center of the goal box
  (inside the goal pocket, behind the line). It now waits 3.5 units in
  front of the own goal line: standard -22.1 / +22.1, hoops -16.6,
  volleyball -2.55.
- **Action stats**: the script reads the action counts from the results
  screen (`res.players[mySlot].acts`: goals, assists, saves, power shots,
  flip hits, aerials, shots) and saves the totals. STATS has an Action
  stats card, Copy Stats adds an ACTION STATS line and the COACH line
  adds power and flip counts when the game sends them.
- **Overtime and duration**: match entries save overtime and the match
  length; Match history, Last match and Copy Last Match show
  `OT  ·  4:32` after the score.
- **Tournament series note**: in a bracket match a toast shows the
  series score, for example `TOURNAMENT  series 2-1  ·  best of 3`.
- **AFK and rejoin toasts**: when the game marks you away or offers a
  rejoin, a toast says so once.
- **Keeper jump timing**: the jump time now uses the car gravity 9.81
  (the car body gravityScale is 1; the 0.9 is the ball). Before it used
  9.81 * 0.9, so the keeper jumped 1 to 3 percent late for high balls.
- Tests: func_test adds actsFromResult, actsAdd, actsText,
  matchTimeText, defenseHome, tournament notes, overtime / duration on
  record and the jump time gravity check (975 checks). ui_mount checks
  the Action stats card and the OT / duration in Match history. check.py
  adds 4.45.0 needles. Loader pinned to v4.45.0.

New in 4.44.0:
- **Mode aim**: hoops aims at the rim center, one ball radius above the
  ring (ArenaProfile rim 2540 UU, 651 UU; hoop box top 677 UU). Volleyball
  aims low at the middle of the opponent's floor (the goal is an onTouch
  floor area). Soccar, heatseeker and mutators keep the normal goal aim.
- **Goal line fix**: the goal box now keeps a signed goal line (negative
  for team 1, positive for team 2). Before this, the blue side (team 1)
  ran the keeper to the wrong goal and threat detection fired for any
  high ball; the orange side (team 2) missed early threats and aim-post
  keeper detection. Both sides now defend the right goal.
- **Game profile card**: Home shows the win streak or lost streak and the
  matches from the game profile (profile.stats). Copy Stats adds a GAME
  PROFILE line.
- **Queue wait averages**: the script saves how long each queue took
  (mode:size:type) when a match starts; the Queue status card shows
  `Avg wait 0:45 (3)` for the selected queue.
- **Copy Session and Recent sessions**: About has a Copy Session button
  and a Recent sessions card with the last 5 sessions (time, W/L, minutes,
  XP).
- **Claim reminder**: when a daily or weekly challenge is done and not
  claimed yet, a toast says how many are ready to claim.
- **Mode records card**: Stats shows the per-mode wins and losses
  (SOCCAR 5W 3L · HOOPS 1W 0L).
- Tests: func_test adds goalBox, modeAim, profileStatsText, claimReadyText,
  queueWaitKey, queueWaitAdd, queueWaitText, queueStatusLine,
  sessionCopyText and sessionsText (933 checks). ui_mount checks the Game
  profile, Mode records, Recent sessions cards and the Copy Session
  button. check.py adds 4.44.0 needles. Loader pinned to v4.44.0.

New in 4.43.0:
- **Queue status on Home**: while you are in the queue, the Home Live card
  shows QUEUE and the live queue line (mode, timer, players waiting, start
  countdown) instead of IDLE.
- **Rival record**: the Rival card now shows your wins and losses against
  that rival (2W 1L) next to the goals and high balls.
- **Per-mode records**: Copy Stats adds a MODES line with your wins and
  losses per mode (SOCCAR 5W 3L · HOOPS 1W 0L).
- **Session wins and losses**: the session summary and the Last session
  card show W and L for the session.
- **MVP marker**: MVP matches show MVP in the match history, the Home form
  line and Copy Last Match.
- **Mode tips**: when you are not in the queue, the Queue status card shows
  a one line tip for the selected mode (hoops, heatseeker, volleyball,
  mutators, soccar).

New in 4.42.0:
- **Queue status card (Queue)**: live queue info from the game: wait timer,
  players waiting on this server, start countdown, ranked search window,
  party size, match found state, and how many players are in the selected
  queue (casual or ranked) when you are not queueing.
- **Match notes toasts**: toolbox drops (with First Win Of The Day), extra
  toolboxes, blueprints, new items, challenges done, teammate left, forfeit,
  ended early, bot finished and custom match each show a toast after the
  match.
- **Drops in Earnings**: the Earnings card (About) adds a Drops line with
  lifetime toolboxes, blueprints and challenges from match rewards.
- **XP Boost and Toolboxes (Home)**: the Progress card title shows the
  active XP Boost / Boost timer, and the desc shows how many Toolboxes you
  have to open.

New in 4.41.0:
- **Mode-aware queue**: the Mode list follows the real game modes (source:
  Modes.lua): soccar, hoops, heatseeker, volleyball and mutators. Snowday
  is retired (Christmas only) and mutators is casual only. Team sizes
  follow the game: soccar 1v1, 2v2 or 3v3; the other modes 1v1 or 2v2.
  Ranked always queues soccar. Old saved settings are fixed on load.
- **Team Size follows Mode**: the Team Size dropdown shows only the sizes
  the mode allows and refreshes when Mode or Type changes. If the size no
  longer fits it drops to 2 and shows a TEAM SIZE toast.
- **Rank result toasts**: PLACED, RANK UP, RANK DOWN, PLACEMENT MATCH and
  the MMR change (MMR +18 / MMR -15) show as toasts after ranked matches.
- **MVP tracking**: top points on the board (active, at least one point)
  shows an MVP toast, counts in the ALL summary line (MVP N) and in the
  session summary.
- **Session summary**: the Last session card and the end-of-session print
  now include XP, Bolts, Pass XP and MVP count.

New in 4.40.0:
- **Progress card (Home)**: reads the game profile and shows your level, an
  XP bar to the next level, Bolts, Season Pass tier, daily and weekly
  challenge counts (and how many are ready to claim) and the XP earned this
  session.
- **Rewards tracking**: every match reward from the results screen is saved:
  XP, bonus XP, Bolts, Pass XP, event points, level up, pass tier up and
  event tier up. A REWARD toast shows the match gains, and level up / pass
  tier up / event tier up get their own toast. Totals are kept in the
  player stats file and shown in the Earnings card (About).
- **Progress milestones**: Level 10, Level 25, Level 50, Season Pass Tier
  20 and Season Pass Tier 40 (real game badges) are tracked in the
  Milestones card and fire a MILESTONE toast when reached.
- **Copy Progress**: button in Stats Actions. Copies level, XP, Bolts, Pass
  tier, challenges, earnings and progress milestones as text.
- **Daily card**: already showed wins, losses and goals; the Progress card
  adds the session XP line.

New in 4.39.0:
- **Real badge milestones**: the Milestones card now follows the game's own
  badges (source: bloxnew.com/sideswipe-soccer/badges/): 10 Wins, 100 Wins,
  Regular (25 matches), Veteran (100 matches), 100 Goals, Goal Machine (250
  goals), Playmaker (50 assists), The Wall (50 saves) and Win Streak (10).
  Mode badges: Hoops Win, Heatseeker Win, Volleyball Win and Hat Trick (3
  goals in one match). A MILESTONE toast fires once when each one is
  reached.
- **Rotate Modes**: toggle in Queue. With Auto Queue on, the game mode moves
  to the next one after every match (soccar -> hoops -> heatseeker ->
  volleyball -> snowday -> soccar) and the panel shows MODE <name>.
- **Copy Week Report**: button in Stats Actions. Copies the last 7 days:
  totals (wins, losses, goals) and one line per day with matches.
- **Accent theme**: Theme dropdown in Tune (Blue, Orange, Green, Purple).
  Changes the WindUI accent (tabs, toggles, sliders, progress bars) and the
  mini HUD color.
- **Daily card**: now shows today's wins, losses and goals next to the day
  streak.

New in 4.38.0:
- **Daily goal and day streak**: set a wins-per-day goal in Queue. Home
  shows a progress bar for today's wins, the streak of days with at least
  one match, and a DAILY GOAL toast when you reach it. Days are saved (last
  14) in the player stats file.
- **Milestones**: 100 Wins, Veteran (100 matches), Goal Machine (250 goals),
  Win Streak (10), Wall (100 saves). Stats shows progress and a MILESTONE
  toast fires when one is reached.
- **Auto Queue Limit**: stop Auto Queue after N matches in a row (0 = no
  limit). Turning Auto Queue on starts a new count.
- **Copy Last Match**: one line with result, score, goals, saves, stalls,
  MMR change and mode.
- **Panel polish**: progress bars for win rate, rank goal, hit rate and
  daily goal; version tag in the top bar; UI Scale and Sound Volume
  sliders; reset confirmation dialog; Drill moved to Train.

Every toggle is explained in [docs/toggles.md](docs/toggles.md).

## Status (v4.76)

Everything below is checked offline: the Lua parser, the real Luau compiler
(`luau-compile`), functional tests of the pure logic (`tools/func_test.py`),
the panel mount in a mock Roblox sandbox, the offline harness
(`tools/run_harness.py`, real script in a mock Roblox sandbox, auto play
path end to end), and a 90 s 1v1 / 2v2 / 3v3 match
simulator (`tools/match_sim.py`, game physics from Tuning.lua). It is a model,
not the game, so live numbers may differ.

Match simulator, 8 matches per config:

| config | W-D-L | goals for | goals against |
|---|---|---|---|
| safe (Auto Play + Auto Keeper) | 8-0-0 | 5.50 | 1.38 |
| AI Brain (aerials, kickoffs, stalls) | 8-0-0 | 5.38 | 0.75 |
| AI Brain, no keeper | 6-0-2 | 4.50 | 1.50 |
| ground only | 5-3-0 | 3.12 | 1.75 |
| 2v2 safe | 5-1-2 | 3.88 | 2.25 |
| 3v3 safe | 7-1-1 | 3.75 | 1.38 |
| 2v2 AI Brain | 12-0-0 | 5.50 | 0.92 |
| 3v3 AI Brain | 8-2-2 | 3.17 | 1.50 |

Working well: keeper block with timed jump, air clears away from our goal,
aerials with the flip aligned to the goal, kickoffs (fake / gold), wall pinch,
stall chains with the fast side flip half roll (jump ~0.2 s + LT, half roll
back up, jump again), stall to gold / purple shots, learning (bandit with 96
buckets, beats no-learning in the sim: 24-4-4 vs 20-8-4), coach with tip,
shots and stall line, stall chain trainer, Shot Trainer with 16 shots and
saved progress (colors and sounds), Warmup Routine (2:30, 3 phases), Rank
Goal tracker (MMR fallback, goal reached toast, games since set), Shot Auto
Next, COPY DIAG, per-player stats files, real FPS (average + recent minimum)
and real ping, Session Summary, stats per mode and per map, rank history,
match history (last 20, MMR before/after), mini HUD, key editor, export /
import all and per-player reset, WindUI panel with fallback, daily goal
with day streak, milestones with toasts, Auto Queue match limit, Copy Last
Match, progress bars, version tag, UI scale and sound volume sliders and
the reset dialog, real badge milestones with mode badges and Hat Trick,
Rotate Modes, Copy Week Report and the accent theme, volleyball net lobs
and let it go, height-based aerial jump timing, arena-sized plan bounds,
mutator reach scaling, party leader wait, ping jitter compensation with
the Server card jitter line, rank result loss notes and MMR total, the
full game profile record (wins, goals, assists, saves, shots), mutator
boost reserve scaling, Shot Trainer game act confirmation, live match
phase status (KICKOFF / GOAL / REPLAY / FULL TIME) with 30 and 10 second
toasts, mutator flag rules (Car bumps, Ball cube / puck, Seek, Goal
lock), the forfeit vote toast, the queue follower note and the You card
map line, medpace car speed for hoops and volleyball, replay / spectating /
test drive / practice guards, the match tag in the Live card, the goal
speed toast, the win rate in the Game profile card, the reward balance,
the You card live mode and the Live card clock dedupe, the results screen
next action (rematch, wait for host or leader, back to bracket), the replay
and pause status, the ping too high warning, the minigames queue label,
Starter help and the boost power jump timing with the boost speed cap,
hit stats from the game hit event, flip reset confirmation, flip shot
confirmation, the rival title and streak, the tutorial guard and the YOU
goal toast, reward drops in the reward toast, the save toast, server
notices and admin announcements, the ranked ranks line, the game
settings card, the freeplay card with infinite boost, the own goal
toast, the interp line, the toolbox pick toast and the private match
tag,
progress tracking (level, XP bar, Bolts, Season Pass tier, challenges), match
reward toasts and totals, progress milestones (Level 10/25/50, Pass Tier
20/40) and Copy Progress, mode-aware aim (hoops rim, volleyball floor),
the signed goal line fix for both sides, the Game profile card (win
streak / lost streak / matches / wins / goals / assists / saves / shots),
queue wait averages, Copy Session, Recent sessions, the
claim-ready toast, the Mode records card, the Defense Only stance fix,
action stats from the results screen, overtime and duration in match
history, the tournament series note, AFK / rejoin toasts, the car
gravity fix in the keeper jump timing, heatseeker seek prediction and
let-it-go play, the overtime status and toast, private / challenge /
tournament / party match notes, the mutators card with gravity-scaled
keeper jumps and the Season Pass Premium tag, the Game state card with
OK / WAIT / ERROR and queue / party / tourney / afk / rejoin states, the
party invite toast, the offline harness end to end auto play check, the
Aerial Lab card with the jump lead bandit per height band, the course and
showcase toasts, the bump counter, the bump coach tip, the Auto Queue connection guard, the
ranked guard, the game ready guard and the missing field guards.

Still to polish:
- Live matches: the sim is a model. Everything needs a real match check.
- Ceiling ride and wall ride are not automated yet. Fast fall, purple bounce
  and the stall chain have a branch in the brain but are not measured in the
  sim (it does not model wheel contact on the ball).
- Humanizer `precision` and `failRate` are design targets, not measured data.
- Reaction time log and heat row need real matches to show useful numbers.
- The learned table needs real games to be worth more than the default prior.

## How to test in a match

1. Join **Sidestrike Soccer** in Roblox and wait in the lobby.
2. Run the loader line (Quick start). The panel opens in the center.
3. Play one **casual 1v1** with the defaults (Auto Play + Auto Keeper on).
   Check: the car runs to the ball and hits it toward the goal; the KEEPER
   state shows when the ball comes to your goal.
4. Open **STATS** after the match: WIN/LOSS toast, COACH line and TIP, heat
   row, reaction time, today line.
5. Turn on **AI Brain** (Toggles) and play one more match: the action label
   should show AERIAL, KEEPER, FLIP SHOT or a kickoff name.
6. Turn on **Learning** too, play a few matches and watch `LEARNED x of y
   cells` grow in STATS.
7. Open **TRAIN**, pick a shot (for example FLIP SHOT) and press play: the
   card shows the timing, the keys and live feedback (GO, HIT!, MISS), and
   the catalog keeps hits / attempts.
8. Press **WARMUP** in TRAIN during free play: the header counts down 2:30
   through free play, shots and stall chain, then shows the summary.
9. Pick a **Rank Goal** in QUEUE and check the Rank goal card in STATS.
10. Check the Home card: your name, real FPS (average and recent minimum)
    and real ping, refreshed every second. Play a match and check the FORM
    strip on HOME and the MATCH HISTORY list in STATS (W/L, score, goals /
    saves / stalls, MMR change).
11. Press Mini HUD in Home (or the Mini HUD key) to switch to the compact
    strip with FPS, ping, W-L and streak; click it to open the panel again.
12. Open Tune, click a keybind and press a new key to check it works. In
    About, press Export All, then Import All, then Reset Player twice.
13. Press UNLOAD (or the End key): the console prints one `SESSION` line, a
    `DIAG` block and ABOUT shows the last session card. Or press COPY DIAG in
    ABOUT and paste it.
14. Queue one hoops match and one volleyball match: in hoops the bot should
    pop the ball up toward the rim, in volleyball it should hit it down
    toward the other floor. Check the Game profile card on HOME, the Mode
    records card in STATS, the Avg wait line in the Queue status card and
    the Recent sessions card plus Copy Session in ABOUT.
15. After a match, check the Action stats card in STATS (shots, power
    shots, flip hits, aerials, assists), the COACH line (power and flip
    when the game sends them), the OT / duration in MATCH HISTORY and Copy
    Last Match, and the TOURNAMENT series toast in a bracket match. Turn on
    Defense Only and check the car waits in front of the goal line, not
    inside the goal.
16. Play one heatseeker match: when the ball is flying at the other goal
    the action should show LET IT GO and the car should step out of the
    line; when it flies at your goal the bot should touch it. Check the
    Mutators card on HOME (Standard rules in normal modes, the active
    rules in mutators), the OT in the Live card and the OVERTIME toast,
    the Premium tag on the Progress card and the private / challenge /
    party match notes.
17. Check the Server card on HOME: it shows Ping and Jitter in ms. On a
    shaky connection the mini HUD ping turns orange when ping is over
    120 ms or jitter is over 60 ms. After a ranked match check the rank
    toasts (MMR total with the change, LOSS REDUCED, UNDERDOG BONUS) and
    the Game profile card (wins, goals, assists, saves, shots). In a
    mutators match with a small or big boost tank the bot keeps the same
    share of the tank as a reserve. In TRAIN, the Shot Trainer counts a
    hit when the game awards aerial, fliphit or powershot for the shot.
18. If something looks wrong: copy the lines with `[sidestrike-wraith]` from
    the executor console, press UNLOAD (or the End key) and send them.
19. If the bot does not move, open HOME and read the Game state card: it
    shows the session, the match state, world, car, ball and the last error
    (title OK, WAIT or ERROR). `getgenv().SidestrikeWraith.diag()` prints
    the same text in the console.

## Stop it

```lua
getgenv().SidestrikeWraith.stop()
```

Or press the orange **Unload** button in Home or About, or press `End`.

## Performance

- One `RunService.Heartbeat` connection with a 30 Hz throttle (`STEP_EVERY`).
- Ball prediction runs only every 8 steps (about 4 times per second).
- No loop for the UI: Wraith UI handles its own events and tweens.
- No instance is created inside the loop.
- All game reads and the main step are wrapped in `pcall`.
- If the game is not loaded (lobby, menu, no match) it sends nothing.
- Stats and the learned model are saved at most every 5 seconds.
- `stop()` disconnects every connection and removes the panel.

## Actions shown in the panel

`IDLE`, `LOBBY`, `QUEUE`, `CHASE`, `ATTACK`, `SUPPORT`, `SHADOW`, `SETUP`,
`DEFEND`, `FLIP SHOT`, `DRIBBLE FLICK`, `AERIAL`, `CEILING SHOT`,
`BOUNCE SHOT`, `BACKBOARD`, `WALL PINCH`, `CEILING PINCH`, `GROUND PINCH`,
`FLY`, `DASH`, `KEEPER`, `STALL`, `PURPLE CATCH`, `RESET`, `LADDER STALL`,
`360 STALL`, `GOLD SHOT`, `WHITE SHOT`, `PURPLE SHOT`, `PANCAKE KICKOFF`,
`FAKE KICKOFF`, `GOLD KICKOFF`, `FAST FALL`, `PURPLE BOUNCE`, `PAUSE`,
`LET IT GO`, `NET POP`, `SPIKE`, `GET READY`, `GOAL`, `REPLAY`, `FULL TIME`.

## Tests (local, no game)

```bash
python tests/check.py   # runs all the checks below: parse, compile, version, loader hash, func_test, ui_mount, sim smoke
python tools/func_test.py   # pure logic in luau.exe (rank presets, learning, humanizer, jump time, clip text, match history, daily goal, day streak, week report, milestones, mode badges, mode rotation, accents, progress, challenges, rewards, last match text, loader hash and good/bad body)
python tools/ui_mount.py   # builds the panel in a mock Roblox sandbox (no game; Wraith UI mock with ProgressBar, Dialog, Tag, SetUIScale, accent theme change, Badges card, Copy Badges)
python tools/ui_lib_test.py   # mounts wraith-ui.luau in a mock sandbox and fires every widget (72 checks)
python tools/run_harness.py   # real script in a mock Roblox sandbox: auto play end to end (attack, defend, off, goal, queue, re-hook, rank badges, starter badges, stop)
python tools/match_sim.py --smoke   # one quick 1v1 match for safe and AI Brain
python tools/sim.py     # offline shot conversion table
python tools/play_sim.py
python tools/train_bandit.py 4000
python tools/selfplay.py
python tools/match_sim.py --matches 8   # offline 1v1 / 2v2 / 3v3 match simulator
python tools/match_sim.py --aerial-lab --matches 12   # Aerial Lab: aerial hit rate for the three jump leads
```

`tests/check.py` needs `luaparser` (`pip install luaparser`) and the Luau CLI
(`luau.exe` and `luau-compile.exe` in `tools/`, in `~/.capy/work/luau_cli/`, or
set `LUAU_BIN`).

## Files

- `loader.luau` - short loader for Potassium (pins the script tag and SHA-256).
- `sidestrike.luau` - the full script.
- `version.txt` - current version, used by the update check.
- `docs/toggles.md` - what every toggle does.
- `docs/ui.md` - the Wraith UI panel design: palette, type, layout, widgets, tests.
- `docs/mechanics.md` - notes on Sideswipe / Sidestrike mechanics and sources.
- `docs/sim-results.md` - offline shot simulator results table.
- `docs/humanizer.md` - humanizer and rank preset values with sources.
- `docs/learning.md` - online learning and offline training notes.
- `docs/research.md` - update notes and ranked meta used by the AI.
- `trained/policy.json` - trained policy loaded at start when the brain is empty.
- `tools/sim.py` - small ballistic simulator for shot tests.
- `tools/play_sim.py` - per-play simulator (touches, goals, saves, boost).
- `tools/train_bandit.py` - offline bandit trainer.
- `tools/selfplay.py` - quick self-play curve.
- `tools/match_sim.py` - offline 1v1 / 2v2 / 3v3 match simulator (90 s matches, game physics).
- `tools/render_ui5.py` - renders the Wraith UI panel (Home, Stats, mini HUD) to PNG.
- `tools/ui_mount.py` - builds the panel in a mock Roblox sandbox with a Wraith UI mock (needs luau.exe).
- `tools/ui_lib_test.py` - mounts `wraith-ui.luau` in a mock sandbox and fires every widget.
- `tools/offline_harness.lua` - mock Roblox sandbox and fake 1v1 match for the real script.
- `tools/run_harness.py` - runs the real script in the offline harness and checks the auto play path end to end.
- `tools/func_test.py` - functional tests of the pure logic and the loader hash check (needs luau.exe).
- `docs/renders/` - panel preview images.
- `tests/check.py` - runs parse, compile, version, loader hash, feature, default and functional checks.

## Note

Use only on your own account. You are responsible for what you do with it.

## License

MIT
