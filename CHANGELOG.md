# Changelog

## 5.8.0
- Wraith UI polish and a real layout fix (`wraith-ui.luau`): the tabs were
  all created at x = 0, so every tab button sat on top of the first one and
  only the last one could be clicked. Tabs now sit side by side, each with a
  small mono sheet index (`01`..`07`); the active tab is an ink block with
  paper text, an accent number and the accent bar; hover darkens idle tabs.
  New print details: crop marks at the four corners, a ledger margin rule,
  an accent strip on the brand mark, an accent edge on the version chip, a
  4 px accent square on every section label, and a footer sheet index on the
  right (`06 / 07  ·  WINS, RANK AND COACH`). States: `ON` / `OFF` label
  next to every toggle switch with a sliding knob; sliders show whole
  numbers when `Step` is 1 or more, have 5 ruler ticks and an accent handle
  while dragging; dropdowns flip the arrow (`▾` / `▴`), mark the selected
  row with `▸` and invert the hover row; keybind chips turn accent while
  listening; progress bars get 5 ruler ticks; buttons slide their chevron
  and dim on press; dialogs get an accent top bar and settle in on open;
  toasts get a rule under the title. `TweenService` is used when present
  and falls back to setting the end state in the mount tests. `docs/ui.md`
  rewritten, `tools/render_ui5.py` and the preview PNGs redrawn.
- UI tests: `tools/ui_lib_test.py` grows from 40 to 72 checks (tab
  positions, index numbers, ink active tab, footer index, crop marks,
  ledger, section square, toggle label and knob, integer slider, ruler
  ticks, dropdown arrow and marker, keybind listening, dialog bar, toast
  rule, theme repaint). `tools/ui_mount.py` adds Badges card, overtime line
  and Copy Badges / Copy Stats / Copy Progress checks.
- Rank badge tracker (research proposal 1): `Stats.rankBadgeTier(label)`
  reads Nitro 1, Velocity 2, Overdrive 3, Hyperdrive 4 (Apex and Rush
  Legend count as 4; placement counters like `3/5` count for nothing).
  `Stats.rankBadgeLevel(ranked, ranks)` scans `profile.ranked` keys `1`,
  `2`, `3`, `m` and the saved rank history. The stats block in `step()`
  keeps the highest level in `Stats.data.rankBadge` (saved, loaded, reset
  by `Stats.reset`) and fires one `MILESTONE  <name>` toast per new badge
  through `Stats.newRankBadges(from, to)`. `Stats.rankBadgeText(level)`
  shows `RANK BADGES  Nitro Rank done  ·  ...` in the new STATS Badges card,
  Copy Stats, Copy Badges, Copy Progress and Copy Diag.
- Starter badge checklist (research proposal 3): `progressFromProfile` now
  keeps `joined`, `tutorialDone` and `openedToolbox`. `Stats.starterBadgeList(p)`
  returns the six early badges (Welcome, Tutorial Graduate, First Goal,
  First Win, First Save, Toolbox Opener) with a `done` flag;
  `Stats.starterBadgeText(p)` formats
  `STARTER BADGES  Welcome done  ·  Tutorial Graduate 0/1  ·  ...` or `""`.
  Shown in Copy Progress, Copy Stats, Copy Badges, Copy Diag and the Badges
  card. No new toasts.
- Overtime record: `Stats.otRecord(matches)` and `Stats.otText(matches)`
  read the saved `ot` flag (`OVERTIME  2W 1L  ·  3 games`, plus `1D` when
  there are draws). Shown on the Win rate card, Copy Stats and Copy Badges.
- STATS tab adds a **Badges** card and a **Copy Badges** action (starter
  badges, rank badges, speed badges, overtime). Copy copy tweaks: Auto Play
  desc `Drives to the ball and shoots. On by default.`, Agent desc
  `Watches, decides and learns from results.`, Home GitHub button
  `Copy the repo link to the clipboard.`.
- Tests: func_test 1801 checks (50 new: starter badges, rank badge tracker,
  overtime record, progress report lines, reset). `tools/offline_harness.lua`
  + `tools/run_harness.py` check the rank badge and starter badge diag
  lines while the real script runs. The harness now uses a fixed seed for
  `math.random` and a wider ready window, so the queue hold jitter no longer
  makes the READY check flaky (8 runs in a row gave the same result).
  `tests/check.py` adds feature needles, library needles and checks that
  func_test stays above 1751 and ui_lib_test above 40.
  `docs/mechanics.md` and `docs/research.md` updated.
- Loader pinned to v5.8.0.

## 5.7.0
- Panel: **Wraith UI**, the hand-made match sheet library in `wraith-ui.luau`
  (cream paper, ink rules, Oswald + Roboto Mono + Special Elite, sharp
  corners, flat accent block, no glass and no gradients). The script fetches
  it from the release tag, with a jsDelivr mirror; WindUI is gone. Tabs run
  across the top, the top bar drags the window, dialogs and toasts share the
  paper look. The mini HUD and the fallback notice use the same palette.
  New `tools/ui_lib_test.py` mounts the library in a mock sandbox (40
  checks); `tools/ui_mount.py` checks the new colors; `docs/ui.md` is
  rewritten.
- Season rollover recap: `Stats.seasonRoll(profile)` watches
  `profile.season.id` and `season.endsAt`. When the season changes, the one
  that just ended is saved (`Stats.data.lastSeason` plus the last 5 in
  `Stats.data.seasons`) and `Stats.seasonRecapLine` prints it
  (`level 14  ·  pass tier 20  ·  premium pass`). The STATS progress card
  adds a LAST SEASON line and the panel toasts `SEASON RECAP ...` once.
  Tests: 10 season checks (1751 total).
- Loader pinned to v5.7.0.

## 5.6.0
- Top ball speed (Atlas proposal 1): `Stats.ballTopText(hits, topBall)`
  appends `  |  ball top N m/s` to the COACH hits line when the match top
  ball speed is at least 8 m/s (rounded with `math.floor(v + 0.5)`).
  `Stats.matchExtra` passes `tb` from `state.match.topBall`; `Stats.record`
  stores `tb` (default 0 for old saves); `Stats.matchLine` appends ` TB%d`
  at 8+ and `Stats.lastMatchText` adds `  TB %d m/s` after the assists token.
- Agent surfaces glass pass: `paintAgent` paints the Home Agent card title
  and desc (`#B06CFF` when ON, muted when OFF) on mount, toggle, Reset Agent
  and `UI.setAgent`; the Agent toggle gets an `AGENT` purple tag; Reset Agent
  uses purple; AGENT toasts get the `bot` icon, `Sidestrike Wraith  ·  Agent`
  title and at least 3.2 s duration (plain toasts keep `ACCENTS.toastDuration`);
  the queue status card turns purple while `AGENT HOLD ` is present.
  Renders regenerated; `docs/ui.md` updated; `tools/ui_mount.py` covers it.
- Research round 2 (`docs/research.md`): 33-badge table confirmed across
  trackers, NEW SEASON window Sat Jan 2 2027 19:00-20:00 UTC, three proposals
  (rank badge tracker, season rollover recap, starter badge checklist).
- CI: workflow template moved to `docs/ci-workflow.yml` with `docs/ci.md`; it
  runs `tests/check.py`, `tools/run_harness.py` and `tests/test_match_sim.py`
  on windows-latest with Luau 0.751 and CRLF-normalized checkout. The
  `.github/workflows/ci.yml` install needs a token with GitHub `workflow`
  scope (current OAuth app is refused on push).
- Tests: func_test 1741 checks (ball top speed cases merged alongside flip
  reset, empty-tank and speed tests). Loader pinned to v5.6.0.

## 5.5.0
- Flip reset counter: the fx handler counts each `flipreset` event for our
  slot once in `state.match.flipResets` and `state.session.flipResets`.
  COACH appends `| flip resets N` when N > 0; match history stores `fr`
  and `Stats.matchLine` appends ` FR%d`, Copy Last Match adds `FR N`, and
  Copy Stats adds a `FLIP RESETS N in the last M matches` line via the pure
  `Stats.flipTotal(matches)` helper (last 20 matches, numeric only).
- Empty-tank concessions: when the rival score rises, the stats block reads
  our car boost from `w.cars[c.slot or ClientState.mySlot].boost`, counts
  `state.match.conceded`, and counts `concededEmpty` when boost <= 10.
  `Stats.coachTip` adds `you conceded on an empty tank, keep 30% to get back`
  after the `m.empty >= 2` branch; COACH appends `| conceded N (empty M)`
  when M > 0; match history stores `ce` and `Stats.matchLine` appends ` CE%d`.
- Goal speed record and speed badges: our non-hoops/volleyball goals save
  `Stats.data.speed` (`best`, `last`, `badges`) in km/h via `Stats.speedKmh`
  / `Stats.goalSpeed`; Rocket Shot (60), Thunderbolt (80) and Sound Barrier
  (95) fire one MILESTONE toast each via `Stats.speedBadges`; COACH adds
  `| top goal N km/h`; history stores `gs` and `Stats.matchLine` appends
  ` GS%d` at 60+; Copy Stats adds a `SPEED` line (`Stats.speedText`);
  Reset Stats clears the record and badges.
- Tests: func_test 1722 checks (flip resets, concessions, speed badges and
  helpers; ui_mount SPEED fixture and assertion). Loader pinned to v5.5.0.

## 5.4.0
- Match simulator car gravity fix: tools/match_sim.py uses CAR_G = 9.81
  m/s^2 for step_car and jump_time_for_height, matching Tuning.World.gravity
  and car gravityScale 1 (same 9.81 as jumpTimeForHeight in sidestrike.luau).
  The ball keeps 9.81 * 0.9 (BALL gravityScale 0.9).
- Gravity tests: new tests/test_match_sim.py with 5 checks (high and low
  jump_time_for_height branches, airborne car fall, held jump rise, ball
  gravity unchanged). Run: python tests/test_match_sim.py.
- Docs: docs/sim-results.md adds the 24-match-per-config table after the
  car gravity fix (safe 21-2-1, ai brain 20-2-2, ai brain no keeper 22-2-0,
  safe no keeper 15-3-6, ground only 19-3-2, 2v2 safe 16-5-3, 3v3 safe
  16-5-3); older tables are marked historical.
- Loader pinned to v5.4.0.

## 5.3.0
- Best win stat: `Stats.bestWin(list)` scans the saved matches (capped
  at 200) and returns the win with the highest goal margin, breaking a
  tie by the higher score. `Stats.bestWinText(list)` formats it as
  `4-1  ·  +3  ·  G3 S1` (plus `  MVP` for an MVP match) or
  `No wins yet`. Copy Stats adds `BEST WIN  ...`; Copy Diag adds
  `best win ...`. func_test adds 12 checks, ui_mount mocks the lines,
  docs/mechanics.md documents the stat.
- Midnight indigo glass fallback card, glass mini HUD and adaptive toast
  timing: the UI failure notice is a 336 x 100 indigo glass card with
  brand tile, accent bar, version heading, orange UNLOAD button and a
  toast line; the mini HUD shares the glass style. `ACCENTS.toastDuration`
  scales toast lifetime with text length, `ACCENTS.toastLine` truncates,
  and `ACCENTS.seq` blends the accent gradient per accent colour.
  func_test adds 10 checks, ui_mount adds 202 lines, render_ui4 redraws
  ui-v4-fallback.png and ui-v4-mini.png, docs/ui.md updated.
- Research round: docs/research.md adds the 5.2.0 research pass
  (December season schedule, market notes and four buildable proposals).
- Tests: func_test 1677 checks total (best win 12, toast timing 10).
  check.py adds 5.3.0 needles. Loader pinned to v5.3.0.

## 5.2.0
- Auto Queue connection guards are pure helpers:
  `Stats.queueGuard(ping, jitter, wasBad)` returns `(bad, event)` with
  hysteresis (pause at ping > 250 ms or jitter > 90 ms; resume only at
  ping <= 180 ms and jitter <= 60 ms; event is paused, resumed or empty).
  `Stats.rankedGuard(ping, jitter, ranked)` flags ranked queues above
  180 ms ping or 60 ms jitter. `manageQueue` uses both helpers and the
  toasts fire only on transitions.
- Turning Auto Queue off clears `state.queueBad`, `state.rankedBad`,
  `state.partySize` and `state.partyNames`, so the lobby status returns
  to `LOBBY` instead of staying `QUEUE PAUSED` after the line recovers.
- Docs: docs/mechanics.md adds the Auto Queue guard helpers and off reset.
- Tests: func_test adds 16 checks (1655 total). offline_harness and
  run_harness add GUARDOFF / GUARDBACK checks. check.py adds 5.2.0
  needles. Loader pinned to v5.2.0.

## 5.1.0
- New autonomous Agent toggle (off by default): no LLM. Observes ping,
  jitter, loss streak, win streak, recent form and weak shot; decides
  pause queue, Tilt Guard, profile Safe / Defense / Aggro, Auto Queue on,
  Shot Trainer on the weak shot or keep setup; acts and syncs the panel;
  and learns from the next match result.
- Learning: every decision is stored as pending; on match end the reward
  (win 1, draw 0.5, loss 0) updates `pol[context][action]` (n, s) and the
  value `(s + 0.5) / (n + 1)`. Exploits the best value, explores 25%.
  Memory saves to the stats file and survives reloads.
- Home adds an Agent card with the last action, why, result and memory.
- Toggles adds Agent with a bot icon. Stats adds Reset Agent.
- Queue: AGENT HOLD countdown in Queue status; queue paused while held.
- Tilt Guard pause moved to `Stats.tiltDo(now)` so the step and the agent
  share one path.
- Copy Stats adds the agent line; Copy Diag adds `agent ...`.
- Docs: new docs/agent.md; README, docs/ui.md and docs/research.md
  updated. Renders updated (Home, Toggles, About) with new PAGE_H.
- Research note: no new web search (daily limit); the round uses the
  notes already in docs/research.md.
- Tests: func_test adds 64 checks (1639 total). ui_mount checks the Agent
  card, toggle, Reset Agent and Copy Stats line. check.py adds 5.1.0
  needles. Loader pinned to v5.1.0.

## 5.0.0
- New look: midnight indigo glass theme (background #0A0E1A, cards
  #131A2E, outline #283456, text #F4F7FF, muted #9CA8C8, button #1C2646)
  and new accent colors (Blue #4D9FFF, Orange #FF7A3D, Green #2BD576,
  Purple #B06CFF).
- Renders: indigo gradient background with soft aurora, gradient brand
  tile and active tab pill, accent tick and letter-spaced section labels,
  card top highlights, gradient toggles, sliders and progress bars.
- Win rate and Hit rate bars no longer repeat the percent in the title.
- Design skills applied: anti-slop-ui, impeccable, frontend-design,
  better-typography, better-colors, better-layout, ui-ux-pro-max,
  ui-design-principles.
- Research note: no new web search (daily limit); the round uses the
  notes already in docs/research.md. WindUI stays as the library.
- Tests: func_test 1575 OK (accent checks updated), ui_mount OK,
  check.py adds 5.0.0 theme needles. Loader pinned to v5.0.0.

## 4.99.0
- Reaction text: Stats.reactText is the pure text for the Reaction time
  card (used by UI.setReact); Copy Stats adds a REACTION line and Copy
  Diag adds "reaction ..." when reaction times were logged.
- Train adds a Reset Shot Stats button: clears every shot's hits,
  attempts and best, resets the shot card, hit rate bar and streak.
- Toggles Tilt Guard note shows "Pauses so far: N." also when off.
- Stats.matchLine formats one match (used by Match history); Copy Stats
  adds a HISTORY line with the last 6 matches and Copy Diag adds
  "history ...".
- Research note: no new web search (daily limit); the round uses the
  notes already in docs/research.md.
- Tests: func_test adds 7 checks (1575 total). ui_mount checks the
  Reaction time card, Copy Stats REACTION/HISTORY lines and the Reset
  Shot Stats button. check.py adds 4.99.0 needles. Loader pinned to
  v4.99.0.

## 4.98.0
- Match history opens newest first: Stats.recentMatches(list, n) builds
  the newest-first list; the panel open render and Stats.summary use it.
- Match records save assists (a); Match history adds " A1" and
  Stats.lastMatchText (Copy Last Match, diag) adds "  A1".
- Tilt Guard note shows all-time pauses: Stats.tiltDesc 4th arg total
  adds " Pauses so far: N."; the step passes Stats.data.tilts.
- Home Session card adds "best chain x2" when the session has a chain.
- Copy Diag adds "last session ..." (sessionCopyText) when a session
  was saved.
- Research note: no new web search (daily limit); the round uses the
  notes already in docs/research.md.
- Tests: func_test adds 9 checks (1568 total). ui_mount checks the
  Match history first line with assists. check.py adds 4.98.0 needles.
  Loader pinned to v4.98.0.

## 4.97.0
- All-time tilt pauses: every Tilt Guard pause adds to Stats.data.tilts;
  Copy Stats TILT line adds "  ·  total 5" (Stats.tiltCopy 5th arg) and
  Copy Diag tilt guard adds "total N". Reset Stats clears it.
- Toggles adds a Copy Setup button (copies Stats.setupLine(CONFIG),
  toast SETUP COPIED).
- Home Session card adds "mvps 1" when the session has one.
- Copy Stats adds a COACH line and Copy Diag adds "coach  ..." from
  state.lastCoachTxt (the last Coach text).
- Week report header adds "  ·  T 2" when the 7 days had tilt pauses.
- Research note: no new web search (daily limit); the round uses the
  notes already in docs/research.md.
- Tests: func_test adds 5 checks (1559 total). ui_mount checks Copy
  Setup and the Copy Stats COACH/total lines. check.py adds 4.97.0
  needles. Loader pinned to v4.97.0.

## 4.96.0
- Home Session card adds kickoffs and assists when the session has them
  (Stats.sessionLive); Copy Stats SESSION and Copy Diag session live
  show them too.
- Copy Stats adds SETUP (Stats.setupLine) and WARMUP (Stats.warmupLastText)
  lines.
- Queue status card shows "AUTO QUEUE 5/5  ·  DONE" when Auto Queue
  reaches its limit (Stats.autoQueueText done flag).
- Current Setup card in Toggles lists Ground Only and Defense Only.
- Copy Diag adds a "last match ..." line (Stats.lastMatchText).
- Research note: no new web search (daily limit); the round uses the
  notes already in docs/research.md.
- Tests: func_test adds 5 checks. ui_mount checks Copy Stats lines and
  the Setup card. check.py adds 4.96.0 needles. Loader pinned to v4.96.0.

## 4.95.0
- Queue status card adds "TILT PAUSE 9:30" while Tilt Guard holds
  the queue (Stats.queueTilt) and "AUTO QUEUE 3/5" when Auto Queue
  is on with a limit (Stats.autoQueueText).
- Mini HUD shows the tilt countdown in place of the W/L text and
  "TILT" in place of the win streak while paused (Stats.tiltClock,
  UI.setTilt with the time left; updateStats keeps the labels).
- Copy Diag adds "auto queue on/off matches N limit M".
- Research note: no new web search (daily limit); the round uses the
  notes already in docs/research.md.
- Tests: func_test adds 9 checks. check.py adds 4.95.0 needles.
  Loader pinned to v4.95.0.

## 4.94.0
- Learning card shows ground and aerial average values from the
  bandit table (Learn.avgs, Learn.summary).
- Copy Stats adds a LEARNING line and Copy Diag adds a "learning"
  line with the same summary.
- Week report lines add "T 2" when that day had Tilt Guard pauses
  (day record dd.t).
- Research note: no new web search (daily limit); the round uses the
  notes already in docs/research.md.
- Tests: func_test adds 8 checks. check.py adds 4.94.0 needles.
  Loader pinned to v4.94.0.

## 4.93.0
- New Session clears Stats.sessionW and Stats.sessionL so the ALL
  line session W/L starts fresh too.
- Train Warmup card shows the last warmup summary after a reload
  (Stats.warmupLastText fallback in the warmup UI update).
- Copy Diag adds a "setup" line (Stats.setupLine) and a "warmup"
  line (Stats.warmupLastText).
- Toggles Current Setup line adds Auto Queue.
- Research note: no new web search (daily limit); the round uses the
  notes already in docs/research.md.
- Tests: func_test adds 4 checks. ui_mount checks the Setup line and
  the New Session reset of session W/L. check.py adds 4.93.0
  needles. Loader pinned to v4.93.0.

## 4.92.0
- Home Session card: live session counters (W/L, goals, saves,
  stalls, landings, tilts, minutes) from Stats.sessionLive, updated
  by UI.setSession when the text changes.
- Copy Stats adds SESSION and DAILY lines (daily line includes the
  day streak).
- Copy Diag adds a "session live ..." line; the harness TILT phase
  checks it after 3 fake losses.
- New Session resets state.sessionMatches and queueLimitHit so the
  Auto Queue Limit starts fresh for the new session.
- Research note: no new web search (daily limit); the round uses the
  notes already in docs/research.md.
- Tests: func_test adds 3 checks. ui_mount checks the Home Session
  card text. The harness TILT line checks the diag session line.
  check.py adds 4.92.0 needles. Loader pinned to v4.92.0.

## 4.91.0
- Kickoff Lab hint: with 6 or more kickoffs and less than half won,
  the card adds "you lose the kickoff a lot, try another kickoff".
- Tilt Guard live note: the Toggles row shows the live state (paused
  time left, losses in a row, or off) from Stats.tiltDesc via
  UI.setTilt, updated every tick when it changes.
- New Session button in About: saves the current session to the list
  and starts a fresh one (Stats.saveSession, Stats.blankSession).
  Unload now saves through the same function.
- Daily line on Home adds "Tilts 1" when Tilt Guard paused the queue
  today (daily t counter + Stats.dailyText).
- Research note: no new web search (daily limit); the round uses the
  notes already in docs/research.md.
- Tests: func_test adds 15 checks. ui_mount checks the Tilt Guard
  live note and the New Session button. check.py adds 4.91.0
  needles. Loader pinned to v4.91.0.

## 4.90.0
- Session landings: aerial landings and wheels down landings are
  counted per session and saved in the session record. The end of
  session line, Copy Session, About "Last session" and "Recent
  sessions" add "landings 4/5" when the session had landings.
- Tilt pauses counted: each Tilt Guard pause adds one to the session
  and the record. Session lines add "tilts 1" when it paused.
- Copy Stats adds a TILT line: guard on/off, loss run, pause time
  left and session tilts (Stats.tiltCopy).
- Coach tip: after 3 losses in a row the tip is "3 losses in a row,
  take a short break".
- Aerial Lab: with 4 or more landings and less than half on the
  wheels the card adds "you land upside down a lot, flip back after
  the hit".
- Research note: no new web search (daily limit); the round uses the
  notes already in docs/research.md.
- Tests: func_test adds 16 checks. The harness TILT2 line checks the
  session tilt count. check.py adds 4.90.0 needles. Loader pinned to
  v4.90.0.

## 4.89.0
- Tilt Guard timer: when the 10 minute pause ends the queue resumes
  and the panel shows "TILT GUARD  queue resumed".
- Coach tip moved to Stats.coachTip (pure function) with tests for
  every tip; new landing tip: 2 or more aerial landings with less
  than half on the wheels gives "land on your wheels, flip back after
  the hit".
- Coach line adds "landings 4/5 down" when the match had aerial
  landings.
- Research note: no new web search (daily limit); the round uses the
  notes already in docs/research.md.
- Tests: func_test adds 19 checks. The harness TILT phase adds TILT2
  and TILTEND (timer resume). check.py adds 4.89.0 needles. Loader
  pinned to v4.89.0.

## 4.88.0
- Tilt pause status: while Tilt Guard holds the queue the Live card
  shows "TILT PAUSE 9:30" with a countdown.
- Recent sessions lines add "assists 2" when that session had assists.
- Copy Stats adds an AERIALS line with the Aerial Lab text.
- Toggles setup line adds Kickoff and Tilt Guard.
- Research note: daily web search limit reached; the round builds on
  the sources already in docs/research.md.
- Tests: func_test adds 5 checks. The harness TILT phase checks the
  TILT PAUSE status. check.py adds 4.88.0 needles. Loader pinned to
  v4.88.0.

## 4.87.0
- Tilt Guard: new toggle (off by default). After 3 losses in a row
  Auto Queue pauses for 10 minutes with a TILT GUARD toast; a win or
  turning the toggle off resumes the queue. Diag adds a tilt guard
  line.
- Aerial landings: the Aerial Lab counts aerial landings and wheels
  down landings ("landings 4/5 wheels down").
- Research review in docs/research.md (Sidestrike Soccer Skills,
  Sidestrike Soccer Mechanics, GINX dribbling, Rocket Boost).
- Tests: func_test adds 9 checks. The harness adds a TILT phase.
  check.py adds 4.87.0 needles. Loader pinned to v4.87.0.

## 4.86.0
- Session assists: results assists count in the session; the session
  summary, Copy Session, About "Last session" and the saved session
  record keep them. The COACH line adds assists when there are any.
- Pass Lab (sim only): match_sim.py --pass-lab compares 2v2 with and
  without a team pass rule. Passing did worse in the sim (brain 4.79
  to 3.88 goals for, 1.58 to 1.75 against), so the bot does not pass
  on purpose.
- Research review in docs/research.md (Sidestrike Soccer Passing
  guide, NK Games Sideswipe guide 2026, 148apps Duos guide, ExitLag
  Sideswipe tips).
- Tests: func_test adds 5 checks. check.py adds 4.86.0 needles. Loader
  pinned to v4.86.0.

## 4.85.0
- Boost Lab: checks the boost left on every touch. Shows touches,
  touches that kept 30% boost or more, and touches that arrived empty
  (10% or less), with a short hint. New Reset Boost Lab button in
  Stats. Copy Stats and Diag add a BOOSTS line.
- Coach tip: 2 or more empty arrivals in a match now gives the tip
  "you arrived empty, keep 30% boost for the run back".
- Research review in docs/research.md (Sidestrike Soccer Boost Guide,
  Sideswipe Soccer Defense and Saves, Boost Economy and Aerials,
  Kickoffs guide).
- Tests: func_test adds 6 checks. check.py adds 4.85.0 needles. Loader
  pinned to v4.85.0.

## 4.84.0
- Saved session kickoffs: the session record keeps kickoff wins and
  losses, so About "Last session", Copy Session, Recent sessions and
  the end-of-session print show kickoffs after a reload.
- Recent sessions lines add "kickoffs 3/4" when that session played
  kickoffs.
- Live Kickoff Lab card: the Kickoff Lab card and the Tune Kickoff
  dropdown update while you play.
- Kickoff dropdown hint: shows the current auto pick ("Auto uses fake
  (75% in 4 kickoffs). Or force one kickoff.") and the forced pick.
- Research review in docs/research.md (GINX best 2v2 kickoffs,
  TechRaptor Sideswipe tips, Path of Botting movement, Synthar
  changelog).
- Tests: func_test adds 7 checks. check.py adds 4.84.0 needles. Loader
  pinned to v4.84.0.

## 4.83.0
- Session kickoffs: session summary, Copy Session and the About "Last
  session" card show kickoffs when there are kickoff results.
- Ex-Gaussian jump reaction: normal part (-20 to +20 ms) plus an
  exponential tail (mean 30 ms).
- Research review in docs/research.md (Vera ex-Gaussian reaction time,
  Sidestrike Soccer kickoff and practice guides).
- Tests: func_test adds 6 checks. check.py adds 4.83.0 needles. Loader
  pinned to v4.83.0.

## 4.82.0
- Band-limited tremor: humanizer tremor is smoothed noise (about 8 Hz)
  instead of white noise, amplitude drops by half at full stick and
  decays to zero when idle.
- Research review in docs/research.md (Vectree aim kinematics, SigmaDrift
  tremor damping, game-input-bypass OU tremor, Sidestrike Soccer 1v1).
- Tests: func_test adds 2 checks. check.py adds 4.82.0 needles. Loader
  pinned to v4.82.0.

## 4.81.0
- Kickoff selector in Tune: Auto (Kickoff Lab picker, default), FAKE,
  GOLD or SIMPLE. Forced kickoff shows in the Kickoff Lab card, the diag
  line and Copy Stats.
- Research review in docs/research.md (Sidestrike Soccer wiki, Mogz
  mechanics, gamebot.ai variance; skipped ideas listed).
- Tests: func_test adds 2 checks, harness forces Kickoff = GOLD.
  check.py adds 4.81.0 needles. Loader pinned to v4.81.0.

## 4.80.0
- Humanizer hold spread: right skewed hold (base 80 to 111 ms normal,
  15% add 0 to 38 ms, never over 150 ms; low 60 to 110 ms, high 100 to
  180 ms).
- COACH line adds kickoffs when there are kickoff results.
- Copy Stats adds a KICKOFFS line.
- Research review in docs/research.md; match_sim --kick-lab adds a SLOW
  row (0% against the sim rival, the bot does not pick it).
- Tests: func_test adds 2 checks. check.py adds 4.80.0 needles. Loader
  pinned to v4.80.0.

## 4.79.0
- Humanizer reaction hold: a big stick change (new direction, jump over
  0.8) holds the stick for a random 80 to 150 ms (low 60 to 110 ms, high
  100 to 180 ms) before the smoothing starts.
- Humanizer toggle text mentions the stick curve.
- Research review in docs/research.md (reaction hold adopted; easing,
  overshoot and idle drift skipped with reasons).
- Tests: func_test adds 4 checks, harness runs with Humanizer on.
  check.py adds 4.79.0 needles. Loader pinned to v4.79.0.

## 4.78.0
- Kickoff Lab: counts the next goal within 8 s after each kickoff, per
  kickoff strategy (FAKE, GOLD, PANCAKE, SIMPLE). New STATS card and a
  Reset Kickoff Lab button. The bot picks the best kickoff 2 of every 3
  kickoffs and tries the other one on the third.
- Coach tip when you lose more than half of 4 or more kickoffs.
- Diag line shows the kickoff line. match_sim has a new --kick-lab
  table. func_test adds 16 checks, harness plays a kickoff win and loss.
- Tests: check.py adds 4.78.0 needles. Loader pinned to v4.78.0.

## 4.77.0
- Stick smoothing: with Humanizer on, the stick moves toward the target
  along a short curve instead of snapping (0.5 per tick normal, 0.42
  high, 0.6 low). Off when Humanizer is off.
- Research review: docs/research.md has the 4.77.0 search notes and the
  match_sim results for boost feathering and fast aerial (both rejected).
- Tests: check.py adds 4.77.0 needles. Loader pinned to v4.77.0.

## 4.76.0
- Quality pass: decide checks the car, the car body and the ball (shows
  WAITING  game data and sends nothing); goalShape checks the arena and
  the goal; every car loop checks w.cars and car.body; readEnv checks
  w.cars before indexing the slot.
- Last error clears: when a step succeeds again, state.lastError is
  cleared, so the Game state card goes back to OK.
- Harness robustness: nulls out 11 game fields one at a time and checks
  that step never errors.
- Tests: check.py adds 4.76.0 needles. Loader pinned to v4.76.0.

## 4.75.0
- Auto Queue waits for the game: no queue call while ClientState.profile,
  ClientState.remotes and NetBridge.client are all nil.
- Ranked guard: ranked queue pauses when ping is over 180 ms or jitter is
  over 60 ms (toast "RANKED PAUSED  ping 200 ms" / "jitter 80 ms", Live
  card QUEUE PAUSED) and resumes with "RANKED RESUMED". Casual keeps the
  250 ms / 90 ms limits.
- Harness: checks the ranked guard and the game ready guard.
- Tests: check.py adds 4.75.0 needles. Loader pinned to v4.75.0.

## 4.74.0
- Auto Queue connection guard: Auto Queue pauses when ping is over 250 ms
  or jitter is over 90 ms (toast "AUTO QUEUE PAUSED  ping 320 ms" or
  "jitter 120 ms", Live card shows QUEUE PAUSED) and resumes when ping is
  180 ms or less and jitter 60 ms or less (toast "AUTO QUEUE RESUMED").
- Harness: checks the guard too (ping 400 ms -> no playPublic, ping 42 ms
  -> playPublic).
- Tests: check.py adds 4.74.0 needles. Loader pinned to v4.74.0.

## 4.73.0
- Bump counter: the bot reads the game bump fx event (car bump between two
  cars, ActionPredict.lua carbump). Every bump that involves your car
  counts for the match and shows in the COACH line as bumps N.
- Coach tip: when the rival bumps you 3 times or more in a match, the TIP
  says "keep space from the rival, you got bumped".
- Render: the Coach card second line adds bumps 2.
- Tests: check.py adds 4.73.0 needles. Loader pinned to v4.73.0.

## 4.72.0
- Aerial Lab per band: each height band (low, mid, high) has its own lead
  counts and its own best jump lead. The bot uses the band's best lead 2
  of every 3 tries and explores the next one on the third. After each
  match it tunes every band by smoothed hit rate (hits + 1) / (tries + 2).
- Card text: the STATS Aerial Lab card shows the lead per band:
  "lead low 0 s  ·  mid +0.08 s  ·  high 0 s  ·  games 3".
- Tests: func_test adds 8 per band checks (1407 total). check.py adds
  4.72.0 needles. Loader pinned to v4.72.0.

## 4.71.0
- Aerial Lab polish: the STATS card shows the hit rate in percent
  (hits 5/9 (56%) · low 2/4 mid 3/4 high 0/1); the saved table is repaired
  on load (bad numbers, missing bands or leads, negative tries).
- Course and showcase toasts: "COURSE  map test run, the bot waits" and
  "SHOWCASE  the bot waits". The Game state card adds course and showcase.
- Tests: func_test adds 7 Aerial Lab checks (1399 total). check.py adds
  4.71.0 needles. Loader pinned to v4.71.0.

## 4.70.0
- Aerial Lab: new STATS card with aerial hits and tries per height band
  (low < 4 m, mid 4 to 8 m, high > 8 m) and the best jump lead. The bot
  tries three jump leads (-0.08 s, 0 s, +0.08 s): best lead 2 of every 3
  tries, explore the next one on the third. After each match it picks the
  best lead by smoothed hit rate (hits + 1) / (tries + 2) and saves it.
- Reset Aerial Lab button in STATS Actions.
- Match simulator: python tools/match_sim.py --aerial-lab --matches 12
  runs the three leads and prints tries, hits, hit rate and the best lead.
- Diagnostics: diag() adds the Aerial Lab line.
- Tests: func_test adds 26 Aerial Lab checks (1392 total). check.py adds
  4.70.0 needles. Loader pinned to v4.70.0.

## 4.69.0
- Docs and text pass: README, docs and CHANGELOG checked for version 4.68.0,
  the Game state card, the new toasts and the load crash fix, in basic
  English. Panel and toast texts checked for typos.
- Toast text: "BAD RUN: AGGRO DOWN" is now "BAD RUN  aggro down", the same
  style as the other toasts.
- README tests and files now list the offline harness (tools/run_harness.py,
  tools/offline_harness.lua), and the match test steps explain how to read
  the Game state card.
- Tests: check.py adds 4.69.0 needles. Loader pinned to v4.69.0.

## 4.68.0
- Game state card: title now shows the status (Game state · OK / WAIT /
  ERROR) and the render has a green OK pill. The line adds queue, party N,
  tourney, afk and rejoin when they apply.
- Party invite toast: listens to the game partyInvite event and toasts
  "PARTY INVITE  <name>" (or "PARTY INVITE  someone invited you").
- Harness end to end: tools/run_harness.py now checks the auto play path,
  not only the load: drive toward the ball (attack 60/60), drive back
  (defend 60/60), stop when Auto Play is off, stop in the Goal phase,
  playPublic for Auto Queue in the lobby, re-hook Controls.sample, and
  Controls.sample restored on stop.
- Tests: check.py adds 4.68.0 needles. Loader pinned to v4.68.0.

## 4.67.0
- Load crash fixed: pushCmd and step were functions with fields
  (pushCmd.fire, step.clock). Luau does not allow fields on functions, so
  4.55.0 to 4.66.0 failed at load. pushCmd is now a callable table and the
  step clock lives in state.stepClock.
- Step error capture: the Heartbeat loop saves the exact error in
  state.lastError and warns "step error: ..." once.
- Game state line: new Home card "Game state" with game ok, session,
  state, world, car, ball and last error. getgenv().SidestrikeWraith.diag()
  returns the diag text.
- Hook check: every 2 s the bot re-hooks Controls.sample if the game
  replaced it (warns once).
- Init notice: if the game modules are not ready, the bot warns and shows
  a small notice with the exact error for 12 s.
- Empty modules warning: if ClientState and NetBridge have no data after
  12 s, the bot warns once.
- Offline harness: tools/offline_harness.lua + tools/run_harness.py run the
  real script in a mock Roblox sandbox with a fake 1v1 match.
- Tests: check.py adds 4.67.0 needles. Loader pinned to v4.67.0.

## 4.66.0
- No rewards toast: when a match ends with no reward and it was not ended
  early or finished by a bot, the bot toasts "NO REWARDS  no toolbox this
  match" (ResultsScreen.lua "No Rewards This Match" / "No Toolbox").
- Freeplay reset hint: the freeplay toast now says "FREEPLAY  practice is
  waiting for you  ·  reset car and ball in the game menu" (ClientHUD.lua
  "Reset Car And Ball").
- UI: the Stats render Coach card adds a second line "event pts 190  ·
  dodges 4  ·  power 2  flip 5", same as the panel Coach line.
- Tests: check.py adds 4.66.0 needles. Loader pinned to v4.66.0.

## 4.65.0
- Match drop toolbox: rewardText says "TOOLBOX  match drop" for a normal
  toolbox drop (ResultsScreen.lua "Match Drop").
- Freeplay toast: when session.kind is "freeplay" and no drill is active
  the bot toasts "FREEPLAY  practice is waiting for you" once
  (ClientHUD.lua "Practice Is Waiting For You").
- Drill toast: when ClientState.drill is set the bot toasts "DRILL  retry
  shot is in the game menu" once (ClientHUD.lua "Retry Shot").
- UI: the Home render shows the active Freeplay card with the new
  "No clock  ·  No score" labels.
- Tests: func_test adds the match drop label (1366 checks). check.py adds
  4.65.0 needles. Loader pinned to v4.65.0.

## 4.64.0
- Ranked tag in the live status: matchTag returns "RANKED" when
  session.ranked is true (ClientHUD.lua session.ranked).
- Replay hint: phaseStatus REPLAY adds "  ·  Stop Watching skips"
  (ClientHUD.lua "Stop Watching").
- Spectate toast: when session.spectating turns true the bot toasts
  "WATCHING  you are watching this match" once (ClientHUD.lua "You Are
  Watching This Match").
- Tests: func_test adds the ranked tag and replay hint (1366 checks).
  check.py adds 4.64.0 needles. Loader pinned to v4.64.0.

## 4.63.0
- Ranked leave warning: the Queue Type dropdown description now says
  "Leaving ranked counts as a loss." (ClientHUD.lua "Leave (Counts As A
  Loss)" for ranked matches).
- Map fallback: mapLabel takes an optional session map id and the You card
  falls back to ClientState.session.map when arenaId is empty
  (ClientHUD.lua refreshMapBtn).
- Pause toast: when ClientState.paused is true during a match the bot
  toasts "PAUSED  the match keeps running for everyone else" once
  (ClientHUD.lua PauseNote).
- Tests: func_test adds the session map fallback (1364 checks). check.py
  adds 4.63.0 needles. Loader pinned to v4.63.0.

## 4.62.0
- Scorer title and streak in the goal toast: goalSpeedText takes an
  optional info table and adds the scorer's roster title and win streak
  for other players' goals (ClientHUD.lua ScoredBy: roster[slot].title.text
  and roster[slot].streak). The goal toast passes the title-cased title
  and streak from the roster entry.
- Forfeit vote loss note: forfeitText now says "leaving counts as a loss"
  (ClientHUD.lua "Leave (Counts As A Loss)").
- Daily toolbox reset toast: when the results reward hits the daily
  toolbox cap, the bot stores the reset time in state.dailyResetAt and
  toasts "DAILY LIMIT  toolbox reset ready" once it passes
  (ResultsScreen.lua "Daily Limit Has Reset").
- Freeplay card: freeplayText adds "No clock  ·  No score" (ClientHUD.lua
  freeplay HUD labels).
- UI: the Home render shows the You card extras (title, VIP, owned,
  equipped) and the season end line in the Game profile card.
- Tests: func_test adds the scorer title/streak, forfeit note and freeplay
  labels (1361 checks). check.py adds 4.62.0 needles. Loader pinned to
  v4.62.0.

## 4.61.0
- Daily toolbox limit reset: rewardText takes an optional now time and
  adds "  ·  resets in Xh Ym" (or "Ym") to "TOOLBOX  daily limit"
  (ResultsScreen.lua: 86400 - server time % 86400). earningsText and the
  results block pass os.time().
- Drill, course and showcase guard: readEnv also requires
  ClientState.drill, ClientState.course and ClientState.showcase to be
  nil, so Auto Play stays off in the game's own drills, courses and
  showcase (ClientHUD.lua drillOwns / showcase).
- Dodge count in COACH: the fx listener counts "dodge" fx for your slot
  (slot is arg 5, ClientWorld.lua u385.dodge) in state.match.dodges and
  the COACH line adds "  |  dodges N".
- Tests: func_test adds the daily limit reset time (1353 checks).
  check.py adds 4.61.0 needles. Loader pinned to v4.61.0.

## 4.60.0
- Mode word goal toast: goalSpeedText returns "BASKET!" for hoops and
  "POINT!" for volleyball (Modes.lua word, ClientHUD.lua goal phase)
  instead of "" and keeps the team / YOU / OWN GOAL / scorer suffix.
  Soccar still shows "GOAL  <km/h>".
- Event points in COACH: the fx listener adds the game's event points for
  your plays (aerial 20, fliphit 30, powershot 40, save 50, goal 100;
  CarBallConfig.Points and ActionPredict.lua) to state.match.points, and
  the COACH line adds "  |  event pts N" when above 0.
- Tests: func_test adds the mode word goal toast (1350 checks). check.py
  adds 4.60.0 needles. Loader pinned to v4.60.0.

## 4.59.0
- Premium pass hint: new pure function premiumPassText(premium, running,
  tier) returns "PREMIUM PASS  tier N rewards waiting" when the pass is
  not premium, still running and tier > 0 (HomeScreen.lua Premium Would
  Have Given You). step() shows it once per session
  (state.premiumHintSeen).
- Profile fallback: profileProgress reads profile.tier, profile.premium
  and profile.running when profile.season is not a table (HomeScreen.lua
  uses those top-level fields too).
- Touch setting: gameSettingsText adds the touch flag to the extras line
  ("Air roll %s  ·  Touch %s", ClientState.settings.touch, default off).
- Top-level locals trimmed: RANKS and RANK_GOALS moved inside makeUI,
  VOLLEY_CLEAR_Y inlined.
- Tests: func_test adds premiumPassText and the touch flag (1346 checks).
  check.py adds 4.59.0 needles. Loader pinned to v4.59.0.

## 4.58.0
- Season end line: new pure function seasonEndText(endsAt, now, running)
  returns "Season ended" when running is false or endsAt is in the past,
  "Season ends in <dur>" otherwise and "" without endsAt (HomeScreen.lua
  Seasons.leftText). profileProgress reads profile.season.endsAt and
  profile.season.running; progressReport and the Home Game profile card
  add the line.
- VIP perk in the You card: youExtraText takes a third vip flag and adds
  "VIP +25% XP" when profile.perks.shopplus is true (HomeScreen.lua VIP
  offer). refreshYou passes it.
- Camera zoom clamp: gameSettingsText clamps camZoom to 0.8..1.4
  (ClientState.CAM_ZOOM_MIN / CAM_ZOOM_MAX).
- Top-level locals trimmed: KEYS and DRILLS moved inside makeUI, unused
  SIZES removed.
- Tests: func_test adds seasonEndText, the VIP line and the zoom clamp
  (1343 checks). check.py adds 4.58.0 needles. Loader pinned to v4.58.0.

## 4.57.0
- Game settings sixth line: gameSettingsText adds goalFlashes,
  freeplayMusic, lockJoystick and rollButtonAir (ClientState.lua
  defaults: on, off, off, off):
  "Goal flashes on  ·  Freeplay music off  ·  Lock stick off  ·  Air roll
  button off".
- Double bolts note: new pure function doubleBoltsText(count, price)
  returns "DOUBLE BOLTS  ready  ·  P" or "DOUBLE BOLTS  ready" when
  profile.stats.doubleBolts > 0 (ResultsScreen.lua refreshDouble). The
  results block shows it once per match.
- GO! and FULL TIME toasts: step() tracks the match phase
  (state.phaseSeen) and shows "GO!" when Countdown turns into Play and
  "FULL TIME" when the phase reaches End (ClientHUD.lua).
- Top-level locals trimmed: the one-line dbOu helper is inlined.
- Tests: func_test adds doubleBoltsText and the sixth settings line (1333
  checks). check.py adds 4.57.0 needles. Loader pinned to v4.57.0.

## 4.56.0
- Lost streak toast: new pure function lostStreakText(lost, price) returns
  "" when lost < 2, "STREAK LOST  N wins  ·  restore P" with the restore
  price or "STREAK LOST  N wins". step() reads profile.stats.lostStreak and
  profile.shop.prices.streak_restore (HomeScreen.lua offerStreakRestore)
  and shows one toast per value (state.lostStreakSeen).
- Inventory in the You card: new pure function ownedText(owned, equipped)
  counts profile.owned true entries and profile.equipped entries
  (ClientState.lua owned/equipped) and returns "  ·  N owned  ·  M
  equipped". refreshYou appends it to the You card.
- Goal scorer name: goalSpeedText takes an optional scorer name and adds
  "  ·  <name>" for other players' goals (ClientHUD.lua Scored By shows
  roster[scorerSlot].name). step() passes ginfo.name.
- Starter hint toast: new pure function starterHintText(tutorialDone,
  openedToolbox, drawTier, crates) returns "TUTORIAL  not done yet" or
  "TOOLBOX  first one waiting" (ClientMenu.lua firstToolboxWaiting,
  HomeScreen.lua tutorial pip). step() shows it once per session
  (state.starterHintSeen).
- Top-level locals trimmed: neutral, mirror and fire moved onto pushCmd.
- Tests: func_test adds lostStreakText, ownedText, starterHintText and the
  goal scorer name (1329 checks). check.py adds 4.56.0 needles. Loader
  pinned to v4.56.0.

## 4.55.0
- You card title and Not Saved: new pure function youExtraText(titleLabel,
  persistent) returns "  ·  Title <name>" from profile.title (LocData.title,
  ClientMenu.lua) and "  ·  Not saved" when profile.persistent is false.
  refreshYou reads ClientState.profile inside pcall and appends it.
- Join gift toast: new pure function joinGiftText(gift, itemName) returns
  "JOIN GIFT  <item>" or "JOIN GIFT  ready". step() watches profile.joinGift
  (item id, HomeScreen.lua showJoinGift), looks up LocData.item once per
  gift (state.joinGiftSeen) and shows one toast.
- Game settings audio line: gameSettingsText adds a fifth line with
  volume, musicVol, goalVol, pinVol and matchMusic:
  "Audio 100%  ·  Music 100%  ·  Goal 100%  ·  Pin 100%  ·  Match music on".
- Party names: new pure function partyNames(party) reads up to four
  member names (party.members[i].name, ClientMenu.lua onParty) and
  partyWaitLine(wait, partySize, names) adds them in parentheses:
  "PARTY OF 3 (Ana, Bob)  ·  waiting for leader  ·  ". step() stores
  state.partyNames.
- Top-level locals trimmed to stay under the Luau register limit: warmup
  times in WARMUP_T, volley clear height in VOLLEY_CLEAR_Y, step clock on
  step.clock, FPS window / stop flag / job id in conns, remotes and
  LOADER_CMD inlined.
- Tests: func_test adds youExtraText, joinGiftText, partyNames, party
  wait names and the audio line (1315 checks). check.py adds 4.55.0
  needles. Loader pinned to v4.55.0.

## 4.54.0
- Game settings card: new pure function gameSettingsText(settings) builds
  four lines from ClientState.settings (camera mode, zoom, smooth, side,
  aim, roll, stick roll, jump boost, effects, low fx, shake, goal fx,
  music, quick chat, popups, trades, help). The Tune page has a new Game
  settings paragraph; step() refreshes it every 0.5 s when it changes.
- Freeplay card and infinite boost: new pure function freeplayText(localSim,
  unlimited, goalsOn) returns "Not in freeplay" or "Freeplay  ·  Infinite
  boost  ·  Goals on" / "Normal boost" / "Goals off" (ClientState.localSim,
  localUnlimited, freeplayGoals, NetBridge.lua). The Home page has a new
  Freeplay paragraph. The boost governor skips the tank and the reserve
  when ClientState.localUnlimited is true.
- Own goal toast: goalSpeedText(ev, myTeam, mode, mySlot, own) adds
  "  ·  OWN GOAL" when the scorer slot is not in the roster (scorerSlot 0
  or nil, same rule as ClientHUD.lua Own Goal). step() passes ownNow.
- Interp line: new pure function interpText(interp) ("85 ms" or "-") and
  the Server card adds "Interp %s" from ClientState.interp.
- Toolbox pick toast: new listener on ClientState "cratePick" ({ ok, kind,
  id, dupe }) and pure function cratePickText(p): "TOOLBOX  new item",
  "TOOLBOX  duplicate", "TOOLBOX  crate" or "TOOLBOX  item". step() shows
  one toast per pick; stop() removes the listener.
- Private match tag: new pure function botSkillName(skill) (rookie Easy,
  allstar Hard, supersonic Insane, else Normal) and matchTag(kind, practice,
  session) adds the party code, bots on/off and the bot level for private
  matches (session.code, session.botFill, session.botSkill).
- Shot Trainer: the fx listener also logs "powershot" and "fliphit" for
  my slot (ClientWorld.lua u385), so those hits confirm a shot too.
- Top-level locals trimmed (listener handles in offs, step clock in
  stepClock, hook and connections in conns) to stay under the Luau
  register limit; func_test runs its tests inside runTests() for the same
  reason.
- Tests: func_test adds own goal, cratePickText, gameSettingsText,
  freeplayText, interpText, botSkillName, private match tag and the
  powershot / fliphit acts (1300 checks). check.py adds 4.54.0 needles.
  Loader pinned to v4.54.0.

## 4.53.0
- Reward drops in the toast: rewardText now adds the bolt boosts
  (reward.bonusCoins, "BOOST +12"), the toolbox (reward.crate with
  reward.crateWhy: "TOOLBOX +1", "TOOLBOX  first win" or "TOOLBOX  daily
  limit" when capped), extra toolboxes (reward.extraCrates, "TOOLBOXES
  +2") and a blueprint (reward.blueprint, "BLUEPRINT +1"), same fields
  as ResultsScreen.lua. The lifetime Bolts total now includes bonusCoins
  and Stats.data.lastReward keeps the drop fields so the Last line in
  Earnings shows them.
- Save toast: the fx listener handles the game's "save" event
  (ClientWorld.lua u385.save: "save", slot) and stores state.saveFx.
  New pure function saveText(mine, mate) returns "SAVE  big block" for
  your own save, "SAVE  teammate" for a teammate and "SAVE  rival" for
  an opponent; step() shows one toast per save.
- Server notices: new listener on the ClientState "notice" event (text,
  kind) and pure function noticeText(text, kind): "BADGE  <text>" for
  badge notices, "NOTICE  <text>" for other server text. step() shows
  one toast per notice.
- Admin announcements: new listener on the ClientState "announce" event
  ({ text, name }) and pure function announceText(p):
  "ANNOUNCE  <name>: <text>" (or "ANNOUNCE  <text>" without a name).
  step() shows one toast per announcement.
- Ranked ranks line: rankFromMmr moved to the stats helpers. New pure
  functions rankEntryLabel(entry) and rankedRanksText(ranked) build the
  line for the Queue page from ClientState.profile.ranked keys "1", "2",
  "3" and "m" (ClientMenu.lua): "1V1 APEX I  ·  2V2 HYPERDRIVE III  ·
  3V3 -  ·  MUTATORS -". The Queue page has a new Ranked ranks
  paragraph, refreshed with the game profile and the ladder.
- Tests: func_test adds the reward drops, saveText, noticeText,
  announceText, rankEntryLabel and rankedRanksText (1274 checks).
  check.py adds 4.53.0 needles. Loader pinned to v4.53.0.

## 4.52.0
- Hit stats from the game: the fx listener now handles the game's own
  "hit" event (ActionPredict.lua onTouch: x, y, approach speed, ball
  speed, slot, angle, only for hits over 8 m/s and for the local slot).
  It stores state.fxHit and adds the match hit count, top hit and top
  ball speed. New pure function hitText(hits, topHit) returns
  "  |  hits 5  top 38 m/s" (empty before the first hit) and the Coach
  line adds it after touches. The Shot Trainer counts a hit when the
  game fires "hit" after the shot starts, so fast touches count even
  when the car is not close to the ball.
- Flip reset confirmation: the fx listener stores state.fxResetAt from
  the game's "flipreset" event (CARNET_LocalPlay.lua on the car
  ballreset event, Vehicle.applyBallReset). New pure function
  stallReset(counterReset, fxAt, lastFxAt, lastResetAt, now) counts a
  stall reset when the jump / dodge counters come back or when the game
  confirms the reset, once in a 0.25 s window, so the stall chain and
  the STALL CHAIN shot trainer are more reliable.
- Flip shot confirmation: the fx listener also logs "critical" (dodge
  shot) and "dodgehit" (jump shot) for the local slot
  (ActionPredict.onActionShot). FX_SHOT_ACTS adds "critical" to FLIP
  SHOT, GOLD SHOT, WHITE SHOT, DRIBBLE FLICK and PURPLE SHOT, and adds
  STALL TO GOLD and STALL TO PURPLE.
- Rival card title and streak: new pure function titleCase(s) (same
  rule as ClientHUD.lua titleCase) and rivalText(name, rec, info) adds
  the rival's roster title and streak (ClientHUD.lua roster: title.text,
  streak) before the goals, for example "RIVAL  shadow  ·  Rookie  ·
  streak 3  ·  3 goals (1 high)  ·  2W 1L". step() reads them from the
  rival roster entry and passes them to UI.setRival.
- Tutorial guard: sessionState returns TUTORIAL for session.tutorial
  (ClientState.isTutorial) and readEnv skips auto play in the tutorial
  session.
- Goal toast YOU: goalSpeedText takes a 4th argument mySlot. When the
  local player touched the ball last and the local team scored
  (CARNET_LocalPlay goal fx scorerSlot), the toast says
  "GOAL  95 km/h  ·  YOU" instead of YOUR TEAM.
- Tests: func_test adds hitText, stallReset, titleCase, the rival title
  and streak, the tutorial session state, the YOU goal toast and the
  critical shot acts (1246 checks). check.py adds 4.52.0 needles.
  Loader pinned to v4.52.0.

## 4.51.0
- Results screen next action: new pure function nextQueueAction(res, session)
  follows ResultsScreen.lua setButtons. Private matches: rematch when
  res.canRematch is true, else wait (WAITING FOR HOST). Tournaments: wait
  (BACK TO BRACKET), no queue. Party follower: wait (WAITING FOR LEADER).
  Match server: nextMatch. Ranked: playRanked with { mutators = true,
  sizes = {} } for mutators or the team size. Else playPublic with the
  mode and size. manageQueue now calls ClientState.act(act, arg) from it
  (no more leaving a private party or a tournament to queue public), and
  decide() shows the action on the Live card while in results (REMATCH,
  NEXT MATCH, QUEUE, WAITING FOR HOST, WAITING FOR LEADER, BACK TO
  BRACKET) when Auto Queue is on. queueSize and queueMode moved to the
  stats helpers so the pure function can use them.
- Replay and pause status: phaseStatus takes a 4th argument replaying
  (ClientState.replaying, set by ClientWorld startReplay and cleared when
  the replay ends). During the Goal phase the Live card shows GOAL score
  with YOUR TEAM / OTHER TEAM during the goal lead and REPLAY score only
  while the replay is really playing (not skipped); the action shows GOAL
  or REPLAY. When ClientState.paused is true (pause menu, help or
  settings open) the status shows PAUSED and the action MENU OPEN.
- Ping too high warning: new pure functions netWarnMs(netLive, netRtt)
  and pingText(ms, netLive, netRtt) follow ClientHUD.lua (netLive and
  MAX_RTT 0.3 < netRtt). The Server card shows Ping 320 ms · Too high to
  play with the game's own RTT, and the mini HUD ping shows that RTT in
  orange.
- Minigames queue label: queueStatusText shows MINIGAMES 1V1/2V2 when
  queue.modes has more than one mode and the queue is not ranked
  (QueueStrip.lua playlistName), instead of the single mode name.
- Starter help and boost power: mutatorsText adds Starter help for
  mut.starterHelp (1, 2 or true; World.lua starterStep). jumpTimeForHeight
  and aerialJumpLead take an optional boostScale (mut.boostStrengthScale,
  Vehicle.lua tickBoost 21.5 * scale); the 0.72 s low-aerial floor now
  only applies to balls below 9 m so high balls use the scaled lead. The
  boost governor skips boost when boostAlong (0.8 * stick + 0.2 * car
  forward, or car forward with no stick) is 22 m/s or more (maxBoostSpeed
  2200 UU/s), where the game adds no boost speed.
- Tests: func_test adds nextQueueAction, netWarnMs, pingText, boostAlong,
  the replaying phase status, the minigames queue label, Starter help and
  the boost power jump timing (1219 checks). check.py adds 4.51.0
  needles. Loader pinned to v4.51.0.

## 4.50.0
- Car speed per mode: new pure function carSpeed(mut) returns the car top
  speed from the vehicle preset (Tuning.VehicleVariants): 17.25 m/s for
  medpace (1725 UU/s, used by hoops and volleyball) and 14.5 m/s for
  standard (1450 UU/s). searchPlan takes bounds.speed (aerial reach
  d / (speed + 1.0) + 0.35, ground d / (speed + 0.5) + 0.10, same numbers
  as before at 14.5), the "beaten to the ball" check divides by
  carSpeed(w.mut) and aerialJumpLead takes an optional speed (default
  14.5) that scales the sideways limit (cap 12 m * speed / 14.5).
- Replay, spectating and test drive safety: readEnv keeps auto play off
  when session.replay, session.spectating, session.testDrive or
  state.practice is set. New pure function sessionState returns REPLAY,
  SPECTATING, TEST DRIVE, FREEPLAY or PRACTICE; decide() shows it as the
  Live card status and sets the action to WATCHING for replay and
  spectating.
- Match tag in the Live card: new pure function matchTag(kind, practice)
  returns PRIVATE, TOURNAMENT or PRACTICE (ClientState.session.kind and
  state.practice). decide() prefixes the live status with the tag
  (PRIVATE  2 - 1  1:12) and practice shows PRACTICE with no score or
  clock. phaseStatus countdown uses max(1, ceil(phaseEnd - now)) like
  ClientHUD, so it never shows 0.
- Goal speed toast: the fx listener now also handles the game "goal"
  event (team, x, y, scorerSlot, speed m/s) and stores it in state.goalFx.
  New pure function goalSpeedText returns GOAL  95 km/h  ·  YOUR TEAM (or
  OTHER TEAM), hidden in hoops and volleyball and when speed is 0, same
  as ClientHUD GoalSpeed.kmh. step() toasts it once per goal.
- Game profile win rate: profileStatsText adds the win rate next to the
  wins when matches > 0 (30 wins (63%)).
- Reward balance: rewardText appends Balance N when reward.totalCoins is
  present (ResultsScreen balance line).
- You card live mode and clock: refreshYou prefers the live match mode
  (session.mode or state.mode while session.phase == "match") over the
  queued mode. UI.setClock now passes just the clock (m:ss, empty at
  End) and refreshLive skips it when the status title already shows it.
- Tests: func_test adds carSpeed, searchPlan bounds.speed, aerialJumpLead
  speed, matchTag, sessionState, goalSpeedText, the win rate, the reward
  balance and the countdown clamp (1163 checks). check.py adds 4.50.0
  needles. Loader pinned to v4.50.0.

## 4.49.0
- Live match phases: new pure function phaseStatus reads ClientState.state
  (phase, phaseEnd, scorer, replay, skipped, s1, s2) and returns
  KICKOFF N · score during Countdown, GOAL score · YOUR TEAM / OTHER TEAM
  when a goal is scored, REPLAY score during the goal replay and FULL TIME
  score at the end. decide() uses it for the Live card status when the bot
  is not playing (Countdown, Goal, End) and sets the action to GET READY,
  GOAL, REPLAY or FULL TIME. Two new toasts fire once per match: 30
  SECONDS  push for the goal and 10 SECONDS  last push (only in Play, not
  in overtime, when clockEnd is set). readEnv falls back to state.mode
  when session.mode is missing.
- Mutators card and boost reserve: mutatorsText adds Car bumps
  (carCollision), Ball cube / Ball puck (ball shape), Seek (seek) and Goal
  lock (goaltend == "noBoostAndJump"). The four remaining hardcoded
  me.boost > 30 checks (keeper jump, keeper boost, plan boost, fallback
  boost) now use boostReserve(w.mut, 10), so the mutator tank scale
  applies everywhere.
- Forfeit vote toast: the bot listens to ClientState.on("forfeit")
  ({ votes, needed, voted, expiresIn }) and step() toasts
  FORFEIT VOTE  votes/needed  ·  open the menu to vote once per new vote
  when you have not voted yet (pure function forfeitText). The listener is
  disconnected in stop().
- Queue follower note: queueStatusText appends "leader queued" when
  queue.follower is true (the party leader started the search).
- You card map and ranked fallback: new pure function mapLabel reads
  ClientState.arenaId / customMap and the You card on HOME shows
  Map STANDARD / HOOPS / VOLLEY / CUSTOM. Stats.record uses session.ranked
  when res.ranked is nil (res.ranked == false stays casual).
- Tests: func_test adds phaseStatus, forfeitText, mapLabel, the new
  mutator flags, the follower queue line and the ranked fallback
  (1125 checks). check.py adds 4.49.0 needles. Loader pinned to v4.49.0.

## 4.48.0
- Ping jitter: new pure function pingJitter reads ClientState.jitterWindow
  (the last 2 s of snapshot age, server time minus snapshot time; the game
  widens its interp buffer by max - min + 0.035 s, 0.055..0.16 s) and
  returns the spread in ms (needs 12 samples, like ClientState.stepInterp).
  New pure function netLead = 0.05 + clamp(ping / 2000, 0, 0.15) +
  clamp(jitter / 2000, 0, 0.08) replaces the old ping-only aim lead. The
  Server card shows Jitter N ms and the mini HUD ping turns orange when
  ping is over 120 ms or jitter is over 60 ms.
- Rank result notes: rankResultLines now shows the new MMR total with the
  change when res.rank.mmr is sent (MMR  1459  +18) and the loss notes
  from ResultsScreen showRank: reduced (LOSS REDUCED  teammate left),
  boosted (UNDERDOG BONUS) and shielded (top scorer, top scorer and lower
  rated team, lower rated team).
- Game profile stats: progressFromProfile reads wins, goals, assists,
  saves and shots from profile.stats (ClientMenu.lua stat keys) and
  profileStatsText shows them after the win streak and matches. The Game
  profile card on HOME and Copy Stats use the full record.
- Mutator boost reserve: new pure function boostReserve scales the 30
  fuel reserve (10 near the ball) by mut.maxBoostScale clamped 0.25..4.0
  (Vehicle.lua sets the max fuel to maxBoostFuel * maxBoostScale, 100 *
  scale, or infinite below 0). The boost governor uses it instead of the
  fixed 30 / 10.
- Shot Trainer game acts: the bot hooks ClientState.on("fx") and records
  the game's own act events for my slot (ActionPredict.lua: aerial needs
  0.35 s in the air, ball speed over 30 and ball y over 10 studs; fliphit
  and powershot come from a flip hit). New pure functions fxActNames and
  fxActHit confirm a Shot Trainer hit for AERIAL, CEILING SHOT and
  BACKBOARD (aerial), FLIP SHOT, GOLD SHOT, WHITE SHOT and DRIBBLE FLICK
  (fliphit or powershot) and PURPLE SHOT (any of the three). The touch
  check stays as a fallback. The listener is disconnected in stop().
- Tests: func_test adds pingJitter, netLead, boostReserve, fxActNames,
  fxActHit, the rank result notes and MMR total, and the full game
  profile record (1098 checks). check.py adds 4.48.0 needles. Loader
  pinned to v4.48.0.

## 4.47.0
- Volleyball net: ArenaProfile.lua ModeData.volleyball has a ball-only
  forcefield at x = 0 from 0.525 m to 8.225 m (corners -110..660 UU
  lifted by 1.625 m) and the ball radius is 1.5 m, so the ball center
  must cross above 9.725 m. New pure functions volleyClearY,
  volleyCrosses and volleyLob. From the own side the bot aims a lob over
  the net (volleyLob scans hit angles so the ball clears the wall and
  lands inside the opponent's floor box; fallback 1.0, 15.5) and shows
  NET POP; on the other side it aims at their floor and shows SPIKE.
  When the predicted path already crosses the net above the wall, the
  bot returns LET IT GO. The keeper block is off in volleyball so the
  lob plan saves the ball; the clear aim uses modeAim with the attack
  sign.
- Aerial jump timing: new pure function aerialJumpLead (jumpTimeForHeight
  + 0.06 s, never less than the old 0.72 s; sideways limit min(12, 14.5
  * lead + 2) * reach, height limit 25 m; low balls keep bp < 9.0). The
  aerial jump now uses the ball height instead of the fixed 0.72 s and
  bp < 9.0. Hoops and volleyball predict the ball 240 steps (2 s)
  instead of 156 (1.3 s). Shot catalog AERIAL timing text updated to
  "jump by ball height + boost". match_sim adds a jump_lead = height
  config: same 8-0-0 and 2.25 aerial tries as the fixed timing.
- Arena bounds: new pure function arenaBounds reads ArenaProfile extent
  (UU / 100, or studs.extent * 0.315789): standard +-24.6 m (goal line
  2560 UU minus 1 m), hoops -29.33..29.32 m, volleyball -32.39..32.30 m,
  top 25.04 / 26.57 m. searchPlan takes bounds and clamps ground approach
  points to the floor (0.6) instead of rejecting them.
- Mutators reach: new pure function mutReach = clamp((ballScale +
  vehicleScale) / 2, 0.6, 2.0). Ground hit, flip, flip shot, dribble
  flick, purple bounce, wall pinch and the aerial sideways reach scale
  with it.
- Party wait and match server: manageQueue checks ClientState.partySize
  and ClientState.isPartyLeader; a party member waits for the leader
  (status PARTY, toast "PARTY  waiting for leader", Queue status line
  prefix "PARTY OF 3  ·  waiting for leader", Live action WAITING FOR
  LEADER). matchNotes adds "MATCH SERVER  next match" when
  res.matchServer is set.
- Tests: func_test adds volleyClearY, volleyCrosses, volleyLob, modeAim
  over the net, arenaBounds, mutReach, aerialJumpLead, partyWaitLine and
  the match server note (1056 checks). check.py adds 4.47.0 needles.
  Loader pinned to v4.47.0.

## 4.46.0
- Heatseeker: predictBall copies the live seek state (World.seekState /
  World.setSeek: seekTeam, seekSpeed, seekCd) into the prediction world,
  so the predicted path curves toward the goal like the real ball. New
  pure functions seekPlan, pathHitsGoal and seekStepAside. When the ball
  is flying at the other goal (seekTeam is your team) and the predicted
  path enters that goal, the bot steps out of the ball line (LET IT GO)
  instead of blocking it; in the air it holds. When the ball flies at
  your goal the bot touches it to flip the seek back.
- Overtime: new pure function liveScoreText adds OT to the score line
  when ClientState.state.ot is set (Home Live card and clock line). A
  toast says "OVERTIME  next goal wins" once per match.
- Match notes: matchNotes reads res.kind, res.challenge and
  res.partyFollower (ResultsScreen setButtons) and adds PRIVATE MATCH,
  CHALLENGE MATCH, TOURNAMENT MATCH (when there is no series) and
  PARTY MATCH  leader picks next.
- Mutators: jumpTimeForHeight takes a gravity scale (9.81 *
  mut.gravityScale) and the keeper passes the live world gravity; new
  pure function mutatorsText lists the active mutators (Gravity 0.5,
  Car 1.2, Jumps 2, ...) or returns empty for standard rules. Home has a
  Mutators card updated from the live world.
- Season Pass Premium: progressReport and the Home Progress card show
  "Pass Tier 8 Premium" when profile.season.premium is true.
- Tests: func_test adds seekPlan, pathHitsGoal, seekStepAside,
  liveScoreText, mutatorsText, gravity-scaled jump time, match kind notes
  and the Premium tag (1015 checks). ui_mount checks the Mutators card
  and the Premium tag. check.py adds 4.46.0 needles. Loader pinned to
  v4.46.0.

## 4.45.0
- Defense Only stance fix: new pure function defenseHome. The home spot
  was the center of the goal box (inside the goal pocket, behind the goal
  line), so the car waited inside its own goal. It now uses the signed
  goal line (goalBox line) 3.5 units in front: standard -22.1 / +22.1,
  hoops -16.6, volleyball -2.55.
- Action stats: new pure functions actsFromResult, actsAdd and actsText.
  Stats.record reads res.players[mySlot].acts (goal, assist, save,
  powershot, fliphit, aerial, shot; falls back to goals / assists / saves /
  shots when acts is missing) and adds the totals to Stats.data.acts. STATS
  has an Action stats card, Copy Stats adds an ACTION STATS line and the
  COACH line adds power and flip counts when the game sends them.
- Overtime and duration: match entries save ot (res.overtime) and dur
  (res.duration in seconds); new pure function matchTimeText shows
  "OT  ·  4:32" in Match history, Last match and Copy Last Match.
- Tournament series note: matchNotes reads res.tourney (bestOf, winsA,
  winsB, winner) and adds "TOURNAMENT  series 2-1  ·  best of 3" (green
  when your team won the series).
- AFK and rejoin toasts: ClientState.afk and ClientState.rejoin show a
  toast once per change ("AFK  move or you get kicked", "REJOIN  match in
  progress").
- Keeper jump timing: jumpTimeForHeight now uses car gravity 9.81
  (Tuning.World.gravity; the car body gravityScale is 1, the 0.9 is the
  ball). Before it used 9.81 * 0.9, so the keeper jumped 1 to 3 percent
  late for high balls.
- Tests: func_test adds actsFromResult, actsAdd, actsText, matchTimeText,
  defenseHome, tournament notes, overtime / duration on record and the
  jump time gravity check (975 checks). ui_mount checks the Action stats
  card and the OT / duration in Match history. check.py adds 4.45.0
  needles. Loader pinned to v4.45.0.

## 4.44.0
- Mode aim: new pure function modeAim. Hoops aims at the rim center, one
  ball radius above the ring (ArenaProfile rim 2540 UU, 651 UU; hoop box
  top 677 UU). Volleyball aims low at the middle of the opponent's floor
  (the goal is an onTouch floor area). Soccar, heatseeker and mutators
  keep the normal goal aim. pickTarget takes the mode and the defending
  clear uses the same aim height.
- Goal line fix: new pure function goalBox keeps the goal line signed
  (negative for team 1, positive for team 2) instead of always positive.
  This fixes the keeper position and threat detection for the blue side
  (team 1), early threat detection and aim-post keeper detection for the
  orange side (team 2), and the target x for team 2 in hoops and
  volleyball.
- Game profile card: progressFromProfile reads profile.stats (winStreak,
  lostStreak, matches); new pure function profileStatsText; Home shows a
  Game profile card and Copy Stats adds a GAME PROFILE line.
- Queue wait averages: Stats.data.waits saves the wait per queue
  (mode:size:type) when a match starts; new pure functions queueWaitKey,
  queueWaitAdd, queueWaitText and queueStatusLine; the Queue status card
  shows Avg wait 0:45 (3).
- Copy Session and Recent sessions: new pure functions sessionCopyText
  and sessionsText; stop() saves the last 5 sessions in
  Stats.data.sessionList; About has a Copy Session button and a Recent
  sessions card.
- Claim reminder: new pure function claimReadyText; a toast shows how many
  daily or weekly challenges are done and not claimed yet.
- Mode records card: Stats shows modesText(Stats.data.modes).
- Tests: func_test adds goalBox, modeAim, profileStatsText,
  claimReadyText, queueWaitKey, queueWaitAdd, queueWaitText,
  queueStatusLine, sessionCopyText and sessionsText (933 checks).
  ui_mount checks the Game profile, Mode records, Recent sessions cards
  and the Copy Session button. check.py adds 4.44.0 needles. Loader
  pinned to v4.44.0.

## 4.43.0
- Queue status on Home: while ClientState.queue is set, the Home Live card
  shows QUEUE and the first line of the queue status (mode, timer, players
  waiting, start countdown) instead of IDLE. UI.setQueueStatus now also
  updates the Live card.
- Rival record: Stats.data.opp entries now count wins and losses against
  that rival; the Rival card shows them (2W 1L) through the new pure
  function rivalText.
- Per-mode records: new pure function modesText sums Stats.data.modes per
  mode (all sizes and types); Stats.summary returns modes and Copy Stats
  adds a MODES line.
- Session wins and losses: state.session counts w and l; sessionSummary
  shows W and L; stop() saves them in lastSession and the Last session card
  shows them.
- MVP marker: match history entries save mvp; Stats.lastMatchText and the
  match history list show MVP for those matches.
- Mode tips: new pure function modeTip; when not in queue, the Queue status
  card shows the players in the selected queue and a one line tip for the
  mode.
- Tests: func_test adds session W/L, rivalText, modesText, modeTip, queue
  status idle tip, last match MVP, match entry MVP and summary modes (878
  checks). ui_mount checks the Home Live queue line and the return to the
  action. check.py adds 4.43.0 needles. Loader pinned to v4.43.0.

## 4.42.0
- Queue status card in Queue (replaces the static Rank Goal help text):
  reads ClientState.queue and ClientState.population every 0.5 s and shows
  the wait timer, players waiting on this server, start countdown, ranked
  search window, party size, match found state, and the players in the
  selected queue when idle. New pure functions clockText,
  queuePopulationText and queueStatusText. UI.setQueueStatus updates the
  card only when the text changes.
- Match notes toasts: res.reward crate (toolbox tier, First Win Of The Day,
  daily cap), extraCrates, blueprint, unlocked items and challenges done,
  plus res.teammateLeft, forfeit, endedEarly, replaced and custom match
  each show a toast after the match. New pure function matchNotes.
- Drops in Earnings: Stats.data.rewards now counts crates, blueprints and
  challenges from match rewards; earningsText adds a Drops line when any
  are above zero.
- XP Boost and Toolboxes on Home: progressFromProfile reads profile.crates
  (sum of toolbox counts) and profile.boostUntil; new pure functions
  durText, boostText and cratesText. The Progress card title shows the
  active XP Boost / Boost timer and the desc shows Toolboxes N.
- Tests: func_test adds progress crates/boost, durText, boostText,
  cratesText, earnings drops, matchNotes, clockText, queuePopulationText,
  queueStatusText and drops totals on record (856 checks). ui_mount checks
  the Queue status card and setter, the XP Boost title, Toolboxes desc and
  the Earnings drops line. check.py adds 4.42.0 needles. Loader pinned to
  v4.42.0.

## 4.41.0
- Mode-aware queue (data from the game's Modes.lua): the Mode list is now
  soccar, hoops, heatseeker, volleyball and mutators. Snowday is retired
  (Christmas only) and mutators is casual only (RANKED_MUTATORS is false).
  Team sizes follow the game: soccar 1v1, 2v2 and 3v3; the other modes 1v1
  and 2v2. Ranked always queues soccar. New pure functions sanitizeMode,
  modeAllowsSize, clampSize, queueModeFor and sizeValues. Old saved
  settings are fixed on load (snowday -> soccar, 3v3 on a 2v2 mode -> 2v2).
- Team Size dropdown follows the Mode: it shows 1, 2, 3 for soccar and 1, 2
  for the other modes, and it refreshes when Mode or Type changes. If the
  size no longer fits, it drops to 2 and shows a TEAM SIZE toast. The Mode
  and Type descriptions note that ranked always uses Soccar.
- Rank result toasts: the results screen now reads res.rank (ResultsScreen
  showRank): PLACED, RANK UP, RANK DOWN, PLACEMENT MATCH and the MMR
  change (MMR +18 / MMR -15) each get a toast. New pure function
  rankResultLines.
- MVP tracking: the results screen MVP rule (top points, active, at least
  one point) is checked on every match (mvpCheck). MVP matches show an MVP
  toast, add to Stats.data.mvps (shown in the ALL summary line as MVP N)
  and to the session. Reset Stats clears it.
- Session summary: the end-of-session print and the Last session card now
  include XP, Bolts, Pass XP and MVP count for the session.
- Tests: func_test adds mode rules, size clamp, ranked mode, rank result
  lines, MVP rule, MVP record and summary, session gains and Stats.init
  migration (801 checks). ui_mount checks the Team Size refresh, size
  clamp, Home/Queue sync, ranked soccar sizes and the TEAM SIZE toast.
  check.py adds 4.41.0 needles. Loader pinned to v4.41.0.

## 4.40.0
- Progress card (Home): reads the game profile (ClientState.profile) and
  shows level, an XP bar to the next level, Bolts, Season Pass tier, daily
  and weekly challenge counts (with how many are ready to claim) and the XP
  earned this session. New pure functions progressFromProfile, xpProgress,
  challengeCounts and challengeText.
- Rewards tracking: Stats.record reads res.reward from the results screen
  (xp, bonusXp, coins, passXp, passTier, passTierUp, level, leveledUp,
  event points/tier/tierUp) and keeps lifetime totals (Stats.data.rewards)
  and the last reward (Stats.data.lastReward). A REWARD toast shows the
  match gains; level up, pass tier up and event tier up get their own
  toast. New pure functions rewardText, rewardUps and earningsText.
- Progress milestones: Level 10, Level 25, Level 50, Season Pass Tier 20
  and Season Pass Tier 40 (real game badges) are tracked in the Milestones
  card and fire a MILESTONE toast when reached. New pure functions
  progressMilestones, progressText, progressMilestoneReached and
  progressReport.
- Copy Progress button in Stats Actions: copies level, XP, Bolts, Pass
  tier, challenges, earnings and progress milestones as text.
- Earnings card in About: total XP, Bolts, Pass XP, matches and the last
  match reward.
- Tests: func_test adds progress, xp bar, challenges, reward text and ups,
  earnings, progress milestones, progress report and reward totals on
  record (746 checks). ui_mount checks the Progress bar count (5), the
  updateProgress setter and the Copy Progress button. check.py adds 4.40.0
  needles. Loader pinned to v4.40.0.

## 4.39.0
- Real badge milestones: the Milestones card follows the game's own badges
  (source: https://bloxnew.com/sideswipe-soccer/badges/): 10 Wins, 100 Wins,
  Regular (25 matches), Veteran (100 matches), 100 Goals, Goal Machine (250
  goals), Playmaker (50 assists), The Wall (50 saves) and Win Streak (10).
  Mode badges: Hoops Win, Heatseeker Win, Volleyball Win and Hat Trick (3
  goals in one match). A MILESTONE toast fires once when each one is
  reached. Stats.data.hatTrick is saved and cleared by Reset Stats.
- Rotate Modes: new toggle in Queue (default off). With Auto Queue on, the
  game mode moves to the next one after every match (soccar -> hoops ->
  heatseeker -> volleyball -> snowday -> soccar) and the panel shows MODE
  <name>. The Mode dropdowns stay in sync.
- Copy Week Report: new button in Stats Actions. Copies the last 7 days:
  totals (wins, losses, goals) and one line per day with matches. Days now
  also save goals.
- Accent theme: new Theme dropdown in Tune (Blue, Orange, Green, Purple).
  Re-registers the Wraith theme with the new accent and updates the mini
  HUD bar, logo and streak color. Saved in CONFIG.accent (default Blue).
- Daily card: now shows today's wins, losses and goals next to the day
  streak.
- Tests: func_test adds weekReport, dayKeyBack, modeWins, modeBadgeName,
  badgeText, nextMode, accentColor, mode badge and Hat Trick record tests
  (697 checks). ui_mount checks the Accent dropdown theme change, the
  Rotate Modes toggle and the Copy Week Report button. check.py adds 4.39.0
  needles and safe defaults (rotateModes false, accent Blue). Loader pinned
  to v4.39.0.

## 4.38.0
- Daily goal and day streak: new Daily Goal slider in Queue (0 to 15 wins,
  default 0 = off). Home has a Daily progress bar with today's wins vs the
  goal and the streak of days with at least one match. A DAILY GOAL toast
  fires when the goal is reached. Days are saved in the player stats file
  (last 14 days) and cleared by Reset Stats / Reset Player.
- Milestones: 100 Wins, Veteran (100 matches), Goal Machine (250 goals),
  Win Streak (10) and Wall (100 saves). Stats has a Milestones card with
  progress and a MILESTONE toast fires when one is reached.
- Auto Queue Limit: new slider in Queue (0 to 10 matches, default 0 = no
  limit). Auto Queue stops after that many matches in a row and shows an
  AUTO QUEUE DONE toast. Turning Auto Queue on starts a new count.
- Copy Last Match button in Stats Actions: copies one line with result,
  score, goals, saves, stalls, MMR change and mode.
- WindUI polish: progress bars for win rate, rank goal, hit rate and daily
  goal; version tag in the top bar; UI Scale slider in Tune (0.8 to 1.2)
  and Sound Volume slider (0 to 1); Reset Stats and Reset Player now ask in
  a WindUI dialog (Cancel / Reset) instead of click twice; Drill dropdown
  moved from Tune to Train; shot card is 4 lines and the hit rate moved to
  its own progress bar.
- Tests: func_test adds daily goal, day streak, milestones, last match text
  and record tests (653 checks). ui_mount mock adds ProgressBar, Dialog
  open/close, Tag and SetUIScale checks. check.py adds 4.38.0 needles and
  safe defaults (dailyGoal 0, autoQueueMax 0, soundVolume 0.6, uiScale 1).
  Loader pinned to v4.38.0.

## 4.37.0
- New panel on WindUI (Footagesus, MIT, v1.6.66): the hand-drawn Broadcast
  Scoreboard UI is replaced by a real UI library. Sidebar tabs with Lucide
  icons, rounded cards, toggles, sliders, dropdowns, keybinds, paragraphs
  with buttons and notifications. WindUI is loaded with pcall from GitHub
  (raw), with a jsDelivr mirror; the source must be a string of 10 KB+ and
  must return a table with CreateWindow. If both fail, a small fallback
  notice appears (charcoal box, orange bar, UNLOAD button) and the bot keeps
  running with a no-op UI table.
- Theme "Wraith": dark charcoal (#0B0D10 background, #12161B cards, #2A323C
  outlines, #F2F5F8 text, #8B96A3 secondary), home blue #2F8CFF for accent,
  toggles, sliders and checkboxes, away orange #FF6A2B on destructive
  buttons (Unload, Reset Stats, Reset Player). Window 660x560, Mac topbar,
  search bar hidden, OpenButton off (own mini HUD).
- All 7 tabs rebuilt with the same features: Home (live card, quick actions,
  server, you, mode dropdown, form, hotkeys), Toggles (11 toggles, safe
  defaults note, current setup), Queue (auto queue, mode, team size, type,
  legit level, rank preset, profile, rank goal, ladder), Tune (stick power,
  stick speed, 4 keybinds, drill, export/import model, player), Train
  (warmup, shot trainer, shot dropdown, shot card, shot list), Stats (win
  rate, rank, match history, rank goal, coach, rival, reaction time,
  learning, maps, rank history, stall chain trainer, heatmap, last clip,
  copy last clip, copy stats, reset stats), About (version, loader, last
  session, copy loader, copy repo link, unload, export/import all, reset
  player, copy diag).
- Mini HUD stays custom: 236x28 strip in its own ScreenGui (DisplayOrder
  1000) with W mark, FPS, ping, W-L, streak and x. Window OnClose/OnOpen
  keep the mode in sync; Hide Panel key cycles panel -> mini -> hidden.
- Notifications use WindUI:Notify (title, content, check / circle-alert
  icon, 2.2 s); the ping sound still plays when Sounds is on.
- Tests: ui_mount.py adds a WindUI mock (CreateWindow, Tab, Section, Toggle,
  Slider, Dropdown, Keybind, Paragraph, Button, Notify, AddTheme, SetTheme,
  Color3.fromHex, loadstring, game:HttpGet) and checks the theme, 7 tabs,
  notifications, window destroy and the fallback path. check.py drops the
  old hand-drawn UI needles and adds WindUI needles. func_test still 614
  checks. docs/ui.md rewritten for WindUI; renderer draws the WindUI look.

## 4.36.0
- New look: "Broadcast Scoreboard". The dark glass, lime neon, rounded cards
  and rainbow mode tiles are gone. Flat charcoal plates, hairline rules,
  straight corners, condensed italic display type (Oswald bold italic via
  FontFace, with fallback), mono data (Roboto Mono), two team accents (home
  blue 47, 140, 255 and away orange 255, 106, 43) and neutrals. No blur, no
  gradients, no glow, no diffuse shadows. New layout: score bug hero with the
  clock and action in a separate cell, list rows instead of cards, text tabs
  with a blue marker, a FORM strip on HOME, a Current setup strip on TOGGLES,
  a Ladder strip on QUEUE, fader sliders and key rows on TUNE. Motion is
  short and purposeful: numbers count up, bars fill, toggles slide 120 ms,
  pages settle 6 px, toast slides 8 px. Confetti and bounce easing removed.
  See docs/ui.md.
- Match history: the last 20 matches per player are saved (W/L/D, score,
  goals, saves, stalls, best chain, MMR before and after, time). STATS shows
  the last 6 with the MMR change; HOME shows the last 6 as a FORM strip. The
  MMR after is filled in when the ladder updates.
- Mini HUD: compact strip with FPS, ping, W-L and streak. Header MINI button,
  Mini HUD key (default F2) or the Hide key (default RightShift) cycle panel
  -> mini -> hidden. Click the strip to open the panel; the small x hides it.
- Key editor: TUNE tab, click SET next to Auto Play, Hide Panel, Mini HUD or
  Warmup and press any key. Saved per player; a key already in use swaps the
  two actions. New keys: keyMini (F2) and keyWarmup (F3).
- Export / Import all + Reset player: ABOUT tab, BACKUP section. EXPORT ALL
  copies settings and stats as one JSON text; IMPORT ALL loads it back;
  RESET PLAYER clears only this player's file (click twice). Stats.reset now
  also clears matches, stall, shots, last session, last warmup, rank goal and
  the session count.
- Tests: func_test adds match history checks (20 kept, score, goals, saves,
  stalls, MMR before, trim, summary list, reset) for 614 checks; ui_mount
  calls updateStats with matches and the new keys; check.py checks the new
  features and the new palette; renderer draws the new look and the mini HUD.

## 4.35.0
- Visual redesign: new "Night Signal" look. Deep navy glass (11, 18, 32)
  with a blue-black gradient, lime (201, 255, 61) accent, cyan (90, 215, 255)
  secondary, mint, gold and coral states. Lime hero card with dark text,
  GothamBlack titles (with fallback), uppercase cyan section titles, line
  strokes instead of white, lime active indicator bar in the sidebar, lime
  UNLOAD button with dark text, hover glow on rows and nav items.
- Multi-user: the script greets the local player by DisplayName (or Name).
  Stats, rank, MMR, reaction log, shots, session and warmup are saved per
  player in sidestrike-wraith-stats-<UserId>.json. An old single stats file
  is moved to the first player that loads it.
- Real FPS and ping: FPS is measured from RenderStepped every second (average
  and the worst of the last 5 seconds as the recent minimum, shown as
  "60 / 48"). Ping comes from Stats.Network.ServerStatsItem["Data Ping"]
  with ClientState.netRtt as fallback. Both refresh every second and change
  color (mint good, gold ok, red bad). The FPS connection is disconnected in
  stop().
- Rank Goal: the rank name is resolved from the game rank label, then the
  game's LocData.rankLabel, then the MMR thresholds (1120 / 1220 / 1320 /
  1440 / 1560 / 1700). Placement labels like "3/5" are ignored. The card
  shows the games played since the goal was set and a toast when the goal is
  reached.
- Shot Trainer: Shot Auto Next toggle (after 3 hits in a row move to the
  next shot), syncShot export, COPY DIAG button in ABOUT and a DIAG block
  printed on stop (session phase, ranked profile fields, rank label / MMR,
  goal, shots).
- Tests: func_test adds rankFromMmr, nextShotName and placement label checks
  (600 checks); ui_mount calls syncShot and the goal reached state; check.py
  checks the new default (shotAutoNext false) and the new features; renderer
  uses the new palette.

## 4.34.0
- Warmup Routine (TRAIN tab, WARMUP button): a 2:30 automatic warmup in three
  phases: free play (45 s), catalog shots (60 s, 4 shots x 15 s: flip,
  purple, gold, aerial) and stall chain (45 s). The TRAIN header shows the
  countdown and the phase; the button turns into STOP. The countdown pauses
  in the lobby and in results. At the end it shows and prints a summary
  (time, shots hit / attempts, goals, stalls, best chain) and saves it to
  disk (Stats.data.lastWarmup). During the warmup the bot plays with the
  full brain (mechanics 3, no keeper, no auto queue) and the phases control
  the shot trainer / stall drill.
- Rank Goal tracker (QUEUE tab, off by default): pick a target rank from
  Hyperdrive II to Rush Legend. STATS shows a Rank goal card with the
  current rank and MMR, the goal, a progress bar and the progress text
  (tiers climbed, or MMR current / goal when the goal MMR is known from rank
  history). The goal and its start rank / MMR are saved to disk
  (Stats.data.rankGoal). Rank history entries now also store the MMR.
- Shot Trainer polish: feedback colors (cyan GO, mint HIT, gold GOAL, red
  MISS), card stroke color by state, hit bar color by rate (mint 70%+, cyan
  40%+, red below), progress label color, and sounds when Sounds is on
  (hit 1.3x, goal 1.6x, miss 0.7x). notify() takes a silent flag so shot
  events do not play the generic toast sound twice.
- Tests: func_test adds ladderIndex, rankGoalProgress and warmupSummaryText
  checks (582 checks); ui_mount calls setWarmup, setRankGoal and playShot;
  check.py checks the new default (rankGoal None) and the new features;
  renderer draws the WARMUP button, the Rank Goal selector and the Rank goal
  card.

## 4.33.0
- Shot Trainer (new TRAIN tab, off by default): trains one shot at a time.
  Catalog of 16 shots (flip, purple, gold, white, aerial, ceiling, backboard,
  pinch, dribble flick, bounce, stall chain, stall to gold, stall to purple,
  gold kickoff, fake kickoff, dash). The card shows the name, timing, keys,
  hint and live feedback (READY, GO, HIT!, GOAL!, MISS), plus hits / attempts,
  best streak and a hit bar. The catalog shows saved hits / attempts for each
  shot. Click a shot to pick it and turn the trainer on. Progress is saved to
  disk (Stats.data.shots).
- Shot Trainer brain: the trainer forces mechanics level 3 and turns off the
  keeper and auto queue. It adds the shot branches: purple / white shot
  (half roll upside down, then neutral jump or flip), gold shot (flip away),
  flip shot at 3.2 m, dash at 6 m, dribble flick without a rival nearby,
  bounce shot bonus, aerial / ceiling / backboard bonus, and kickoff strategy
  forced for gold / fake kickoff. Stall chain and stall to gold / purple use
  the stall branch.
- Session Summary: the script counts stalls, best chain, goals, saves and
  shots used per shot during the session. On stop (UNLOAD, End or stop()) it
  saves Stats.data.lastSession and prints one SESSION line to the console.
  The ABOUT tab shows a Last session card (stalls, best chain, goals, saves,
  shots, minutes, shots used, sessions saved).
- Coach: the match report now shows shots used, plus two new tips (try the
  Shot Trainer when many shots and no goals; shots are landing when goals
  come from shots). The shot trainer shows its own coach line (hits /
  attempts, best streak, live feedback).
- UI: new TRAIN page (7th sidebar item) with the Shot Trainer toggle, Shot
  selector, shot card and 2x8 catalog; ABOUT gets the Last session card;
  hero line shows SHOT <name> when the trainer is on; Training and Shot
  Trainer turn each other off.
- Tests: func_test adds shot catalog, shotRec / shotPeek / shotIs and
  sessionSummary checks (557 checks); ui_mount calls setShot and setShotList;
  check.py checks the new defaults (shotTrainer off, shot FLIP SHOT) and the
  new features; renderer draws the 7 pages.

## 4.32.0
- Controller: the side flip input (`sflip`, the default Roll button) is wired
  through the input bridge. The stall half roll now uses the fast side flip
  (2100 deg/s, instant) instead of the slow held air roll (525 deg/s).
- Stall chain: after a reset the bot half rolls back upright and jumps again
  to chain (before it waited and the chain stopped at 1). It holds jump ~0.2 s,
  realigns with the stick and a small boost when off center, and the stall
  drill can start from the ground (jump twice, then half roll) with up to 5
  stalls. Matches cap at 3.
- Stall to purple / gold: after a stall, if the ball is close and lined up
  with the goal, the bot skips the chain and takes the purple shot (upside
  down, neutral jump) or the gold shot (flip away).
- Stall chain trainer in STATS: ideal timing (A ~0.2 s + LT), chain, best,
  last timing in ms, 5 chain bars, feedback (PERFECT, TOO FAST, TOO SLOW,
  OFF CENTER, PURPLE CATCH, CHAIN xN) and totals. Best chain and total stalls
  are saved to disk.
- Humanizer: Legit Level now also sets the stall roll delay (low 60 ms,
  normal 40 ms, high 20 ms) and the max stall chain (low 1, normal 2, high 3).
- Coach: shows stalls and best chain, plus new tips (nice stall chain, chain
  the stall with jump ~0.2 s + LT, realign before the next stall). The stall
  drill line shows the best chain and the last timing.
- Research: sources in docs/mechanics.md (Flip Reset wiki, Aoeah turbo stall
  chain, mtmmo sideways stall chain, Sidestrike updates Nov 20 and Nov 30
  2026: flips no longer bounce, faster and more accurate stalls, Roll button).
- Tests: func_test adds humanizer stall delay, chain and stall feedback checks (422 checks);
  ui_mount calls setStall; check.py passes.

## 4.31.0
- Fixed: a raw newline inside the COACH string (since 4.6.0) broke the real
  Luau compiler. luaparser accepted it, so the old check passed while the
  game would fail to load the script. The string now uses a normal \n escape.
- Loader: pinned to a fixed tag (v4.31.0) and checked with a pure Lua SHA-256
  before loadstring. If the hash does not match, nothing runs. The loader
  still comes fresh from main, so auto update keeps working.
- Tests: tests/check.py now requires luaparser, compiles both files with
  luau-compile, checks the loader tag and hash, and runs functional tests:
  tools/func_test.py (pure logic and loader good/bad cases in luau.exe),
  tools/ui_mount.py and tools/match_sim.py --smoke.
- Cleanup: removed tools/__pycache__ from git, added .gitignore, removed the
  old renderers (tools/render_ui.py, tools/render_ui3.py) and the old v1/v2
  preview images.

## 4.30.1
- Fixed: stopping the script (UNLOAD / End / stop()) now saves the stats and
  the learned model before it closes. Before, a stop inside the 5 s save
  window could lose the last plays.

## 4.30.0
- Sim: team modes with AI Brain measured (12 matches per row):
  2v2 support on 12-0-0 (5.50 for, 0.92 against) vs support off 8-3-1
  (3.33 / 1.50); 3v3 support on 8-2-2 (3.17 / 1.50) vs off 9-1-2 (4.42 /
  2.58). The rotation costs some scoring and stops a lot of goals, so it
  stays on.
- Docs: table in docs/mechanics.md.

## 4.29.0
- STATS: new COPY STATS button next to RESET and COPY LAST CLIP. It copies
  the all-time line, the rank, the rank history and the maps line as text.
- Renderer and docs updated.

## 4.28.0
- Two new training drills: attack (the bot never defends, it only pushes to
  score) and defense (it always plays keeper). STATS shows the drill score
  plus goals for the attack drill or saves for the defense drill.
- Panel: the action word in the hero flashes cyan when the action changes, so
  the panel feels alive during a match.
- Docs: toggles.md drill row and README Training line.

## 4.27.0
- Sounds: the toggle now does something. Every panel toast (win, loss, goal,
  rank, streak) plays a short ping (Roblox built in sound, higher pitch for
  good news, lower for bad). Off by default.

## 4.26.0
- Humanizer levels now scale the reaction time and fail rate as well as the
  tremor: low 0.9x reaction / 0.8x fail rate, normal 1.0x, high 1.1x / 1.2x.
- Home hero line shows the humanizer level when Humanizer is on ("SAFE ·
  BRAIN OFF · HUMANIZER HIGH") and updates when the toggle or the Legit
  Level changes.
- Docs: humanizer.md level table.

## 4.25.0
- Research: read the Sidestrike Soccer wiki guides (1v1, kickoff, boost) and
  RLSideSwipe threads for tips. Two ideas were tested in the sim:
  - score aware tempo (defend earlier when leading by 2, push when trailing):
    24 matches 20-3-1 (3.58 for, 1.12 against) against 20-3-1 (4.50 / 0.79)
    without it -> not added.
  - aim at the post on the kickoff: 22-2-0 (4.29 / 1.21) against 20-3-1 (4.50
    / 0.79) -> more wins, more goals against, not added.
- Sim: `tempo`, `near_goal_lead`, `near_goal_chase` and `kick_aim` config keys
  for these tests.
- Docs: ideas and numbers in docs/research.md.

## 4.24.0
- Training drills now change the play (before the selector was only a label):
  keeper = the bot always plays keeper; aerial = it always allows aerials and
  gives them a score bonus; stall = it always tries the stall and reset chain.
  Drill "free" is normal play. See docs/toggles.md.
- Docs: toggles.md drill row and README Training line updated.

## 4.23.0
- Fast fall: in the air, when the ball is more than 3 m below the car, the car
  is falling and we are not about to reach it (4 m+ away), the stick goes
  straight down so the game gives the fast fall (Vehicle fastFallSpeedMin 4.5),
  and the action shows FAST FALL.
- Purple bounce: ball right above the car (inside 1.6 m, 1.4 - 4.5 m high):
  jump with no stick to pop it up. Needs AI Brain + mechanics level 1.
- Both are new branches in the Lua brain; the match simulator does not model
  them yet (see docs/mechanics.md).
- README status section updated.

## 4.22.0
- Home hero shows the active setup at a glance: "SAFE · BRAIN OFF · KEEPER
  ON". It updates when AI Brain or Auto Keeper is toggled and on profile
  change.
- Renderer updated for the new line.

## 4.21.0
- Humanizer: the reaction delay is now right skewed like in real players
  (base + -25..+50 ms, and 5% slow trials of +60..120 ms) instead of a flat
  base + 0..30 ms.
- tests: check that the rank presets go up in order (reaction and fail rate
  down, precision and aggro up) from Unranked to Rush Legend.
- Docs: humanizer.md reaction line updated.

## 4.20.1
- Panel: RESET (both in STATS and the Home quick actions) asks for a second
  click within 3 seconds ("CLICK AGAIN TO RESET"), so one miss click does not
  wipe the stats, brain and history.

## 4.20.0
- Stats by map: every match is also counted per arena (ClientState.arenaId)
  in `Stats.data.arenas`. STATS shows a MAPS line (e.g. "standard 12W 3L |
  hoops 2W 1L"). Old files load fine; RESET clears it too.
- Rank evolution in the panel: STATS shows a RANK HISTORY line with the last
  5 ranks ("HYPERDRIVE III > APEX I > APEX II") next to the rank and "was X".
- Export / Import model buttons stay in TUNE (they copy the learned model as
  JSON to and from the clipboard).
- Renderer and docs updated.

## 4.19.0
- COACH with detail: after a match the panel shows "COACH W 3-1 goals 2 saves 1
  | aerials 2/3 | touches 9 | out of pos 2s | boost 18" and a second line
  "TIP ..." that picks the most useful advice from the match (stay nearer your
  goal, skip aerials, run to the ball sooner, save boost, nice goals).
- Highlights: COPY LAST CLIP now copies the last three clips with their
  timestamps (before only the last one); a single clip keeps the old format.
- README: coach and highlights text updated.

## 4.18.0
- Sim: rival styles (`rival_style`): chaser (default), aerial (jumps for high
  balls 85% of the time) and keeper (waits in front of its goal and blocks).
  12 matches per row, bot with AI Brain / safe:
  chaser 12-0-0 (5.58 / 0.58) and 12-0-0 (5.08 / 1.33);
  aerial 9-3-0 (3.67 / 0.92) and 11-0-1 (5.50 / 0.92);
  keeper 11-1-0 (2.33 / 0.25) and 10-2-0 (1.67 / 0.00).
- Sim: aim_at_post vs the keeper rival is about even (2.50 vs 2.33 goals,
  0.50 vs 0.25 against).
- Docs: rival style table in docs/mechanics.md.
- Sim: aerial rival diagnosis (24 matches): chaser 20-3-1 (4.50 / 0.79),
  aerial rival 21-3-0 (3.96 / 1.12) - only a little harder. Tried the aerial
  reach cap, a 2 s threat look-ahead and the keeper boost gate: no change in
  results, defaults stay. `keep_boost` key in the sim.

## 4.17.0
- Mechanics that were labels now have a real branch in the planner (Lua and
  the match sim):
  - BOUNCE SHOT: the plan search marks a ground point that comes right after
    the ball bounces (vy < -0.5 then vy > 0) and labels it BOUNCE SHOT.
  - CEILING SHOT: aerial plan with the ball at 8 m or higher (was 18).
  - BACKBOARD: aerial plan with the ball at |x| > 22 (the wall).
  - DRIBBLE FLICK: real jump-flip branch: ball 2.8 - 3.6 m, car slower than
    4 m/s, rival near the ball, aligned, cooldown (was a label only).
- Sim measurements (16 matches): bounce bonus 0.25 -> 13-2-1 (4.00 / 0.88)
  vs no bonus 14-1-1 (4.50 / 0.81), so the bonus stays 0 (the bounce point
  can still win by the normal score). Aerial reach cap 10.5 m -> 13-2-1 vs
  30 m -> 15-0-1, so there is no cap. Dribble flick with the gates does not
  trigger in the sim (same result with it off); the ungated version lost
  0-2-10, so the gates stay.
- Sim main table (8 matches): AI Brain 8-0-0 (5.38 for, 0.75 against),
  safe 8-0-0 (5.50 / 1.38), 3v3 safe 7-1-0.

## 4.16.0
- Sim: mirror self-play (selfplay key): the rival runs the same brain as the
  bot (same keeper, aerials and boost governor). 12 matches: AI Brain 7-3-2
  (2.08 goals for, 1.25 against, 4-11 aerial tries per match), safe 4-3-5
  (0.75 / 0.92). Against the simple chaser the bot is 11-0-1 (4.75 / 0.75).
- Docs: mechanics audit in docs/mechanics.md: which mechanics the planner
  really uses and which are label-only or still missing.

## 4.15.0
- Spacing: the SUPPORT spot in 2v2 / 3v3 is now 4 m behind the ball toward
  our side (was 7 m). Sim 2v2, 24 matches: support_x 4 -> 18-2-4 (4.17 for,
  1.50 against), support_x 7 -> 17-4-3 (4.04 / 1.75), support_x 10 -> 1.75
  against in the first pass.
- Sim: aerial defense sweep (keeper jump margin 0 / 0.05 / 0.15): no change,
  0.05 stays.
- Sim: `support_x`, `support_y` and `keep_margin` config keys; numbers in
  docs/mechanics.md.

## 4.14.0
- Learning: a small exploration jitter runs on the learned bonuses (+-0.05).
  Sim, 24 matches per run: explore 0 -> 16-4-4 (3.00 for, 1.29 against),
  explore 0.05 -> 22-1-1 (4.71 / 1.00); second seed set: 18-3-3 (4.04 / 1.29)
  -> 20-4-0 (3.42 / 1.00). It costs a little scoring and stops more goals, so
  it stays at 0.05.
- Sim: extra 32 seeds with learning on: 24-4-4 (3.06 / 1.19) against 20-8-4
  (2.69 / 1.47) with learning off.
- Sim: `explore` config key for the jitter size.
- Sim: ground plan offset sweep (1.9 / 2.35 / 2.8); 2.35 stays (numbers in
  docs/mechanics.md).

## 4.13.0
- Sim: the bandit learning now runs in the match simulator too (same 96
  buckets, reward 1.0 goal + 0.5 touch, -0.5 when the rival scores within
  2.5 s, the aero-drop rule). 24 matches: learning off 20-2-2 (4.17 goals for,
  1.04 against), learning on 22-0-2 (4.33 / 0.875; blocks 7-0-1, 8-0-0,
  7-0-1 while the table grew from 29 to 42 cells).
- Sim: the rival position is passed to the brain (rival near bit in the
  bucket, pressure penalty in the plan score).
- Docs: sim learning numbers in docs/learning.md.

## 4.12.0
- Panel: the status badge pulses while a match is live, and the action text
  turns mint in a match (back to white in the lobby).
- Sim: support margin sweep in 2v2 (0 / 2 / 3.25 / 5 m): all close
  (11-3-2 to 13-1-2), the aggro based margin stays.
- Docs: the sweep numbers are in docs/mechanics.md.

## 4.11.0
- Kickoff GOLD: the bot now jumps at 2.4 m from the ball (was 3.2 m). Sim
  16 matches per config: 14-0-2 with 4.50 goals for (was 12-4-0, 3.44).
- Kickoff FAKE stays at 4.6 m / 0.5 s (13-3-0, 4.69; 3.4 m -> 3.38, 6.0 m ->
  3.31, 0.3 s -> 3.19, 0.8 s -> 5.94 but 1.31 against).
- Learning: if the learned value for aerial in the current bucket is under
  0.42 and ground is better, the bot drops the aerial and plays ground.
- Sim: kickoff parameters (gold_bp, gold_time, fake_d, fake_t) and a
  one_keeper test in 2v2 / 3v3 (not adopted: goals against went up from 1.69
  to 2.00 in 3v3 and 1.62 to 1.94 in 2v2).
- Docs: kickoff sweep numbers in docs/mechanics.md.

## 4.10.0
- Aerial attack: the bot now jumps for an aerial plan from up to 9.0 m from the
  ball (was 7.2 m). In the match simulator (24 matches per config) AI Brain
  goes from 16-5-3 (3.42 goals for, 1.29 against) to 18-4-2 (3.92 / 0.79).
- Sim: match_sim now runs 3v3 too (two mates with the same brain and two
  extra chasers) besides 1v1 and 2v2.
- Sim: the parameter sweep also covers flip_bp and flip_align.
- Sim: aerial sweep notes in docs/mechanics.md (jump_bp, jump_t, closing,
  flip_bp, flip_align).
- Kickoff: the bot no longer picks the pancake kickoff. In the match
  simulator (16 matches) pancake went 5-0-11 (2.62 for, 4.19 against), while
  simple 14-0-2, fake 13-3-0 and gold 12-4-0. With mechanics on the bot now
  picks FAKE (55%) or GOLD (45%).
- Sim: kickoff strategies and kickoff first-touch tracking in match_sim; the
  main table also prints 2v2 and 3v3 safe rows.

## 4.9.0
- Defense: when the ball is within 7 m of our goal (and below 12 m) the bot
  plays keeper even if the ball path is not heading in yet.
- Defense: in the air while defending, the bot now goes behind the ball on
  the goal side and clears it outward (new clear direction from the goal
  center to the ball). Before it flew at the ball and flips sent it into our
  own goal.
- Sim results with 8 matches per config (tools/match_sim.py):
  safe 8-0-0 (5.75 goals for, 1.50 against, 0.8 keeper touches; before
  7-0-1 / 4.25 / 1.38 / 0 keeper touches), ai brain 7-1-0 (3.88 / 1.12,
  before 4.50 / 1.25), ground only 4-1-3 (2.75 / 2.00, before 2-1-5).
- Learning: 96 buckets now (new deep defense bit: ball in our third).
  Offline policy retrained (trained/policy.json, 96 buckets).
- Mechanics: the air flip near the wall (pinch) is now allowed by the
  alignment gate: `special` also covers `|ball x| > 21`, so WALL PINCH jumps
  flip into the ball instead of just nudging it.
- STATS: new line with the number of learned cells (LEARNED x of y cells).
- Sim: match_sim now runs 2v2 too (teammate with the same brain, second
  rival). Support rotation tested: 16 matches 11-3-2 with and without it,
  goals against 1.62 vs 1.69, goals for 3.75 vs 4.31.
- Sim: keeper sweep (near-goal distance and block depth); defaults 7 m and
  2.5 m stay.
- Docs: clear direction and near-goal defense in docs/mechanics.md; 96
  buckets in docs/learning.md.

## 4.8.1
- Fixed: the panel did not load in 4.8.0 (Potassium: "attempt to call a Instance value"
  at the slider row). The slider code named its bar `track`, which shadowed the
  connection helper `track`; the row then called the Frame as a function. The
  connection helper is now `keep`, so the whole panel builds again.

## 4.8.0
- New panel look (dark glass, copied from the Nightline Research layout):
  560 x 420 window, header with logo, page pill, UNLOAD, minimize and close,
  and an icon sidebar with labels: Home, Toggles, Queue, Tune, Stats, About.
- Home page: hero card with avatar, "Hi, <name>", game status, clock and
  action, plus Copy loader and GitHub buttons. Server card (players, ping,
  FPS, boost used, running for), You card (executor, device, version, matches,
  mode), Quick actions (Copy loader, Hide panel, Reset stats, Unload) and
  Modes we support tiles (click to pick the queue mode).
- Glow pass: soft shadow, glass gradient, glowing top edge, crimson gradient
  hero, per-card tint and accent stroke, switches that glow when on, sliders
  with a white thumb and halo, row hover sweep, dark toast with accent glow.
- Toggles moved to their own page (2 columns). Queue, Tune, Stats and About
  pages rebuilt for the new window.
- New reaction time log: time from the ball entering 10 m to the first jump,
  flip, boost or touch. STATS shows avg, last and the last 8; saved in stats.
- Stats page: win bar, 8 stat cards with accent colors, rank, all time line,
  last 8 results, Reset, Copy Last Clip, last clip, heat row, rival, coach
  and the reaction time card.
- Renderer updated: `tools/render_ui4.py` draws all 6 pages.

## 4.7.0
- New: `tools/match_sim.py`, an offline 1v1 match simulator (90 s matches,
  30 Hz, game physics from Tuning.lua, Python port of the bot brain). It
  compares settings without touching the game: wins, goals, touches, aerials,
  boost and keeper touches.
- Fixed: the air flip from under the ball sent it straight up (the kickoff
  flip shot did this every time). The bot now flips only when the contact
  normal points at the goal (`nAlign > 0.85`).
- Fixed: in the air the bot flew through the ball to get behind it and hit it
  toward its own goal. It now goes around the ball (`steerBehind`) when it is
  in front of it, and boosts only when aligned or far from the ball.
- Fixed: the ground flip shot jumped at 3.4 m and flipped under the ball. It
  now jumps at 2.8 m and only when behind the ball (`align > 0.5`).
- Fixed: the ground chase fallback ran through the ball when in front of it.
  It now goes around the ball when the ball is low and `align < 0.2`.
- New keeper block: when the ball is heading into our goal mouth, the bot
  stands 2.5 m in front of the goal at the ball's crossing point. It jumps
  with boost only when the crossing height is reachable and the time matches
  `jumpTimeForHeight(y)` (solved from the Tuning.lua jump and boost values).
  It never jumps at unreachable high balls, which used to hit the ball up into
  the goal.
- Learning: 48 buckets now (ball speed fast / slow added). A play followed by
  a goal against within 2.5 s gets a -0.5 penalty (credit assignment).
- Offline policy retrained with 48 buckets (`trained/policy.json`).
- Docs: flight, flip alignment, jump height math and keeper block in
  `docs/mechanics.md`; new buckets, penalty and simulator results in
  `docs/learning.md`.

## 4.6.0
- Safe defaults: only Auto Play and Auto Keeper are on. AI Brain, Aim At Post,
  Learning, Humanizer, Ground Only, Defense Only, Sounds, Training and Auto
  Queue start off. New "Safe" preset and profile. Old saved configs are
  ignored once (config version 2) so everyone starts safe.
- Fixed: the bot could only jump once. `jumpT` was never reset on the ground,
  so every ground jump check (`jumpT < 0`) failed after the first jump.
- Fixed: with Humanizer on the first jump press was dropped while the brain
  already marked the jump as done, so the bot never jumped or flipped. Jumps
  now pass a `jumpGate` before the brain commits; flip presses in the air skip
  the reaction cooldown.
- Fixed: Humanizer added stick tremor while idle (car drifted). Tremor now
  only applies while the stick is in use.
- Fixed: stats file only loaded total and modes. Brain, opponent model,
  history, daily line, highlights and rank history are loaded now.
- Fixed: trained policy load condition (operator precedence).
- Fixed: tab cascade left items 14 px lower after the first switch.
- Fixed: RESET now clears brain, opponent model, history, highlights and rank
  history too.
- Boost governor rewritten: 30 unit tank that refills on the ground, 30%
  reserve, only in the air (aerial / keeper), never when already flying fast
  at the ball. No more arbitrary boost window.
- Basic ground plan always runs; aerials need AI Brain + mechanics level 1.
  Flip shot, dash and special kickoffs need mechanics level 1+.
- Ping-aware lead: the ball lead grows with the real ping (up to +150 ms).
- New: COACH match report (boost, aerials hit, touches, time out of position).
- New: last match heat row (6 zones, where the bot touched the ball).
- New: highlights list (goals, saves, results) + COPY LAST CLIP button.
- New: one click profiles (Safe, Aggro, Defense, Farm).
- New: Defense Only mode, Drill selector + drill score in Training.
- New: Export / Import model buttons (clipboard).
- New: rival card in STATS (name + goals + high balls).
- New: rank history and "was X" in the rank line.
- New: daily summary line (TODAY xW yL).
- New: bad run warning: 4 losses in a row lowers aggression and tells you.
- New: update check at start (version.txt) with a header notice.
- New: configurable keys for Auto Play and Hide.
- New: queue backoff when the queue does not start (3 s up to 30 s).
- Stats save debounced (dirty flag, at most every 5 s) instead of a disk write
  on every play.
- Panel: 480 px tall, 10 toggles on AUTO, Profile on QUEUE, keys/drill/export
  on TUNE, rival/coach/clip on STATS. All connections are disconnected on stop.
- Docs: docs/toggles.md, updated README, learning and humanizer notes.

## 4.5.0
- Online learning: bandit table by ball zone/height/distance/rival, epsilon-greedy,
  saved in stats JSON; opponent model (rival goals high/low); imitation bucket
  weights; trained policy loaded from trained/policy.json; docs/learning.md.
- Ground Only toggle, boost spent counter + LOW BOOST warning, boost governor.

## 4.2.0
- Brain states GROUND / AERIAL / KEEPER / ROTATE with a boost governor:
  boost only in AERIAL / KEEPER, max 30% per play, 30% reserve inside.
- Auto inject: queue_on_teleport loader + JobId watch that reloads the script.
- Dark glass hero card with a red gradient.

## 4.1.0
- UNLOAD button (red, header) + End key: full teardown (restores Controls.sample,
  disconnects all, deletes the GUI, clears getgenv().SidestrikeWraith).
- Boost saved: ground boost only while defending, air boost only when close and
  aligned, always keeps a reserve (~30%).

## 4.0.0
- Dark glass look approved by Esteban: near black glass surfaces, crimson
  #FF2E45 accent, mint and cyan states, thin light borders.

## 3.7.1
- Live score + match clock inside the HUD v3 status card.

## 3.7.0
- New sticker-arcade panel (HUD v3): cream paper, ink borders, hard shadows,
  lime/pink/cyan, Bangers font, tabs AUTO / QUEUE / TUNE / STATS with cascade,
  stretchy toggle knob, rotating slider thumb, win rate bar, skewed stat cards,
  confetti + shake on wins, mouse tilt, animated header stripes.

## 3.6.0
- New panel look: graphite + amber identity, mint/coral states, "W" mark,
  section captions with thin dividers, custom toggles and sliders.
- PNG previews rendered with tools/render_ui.py (docs/renders).
- SHADOW defense (don't challenge when a rival gets there first), row tooltips,
  stop() prints a short stats line.

## 3.4.0
- AI tuned with the ranked meta: one challenger + support player (support stays
  in our half, goal never empty), boost only when the plan needs it, aerial
  timing first then boost. Docs: research.md (updates + wiki meta).

## 3.3.0
- Fast stall priority: no extra stall chain when the ball is closer than 3 m
  (fewest ticks to shoot). Stall time measured (~210-230 ms).
- Wall pinch, ceiling pinch and ground pinch branches + names.

## 3.1.0
- Real ladder rank names in the presets: Unranked, Hyperdrive II, Hyperdrive III,
  Apex I, Apex II, Apex III, Rush Legend (Rush Legend 1700+, Apex III 1560-1699,
  Apex II 1440-1559, Apex I 1320-1439, Hyperdrive III 1220-1319,
  Hyperdrive II 1120-1219).
- Sounds toggle for the panel alerts.

## 3.0.0
- Humanizer module: reaction delay, stick tremor, random missed jumps, real
  pauses, jump cooldown, rate limits. Toggle + Legit Level (low / normal / high).
- Rank presets: Bronze ... Rush Legend (reaction, fail rate, precision,
  allowed mechanics, aggression, stick power and speed).
- Rival-aware plan scoring, stalls only when a rival is not near the ball.
- History graph of the last 8 results in the stats box.
- Alerts: rank change and 3+ win streak.
- Training toggle (no queue, no keeper), low power mode (FPS < 28).
- Sim tuning for the low conversion shots.

## 2.10.0
- Live match clock in the status line (score + time left).
- Panel scales down on small screens.

## 2.9.1
- Full shot catalog in the planner and panel: red/flip, purple, gold, white,
  white gold, aerial, ceiling, backboard, pinch, dribble flick, bounce,
  purple catch, ceiling reset catch, gold catch, stall reset / chain / ladder /
  360 stall, pancake / fake / gold kickoff.
- Shot catalog and coverage in docs, conversion table in docs/sim-results.md.

## 2.9.0
- Kickoff variants (pancake, fake, gold), purple/white shot timing.

## 2.8.0
- FPS readout, kickoff dash, session record, sim quick test.

## 2.7.0
- Toast after games, last 8 results, LeftShift auto play toggle.

## 2.6.0
- All-time stats line, live match score in the status.

## 2.5.0
- Ladder stall, 360 stall, gold shot, offline simulator and docs.

## 2.4.1
- Win rate and streak colors in the stats panel.

## 2.4.0
- Saved settings (toggles, selectors, sliders) in the local stats file.
- AI Brain toggle now disables the planner.

## 2.3.0
- Career stats panel (wins, losses, win %, streak, goals, saves, avg, best,
  mode line, rank, RESET) with local save.
- Flip shot and stall chains, mechanics docs.

## 2.2.0
- Aerial anticipation staging (SETUP) before jump.

## 2.1.0
- Stick Speed slider, ping, selector hover, support hysteresis.

## 2.0.1
- Dash recovery, queue status, panel title accent.

## 2.0.0
- Utility AI brain, in-game panel with toggles and tweens.

## 1.0.0
- First version: auto play, keeper, shot aim, auto queue.
