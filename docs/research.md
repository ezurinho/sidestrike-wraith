# Research notes (Sidestrike Soccer)

Collected notes from the game updates, the wiki and player guides. Simple English.

## Game updates

- **Update 30 Nov 2026**: match replays / match history; private 3v3; a new 3v3
  rank; ROLL button; optional Jump; "Faster Stalls" (faster stalls).
- **New Year update 26 Dec 2026**.
- The "Faster Stalls" setting means the stall meta is faster now: the bot should
  keep the stall in the fewest ticks and only chain when there is time.

## Badges and ranks (v4.39.0)

The game has 33 badges (source: https://bloxnew.com/sideswipe-soccer/badges/,
December 2026). The ones the bot can count from match results:

| Badge | How to get it | Bot milestone |
|---|---|---|
| 10 Wins | Win 10 matches | 10 Wins |
| 100 Wins | Win 100 matches | 100 Wins |
| Regular | Play 25 matches | Regular |
| Veteran | Play 100 matches | Veteran |
| 100 Goals | Score 100 goals | 100 Goals |
| Goal Machine | Score 250 goals | Goal Machine |
| Playmaker | Get 50 assists | Playmaker |
| The Wall | Make 50 saves | The Wall |
| Hoops Win | Win a Hoops match | Hoops Win |
| Heatseeker Win | Win a Heatseeker match | Heatseeker Win |
| Volleyball Win | Win a Volleyball match | Volleyball Win |
| Hat Trick | Score 3 goals in one match | Hat Trick |

Badges the bot does not track (need game data it does not read): Rocket Shot
(goal at 60 km/h), Thunderbolt (80 km/h), Sound Barrier (95 km/h), Level
10/25/50, Season Pass Tier 20/40, Nitro/Velocity/Overdrive/Hyperdrive Rank,
Toolbox Opener, Exclusive Pick, Event Finisher, Welcome, Tutorial Graduate,
First Goal, First Win, First Save, First Flip Reset.

Rank ladder: badge data confirms Nitro -> Velocity -> Overdrive -> Hyperdrive
(sideswipesoccer.wiki/players/ranks/). In-client splits confirmed by Esteban
in Ranked 2v2: Hyperdrive II (1120-1219), Hyperdrive III (1220-1319), Apex I
(1320-1439), Apex II (1440-1559), Apex III (1560-1699), Rush Legend (1700+).
Lower tiers stay "Unranked" in the bot until Esteban confirms their MMR
numbers.

Season Pass: Tier 20 and Tier 40 badges; Bolts (shop currency) and XP (pass
progress) are separate (sideswipesoccer.wiki/guides/season-pass/). The
Roblox page showed the game updated 12/27/2026.

## Heatseeker, overtime, mutators and match kinds (v4.46.0)

- World.lua `seekStep` / `seekCarTouch` / `seekLevelHit`: in heatseeker
  (`mut.seek = true`, Modes.lua heatseeker blurb "Hit the ball and it
  flies itself at the other goal, faster every time it changes sides")
  the ball steers toward `arena.goals[seekTeam == 1 and 2 or 1]` at
  `seekSpeed` (Tuning.Heatseeker.targetSpeed 1700, +6% per second up to
  hardVelocityCap 2800). `seekTeam` is the team of the last car that
  touched the ball; a steep wall, roof or ground hit flips it to the
  nearest goal's team. World.lua exposes `seekState(w)` (seekTeam,
  seekSpeed, seekCd) and `setSeek(w, team, speed, cd)`; CARNET_Client
  syncs them from the server snapshot. The bot copies them into the
  prediction world so the predicted path curves like the real ball.
- ClientHUD.lua: `state.ot` shows the Overtime / Next Goal Wins message
  and the clock shows 0:00; `state.clockEnd`, `state.clock`, `state.s1`,
  `state.s2` and `state.phase` drive the scoreboard. The bot adds OT to
  the live score line and shows one toast when overtime starts.
- ResultsScreen.lua `setButtons`: `res.kind == "private"` (with
  `res.challenge` for a challenge match), `res.kind == "tournament"`,
  `res.partyFollower` (party leader picks the next match) and
  `res.matchServer` (next match button). The bot adds notes for private,
  challenge, tournament and party matches.
- Tuning.lua `Mutators`: gravityScale, vehicleScale, maxJumps,
  maxBoostScale, boostStrengthScale, boostRegenScale, ballScale,
  ballGravityScale, ballBounceScale, ballSpeedCapScale,
  groundControlScaler and airControlScaler; World.new uses
  `Tuning.World.gravity * mut.gravityScale`, so the car gravity changes
  with mutators. `jumpTimeForHeight` now takes the gravity scale and the
  keeper passes `w.mut.gravityScale`.
- HomeScreen.lua: `profile.season.premium` marks the paid Season Pass
  track; the bot shows `Premium` next to the pass tier.

## Action stats, overtime, tournament and stance (v4.45.0)

- ResultsScreen.lua `fillBreakdown`: `res.players[slot].acts` is an
  optional table with `goal`, `assist`, `save`, `powershot`, `fliphit`,
  `aerial` and `shot`; when it is missing the screen falls back to
  `goals`, `assists`, `saves` and `shots`. The bot saves the same counts
  and shows them in STATS.
- ResultsScreen.lua `show`: the header adds `Overtime` when
  `res.overtime` is set and the match clock when `res.duration` is a
  number above 0. The bot saves both on the match entry.
- ResultsScreen.lua `setButtons`: `res.tourney` has `bestOf`, `winsA` and
  `winsB`; the bracket button reads `Series {a}-{b}` with
  `a = winsA + (winner == 1 and 1 or 0)` and
  `b = winsB + (winner == 2 and 1 or 0)`. The bot uses the same math for
  the tournament toast.
- ClientState.lua: the server sends `afk` and `rejoin` events and the
  client stores them in `ClientState.afk` and `ClientState.rejoin` (shape
  not documented, so the bot only checks truthiness). CarBallConfig.lua
  Seats: `afkWarn = 30`, `afkTakeover = 40`, `afkKick = 120`.
- Tuning.lua: `jumpImpulseScale = 4`, `jumpForceScale = 24`,
  `jumpForceTime = 0.25`, `boostForceScale = 21.5`,
  `Tuning.World.gravity = -9.81`. World.lua gives the ball
  `gravityScale = 0.9` (Tuning.Ball) and the car body the default 1, so
  the car falls at 9.81 m/s². `jumpTimeForHeight` used 9.81 * 0.9 before;
  it now uses 9.81 (for y = 10 the time goes from 0.696 s to 0.710 s).
- ArenaProfile.lua: standard and shortstack `goalLine = 2560` UU
  (25.6 bot units); hoops and volleyball have no `goalLine` and the line
  comes from the goal box edge (`goalBox`). The Defense Only home spot
  used the goal box center (inside the pocket) and now uses the line.

## Mode aim, goal line and profile stats (v4.44.0)

- ArenaProfile.lua: hoops rim is a ring at x 2540 UU, y 651 UU with x
  radius 569 UU and z radius 652 UU; the hoop goal box is x 1950..3400 UU,
  y -7..677 UU. Modes.lua scores hoops as `inside` (the ball must be fully
  inside the box), so the ball has to drop through the rim. The bot aims
  at the rim center, one ball radius above the ring (Tuning.Ball.radius
  150 UU = 1.5 bot units).
- ArenaProfile.lua: volleyball goals are `onTouch` floor areas: team 1
  x -2079..-605 UU, team 2 x 562.4..2096.9 UU, y -340..21 UU. The bot aims
  low at the middle of the opponent's floor.
- Goal box: `w.arena.goalLine` is 2560 UU for standard and shortstack and
  nil for hoops and volleyball. The goal line is now signed (negative for
  team 1, positive for team 2) so the keeper, threat check and clear
  direction use the right side for both teams.
- HomeScreen.lua: `profile.stats.winStreak`, `profile.stats.lostStreak`
  and `profile.stats.matches` drive the streak badge and the streak
  restore offer; the bot reads them for the Game profile card.
- Guides (sideswipesoccer.wiki/guides/minigames and
  /guides/boost-and-aerials): hoops trains aerial placement and soft touch
  height; volleyball trains net-side timing and patient pops; heatseeker
  trains recovery; feather boost instead of holding it.

## Session, rival and mode records (v4.43.0)

- `Stats.data.modes` keys are `mode:size:type` (e.g. `soccar:2:casual`), so
  per-mode totals add up every size and type for that mode.
- `Stats.data.opp[userId]` stores the rival model: `g` (goals conceded),
  `high` (high balls) and now `w` / `l` (wins and losses against that
  rival). The rival is the closest opponent to the ball while in a match.
- `state.session` counts the session: stalls, best chain, goals, saves,
  shots, XP, Bolts, Pass XP, MVPs and now wins and losses.
- `res.players[slot]` carries `points`, `goals`, `saves`, `assists`,
  `active`, `bot`, `userId`, `name`; the MVP rule from ResultsScreen.mvpOf
  is saved on each match entry as `mvp = 1`.
- Modes.lua blurbs give the one line mode tips (hoops: heavy ball over the
  rim; heatseeker: ball flies at the goal; volleyball: drop it on their
  side; mutators: random rules, casual only).

## Queue status, drops and boosts (v4.42.0)

Read from the game's own client code (dump: `ClientState.lua`,
`ClientMenu.lua`, `QueueStrip.lua`, `ResultsScreen.lua`, `HomeScreen.lua`):

| Where | Fields | Use in the bot |
|---|---|---|
| ClientState.queue | waited, state (search/teleporting), ranked, mode, size, sizes, party, here, window, cross, botFillAfter, waiting | Queue status card |
| ClientState.population | c<size>_<mode>, r<size>, sr<size>, cat_*, off | players in the selected queue |
| results.reward | crate, crateWhy (firstWin/cap), extraCrates, blueprint, unlocked, challenges, custom | match notes toasts, drops totals |
| results | teammateLeft, forfeit, endedEarly, replaced | match notes toasts |
| profile | crates (table of counts), xpBoostUntil, boostUntil | Toolboxes and boost timers |

The game's queue card shows `waited + elapsed` as m:ss, `Match Found` when
`state == "teleporting"`, `N Searching On This Server` and `±window` for
ranked, `N Players Waiting On This Server` and `Match Starts In Ns` from
`botFillAfter - waited` for casual. The results screen shows the toolbox
tier (`Crates.isTier`), `First Win Of The Day` when `crateWhy == "firstWin"`,
`Daily Toolbox Limit Reached` when `crateWhy == "cap"`, `More Toolboxes`
(`extraCrates`), `Blueprint · <item>`, `New!` items (`unlocked`),
`Challenges Done` (`challenges`) and notes for forfeit, teammate left,
ended early and bot finished. HomeScreen shows the XP pill when
`xpBoostUntil` or `boostUntil` is in the future and sums `profile.crates`
for the toolbox badge.

## Modes and queue rules (v4.41.0)

Read from the game's own client code (dump: `Modes.lua`, `QueueStrip.lua`,
`ClientMenu.lua`, `ResultsScreen.lua`):

| Mode | Team sizes | Ranked | Notes |
|---|---|---|---|
| soccar | 1, 2, 3 | yes | classic mode |
| hoops | 1, 2 | no | heavy ball, hoop |
| heatseeker | 1, 2 | no | ball flies at the goal |
| volleyball | 1, 2 | no | net, own half |
| mutators | 1, 2 | no | random rules, `RANKED_MUTATORS = false` |
| snowday | 1, 2 | no | `retired = true` (Christmas only) |

`Modes.ids` is the list of non-retired modes. `Modes.allowsSize(mode, size)`
checks `teamSizes` and `isOpen`. `Modes.sanitize(mode)` falls back to
`soccar`. The casual quick queue sends `playPublic { size, mode }`; the
ranked queue sends `playRanked { sizes = { n }, mutators = false }`. The
results screen rematch sends `playRanked` with the team size number (or
`{ mutators = true, sizes = {} }` for mutators) and `playPublic { size,
mode }` for casual.

Rank results (`ResultsScreen showRank`): `res.rank` has `placed`,
`justPlaced`, `tierUp`, `tierDown`, `change` (MMR delta), `mmr`, `label`,
`reduced`, `boosted`, `shielded`. MVP (`ResultsScreen mvpOf`): the player
with the most points on the board; the local player gets MVP when their
points are above zero, they are active and nobody has more points.

## Profile and rewards data (v4.40.0)

Read from the game's own client code (dumps in the local research folder:
ClientState.lua, HomeScreen.lua, ClientMenu.lua, ResultsScreen.lua):

| Where | Fields | Use in the bot |
|---|---|---|
| profile | level, xp, xpThis, xpNext | level and XP bar |
| profile | coins | Bolts balance |
| profile | season.id, season.tier, season.premium, season.running | Season Pass tier |
| profile | challenges.daily.list / weekly.list (done, claimed) | challenge counts |
| profile | xpBoostUntil | saved with progress |
| results.reward | xp, bonusXp, passXp, passTier, passTierUp | REWARD toast, totals |
| results.reward | coins, totalCoins | Bolts gained, balance |
| results.reward | level, leveledUp | LEVEL UP toast |
| results.reward | event.points, event.tier, event.tierUp | EVENT toast |
| results.reward | challenges, crate, extraCrates, unlocked | not shown yet |

XP math from HomeScreen: the bar is `(xp - xpThis) / (xpNext - xpThis)`.
The results screen shows Match XP as `xp - bonusXp` and Bonus XP as
`bonusXp`, so `xp` is the total XP gained in the match.

New Year's Update (Dec 26, 2026): a presentation refresh (high-speed cars,
giant ball, bright field); the wiki lists no specific rewards, requirements
or deadline (sidestrike-soccer.wiki/updates). The game page showed the
experience updated 12/27/2026.

## Ranked meta (wiki: sidestrike-soccer.wiki)

- One player challenges the ball, the rest support or cover.
- Never leave the goal empty.
- Spend boost only in challenges that can be won.
- In the air: timing first, boost after.
- Flip at contact for power (red shot).
- Always recover toward the ball-goal line.

## What the bot does with this

- Rotation: `mateCloser` makes the second player hold a support position behind
  the ball (SUPPORT), clamped to our own half so the goal is never empty.
- Boost: 30 unit tank that refills on the ground, 30% reserve, only in the
  air (aerial / keeper) and only when not already flying fast at the ball.
- Aerial: boost turns on after a short delay (`0.12 s`) so the jump timing is
  set first.
- Flip at contact: the flip happens inside 3.3 m of the ball.
- Recover: the support spot sits on the ball-goal line.
- ROLL: the script sends the same air roll input as the ROLL button
  (`roll` / `rroll` on the Input remote) for stalls.

## Sources

- Sidestrike Soccer wiki: https://sidestrike-soccer.wiki (skills, mechanics,
  goalkeeping, ranked)
- Sidestrike updates (30 Nov 2026, New Year 26 Dec 2026)
- Badges: https://bloxnew.com/sideswipe-soccer/badges/ (33 badges, Dec 2026)
- Ranks: https://sideswipesoccer.wiki/players/ranks/
- Season Pass: https://sideswipesoccer.wiki/guides/season-pass/
- Roblox page: https://www.roblox.com/games/72198716631731/Sidestrike-Soccer
- Sidestrike Soccer wiki (modes, skills, mechanics, updates):
  https://sidestrike-soccer.wiki/ , /modes , /skills , /mechanics , /updates
- RLSideSwipe Flip Reset wiki: https://rlsideswipe.fandom.com/wiki/Flip_Reset
- RLSideSwipe guides (Aoeah, gamerjournalist, learnrl) linked in mechanics.md

## Volleyball net, arena bounds, aerial jump timing and mutator reach (v4.47.0)

Sources read: ArenaProfile.lua (ModeData.volleyball, ModeData.hoops,
variant, extent, kick), Modes.lua (score = "touch", ownHalf, kickoff),
World.lua (World.new, ballR = radius * ballScale, CarPresets.scaled,
forcefield chains), Tuning.lua (Mutators, Ball, Vehicle jump and boost),
Vehicle.lua (tickJump, routeJumpDodge, actionShot), ClientState.lua
(partySize, isPartyLeader), ResultsScreen.lua (setButtons matchServer),
sideswipesoccer.wiki/guides/minigames (volleyball: timing pops over a
net-like barrier, patient aerials).

Values:
- Volleyball net: ball-only forcefield box corners {4,-110,4,660,-4,660,
  -4,-110} UU lifted by 1.625 m -> x +-0.04 m, y 0.525..8.225 m. Ball
  radius 150 UU = 1.5 m -> the ball center must cross x = 0 above
  9.725 m. Net spline (StaticLevel) runs 1.625..4.925 m, so cars drive
  under it. Floor boxes (score = "touch", touches within BR): team 2
  x 5.624..20.969 m, team 1 x -20.79..-6.05 m, y -3.4..0.21 m.
- Arena extent (UU): standard +-3328, top 2688, goalLine 2560; hoops
  -3082.64..3082.19, top 2603.5; volleyball -3389.07..3379.93, top
  2756.6. 1 stud = 0.315789 m.
- Jump: jumpImpulseScale 4, jumpForceScale 24 for 0.233 s, boost
  21.5 m/s^2, gravity 9.81 * gravityScale, maxBoostSpeed 22 m/s. Rise
  time to 4.2 m = 0.34 s, 6.5 m = 0.50 s, 10 m = 0.71 s, 15 m = 0.97 s,
  20 m = 1.19 s, 25 m = 1.39 s. The bot keeps the old 0.72 s lead for
  low balls (the plan search needs time to reach the approach point) and
  uses the height lead only above 0.72 s; match_sim jump_lead = height
  gives the same 8-0-0 and 2.25 aerial tries as the fixed timing.
- Mutators: ballScale scales the ball radius, vehicleScale scales the
  car box and suspension (CarPresets.scaled).
- Party: ClientState.partySize() = #party.members or 1;
  ClientState.isPartyLeader() = party == nil or party.leader == userId.
  ResultsScreen setButtons uses res.matchServer -> act("nextMatch").

Ideas kept out: a fixed lob point for every ball position (the landing
spot moves too much with hit speed, so volleyLob scans angles instead);
turning the keeper off in every mode (only volleyball uses the lob plan
for saves).

## Match drop label, freeplay and drill toasts (v4.65.0)

Sources: the game dumps in potassium/src (ResultsScreen.lua fillRewards,
ClientHUD.lua PauseNote and pause grid).

- ResultsScreen.lua fillRewards: crateWhy "firstWin" shows "First Win Of
  The Day", any other crate shows "Match Drop".
- ClientHUD.lua PauseNote: "Practice Is Waiting For You" when
  session.kind == "freeplay".
- ClientHUD.lua pause grid: ClientState.drill shows "Retry Shot" and
  "Leave Training".

## Ranked tag, replay hint and spectate toast (v4.64.0)

Sources: the game dumps in potassium/src (ClientHUD.lua session.ranked,
replay buttons and spectating note).

- ClientHUD.lua: session.ranked is true in ranked matches; the leave
  button shows "Leave (Counts As A Loss)".
- ClientHUD.lua replay: the pause grid shows "Stop Watching" while the
  replay runs.
- ClientHUD.lua PauseNote: "You Are Watching This Match" when
  session.spectating is true.

## Ranked leave note, session map fallback and pause toast (v4.63.0)

Sources: the game dumps in potassium/src (ClientHUD.lua leave button,
refreshMapBtn and PauseNote).

- ClientHUD.lua: when session.ranked and not spectating, the leave button
  says "Leave (Counts As A Loss)".
- ClientHUD.lua refreshMapBtn: the map label reads ClientState.session.map
  and shows "Map: {name}".
- ClientHUD.lua PauseNote: "The Match Keeps Running For Everyone Else"
  when the pause menu is open in a match (not freeplay or spectating).

## Scorer title, forfeit note, daily reset toast and freeplay labels (v4.62.0)

Sources: the game dumps in potassium/src (ClientHUD.lua ScoredBy, Leave
button and freeplay HUD, ResultsScreen.lua daily limit reset).

- ClientHUD.lua ScoredBy: ScorerName.Text = roster[slot].name,
  Title.Text = titleCase(roster[slot].title.text), StreakBadge count =
  roster[slot].streak when > 0.
- ClientHUD.lua pause button: "Leave (Counts As A Loss)".
- ResultsScreen.lua: "Daily Limit Has Reset" when the daily toolbox limit
  resets; the limit card shows 86400 - server time % 86400.
- ClientHUD.lua freeplay HUD: "No Clock" and "No Score" labels.

## Toolbox limit reset, drill guard and dodge count (v4.61.0)

Sources: the game dumps in potassium/src (ResultsScreen.lua daily
toolbox limit, ClientHUD.lua drillOwns and showcase, ClientWorld.lua
u385.dodge).

- ResultsScreen.lua: when crateWhy is "cap", Why.Text shows "Daily Limit
  Reached · Resets In {time}" with left = 86400 - workspace:GetServerTimeNow()
  % 86400, formatted "%dh %dm" or "%dm".
- ClientHUD.lua: ClientState.drill, ClientState.course and
  ClientState.showcase are checked to decide if the game's own drill UI
  owns the screen.
- ClientWorld.lua u385.dodge(x, y, vx, vy, slot): slot is arg 5; the sfx
  volume is 1 for ClientState.mySlot.

## Mode word goal toast and event points (v4.60.0)

Sources: the game dumps in potassium/src (Modes.lua word, ClientHUD.lua
goal phase, CarBallConfig.lua Points, ActionPredict.lua award).

- Modes.lua: soccar word "GOAL!", hoops "BASKET!", heatseeker "GOAL!",
  volleyball "POINT!", mutators "GOAL!".
- ClientHUD.lua goal phase: shows LocData.mode(id, "word") with the team
  name; GoalSpeed.kmh is hidden for hoops and volleyball.
- CarBallConfig.lua Points: shot 20, aerial 20, fliphit 30, powershot 40,
  save 50, assist 50, goal 100, reset 0. ActionPredict.lua awards them
  through the "act" fx (slot, kind, points).

## Premium pass hint, profile fallback and touch flag (v4.59.0)

Sources: the game dumps in potassium/src (HomeScreen.lua premium pass
popup, ClientState.lua settings touch flag).

- HomeScreen.lua: profile.tier, profile.premium and profile.running are
  top-level profile fields; when not premium and running, tiers reached
  show "Premium Would Have Given You" with "Tier {n} Reached  ·  Unlock
  Premium To Claim It Now".
- ClientState.lua saveSettings: settings.touch or false is sent with the
  other settings; default is false.

## Season end, VIP perk and zoom clamp (v4.58.0)

Sources: the game dumps in potassium/src (HomeScreen.lua season timer and
VIP offer, ClientState.lua camera zoom range).

- HomeScreen.lua: Seasons.leftText(season.endsAt, now) shows "Ends In
  {time}" or "Season Ended"; profile.season.endsAt and profile.season.running.
- HomeScreen.lua VIP offer: profile.perks.shopplus == true gives "+25% XP"
  and extra daily items (Catalog.SHOP_PLUS_EXTRA).
- ClientState.lua: CAM_ZOOM_MIN = 0.8, CAM_ZOOM_MAX = 1.4, CAM_ZOOM_STEP
  = 0.1.

## Settings extras, double bolts and phase toasts (v4.57.0)

Sources: the game dumps in potassium/src (ClientState.lua settings
defaults, ResultsScreen.lua refreshDouble, ClientHUD.lua Go! and Full
Time messages).

- ClientState.lua settings: goalFlashes = true, freeplayMusic = false,
  lockJoystick = false, rollButtonAir = false.
- ResultsScreen.lua refreshDouble: profile.stats.doubleBolts > 0 and
  profile.shop.prices.double_bolts ~= nil shows the Double button with
  the price; the act is doubleBolts.
- ClientHUD.lua updateState: phase Play after Countdown shows "Go!";
  phase End shows "Full Time".

## Lost streak, inventory, scorer name and starter hint (v4.56.0)

Sources: the game dumps in potassium/src (HomeScreen.lua offerStreakRestore
and tutorial pip, ClientState.lua owned/equipped, ClientHUD.lua Scored By,
ClientMenu.lua firstToolboxWaiting).

- HomeScreen.lua offerStreakRestore: profile.stats.lostStreak >= 2 opens
  the Streak Lost popup; the price is profile.shop.prices.streak_restore.
- ClientState.lua owned/equipped: profile.owned[id] == true and
  profile.equipped[slot] = id (defaults in Catalog.defaults).
- ClientHUD.lua Scored By: ScorerName is roster[scorerSlot].name (or the
  team name) and the caption is Own Goal when the slot is not in the
  roster.
- ClientMenu.lua firstToolboxWaiting: profile.tutorialDone == true and
  profile.openedToolbox == false with profile.drawTier or a crate count
  above 0.
- Ideas kept out: partyInvite, tradeInvite, challenge, wheel, seasonCrate,
  hwbox and honk events (payload shapes not in the dumps).

## Player title, join gift, audio line and party names (v4.55.0)

Sources: the game dumps in potassium/src (ClientMenu.lua profile.title and
profile.persistent, HomeScreen.lua showJoinGift, ClientState.lua settings
volumes and matchMusic, ClientMenu.lua onParty party.members).

- ClientMenu.lua: profile.title is shown with Titles.get(profile.title)
  and LocData.title(profile.title); profile.persistent == false shows
  "Not Saved".
- HomeScreen.lua showJoinGift: profile.joinGift is an item id; the name
  is LocData.item(id) and the seen act is joinGiftSeen.
- ClientState.settings: volume, musicVol, goalVol, pinVol (0..1) and
  matchMusic (boolean).
- ClientMenu.lua onParty: party.members[i].name is the member name.
- Ideas kept out: profile.history (HistoryPanel shape unknown), title
  pass act (no claim act found in the dumps).

## Game settings, freeplay, own goal and toolbox pick (v4.54.0)

Sources: the game dumps in potassium/src (ClientState.lua settings and
interp, NetBridge.lua step, ClientState.lua cratePick, ClientWorld.lua
u385.powershot and u385.fliphit, ClientHUD.lua Own Goal caption,
ClientMenu.lua session.code / botFill / botSkill and botLevelName).

- ClientState.settings: camMode (auto / ball / car), camZoom 0.8..1.4,
  camSmooth (low / normal / high), attackSide (left / right), mouseAim,
  stickRoll, rollToggle, lockJoystick, jumpBoostButton, rollButtonAir,
  showHelp, reducedShake, lowEffects, goalFx (all / mine / basic),
  goalFlashes, volumes, music, matchMusic, freeplayMusic, quickChat,
  actionPopups, trades, freeplayBoost, freeplayGoals, gfx, binds.
- NetBridge.lua step: ClientState.localSim = freeplay local sim running,
  ClientState.localUnlimited = CARNET_LocalPlay boostIsUnlimited()
  (freeplayBoost or a shot with infinite boost), ClientState.interp from
  ClientState.stepInterp (clamp(jitter spread + 0.035, 0.055, 0.16)).
- ClientWorld.lua u385: powershot (x, y, speed, ?, slot, angle) and
  fliphit (x, y, speed, ?, slot, angle) are hit fx for the slot at arg 5,
  same shape as critical and dodgehit.
- ClientHUD.lua goal fx: roster[scorerSlot] nil (scorerSlot 0 or nil)
  shows the Own Goal caption.
- ClientState.lua "cratePick": { ok, kind, id, dupe }; kind "item" with
  dupe true is a duplicate, kind "crate" is another toolbox.
- ClientMenu.lua private match: session.code (party code), session.botFill
  (bots on/off), session.botSkill (rookie Easy, allstar Hard, supersonic
  Insane, else Normal).
- Ideas kept out: "bump", "bounce", "land", "jump" and "dodge" fx (no
  clear use yet); the game's keybinds table (shape not in the dumps);
  profile.perks / joinGift / drawTier (shop and season UI only).

## Reward drops, save, notices and ranked ranks (v4.53.0)

Sources: the game dumps in potassium/src (ResultsScreen.lua fillBolts
and reward tiles, ClientWorld.lua u385.save, ClientState.lua notice and
announce events, ClientHUD.lua notice/announce toaster, ClientMenu.lua
profile.ranked).

- ResultsScreen reward: crate (string, Crates.isTier), crateWhy
  ("firstWin" -> First Win, "cap" -> Daily Toolbox Limit Reached),
  extraCrates ("More Toolboxes +N"), blueprint (item key, shown as
  "Blueprint · {name}"), bonusCoins ("Bolt Boosts +N") and coinParts
  (per-source bolts). reward.coins is the base bolts; bonusCoins is
  added on top; totalCoins is the new balance.
- ClientWorld u385.save(slot): the server sends fx "save" with the slot
  of the saver (sound is louder for the local slot).
- ClientState "notice": (text, kind) where kind "badge" comes from
  LocData.bySource and other text from Loc.server; ClientHUD shows it
  with HudFx.toaster. "announce": { text, name, userId } from an admin,
  shown as a toast with the admin name and avatar.
- ClientMenu profile.ranked: keys "1", "2", "3" and "m" (1v1, 2v2, 3v3,
  mutators), each a rank entry passed to LocData.rankLabel and
  RankEmblem.set.
- Ideas kept out: the "bump", "bounce", "land", "jump" and "dodge" fx
  events (no clear use in the panel yet); coinParts breakdown (too long
  for a toast).

## Hit, reset, shot and roster events (v4.52.0)

Sources: the game dumps in potassium/src (ActionPredict.lua onTouch and
onActionShot, World.lua balltouch event, CARNET_LocalPlay.lua _events and
_flow, Vehicle.lua applyBallReset, ClientHUD.lua roster title and streak,
ClientState.lua isTutorial).

- ActionPredict onTouch: a balltouch for the local slot with approach
  speed over 8 m/s (0.12 s cooldown) emits fx "hit" with x, y, approach
  speed, ball speed, slot and angle. World.lua balltouch: slot, contact
  x, y, relative approach speed in m/s, ball speed after contact.
- ActionPredict onActionShot: "dodgeshot" emits fx "critical" (and act
  "fliphit" the first time), "jumpshot" emits fx "dodgehit".
- CARNET_LocalPlay _events: the local car "ballreset" event with the
  resetContactGap (8 ticks) passed emits fx "flipreset" (slot, ball x,
  ball y). Vehicle.applyBallReset sets jumps and dodges back to maxJumps
  and emits "ballreset" when 2 or more wheels touch the ball.
- CARNET_LocalPlay _flow: fx "goal" scorerSlot is the local slot when
  the local player touched last and the local team scored, else 0.
- ClientHUD roster: title.text (title-cased with the same gsub rule) and
  streak (number) are shown on the Scored By card.
- ClientState.isTutorial: session.tutorial == true.
- Ideas kept out: the "save" fx event (the emitter is server-side, not in
  the dumps); the "bounce" fx event (no use for the bot yet).

## Results, replay, ping, queue and boost rules (v4.51.0)

Sources: the game dumps in potassium/src (ResultsScreen.lua setButtons,
ClientWorld.lua startReplay/stepReplay, ClientHUD.lua Ping and paused,
CARNET_Client.lua MAX_RTT, QueueStrip.lua playlistName, World.lua
starterStep, Vehicle.lua tickBoost/tickJump, Tuning.lua Settings).

- ResultsScreen setButtons: private -> Rematch (act "rematch") when
  canRematch, else "Waiting For Host"; tournament -> Back To Bracket
  (leave); partyFollower -> "Waiting For Party Leader"; matchServer ->
  act "nextMatch"; else act ranked and "playRanked" or "playPublic".
- ClientWorld: startReplay sets ClientState.replaying = true and emits
  "replay"; stepReplay clears it when the replay ends or the state leaves
  Goal. GOAL_REPLAY lead 3.7 s (state.replayLead), so the Goal phase
  starts before the replay plays.
- ClientHUD: Ping visible when ClientState.netLive and MAX_RTT (0.3) <
  netRtt; text "Ping {ms} ms · Too High To Play". ClientState.paused =
  Pause.Visible or Help.Visible or Settings.Visible.
- QueueStrip playlistName: queue.modes with more than one mode and not
  ranked -> "Minigames {size}".
- World starterStep: mut.starterHelp 1 pushes the ball toward +x, 2
  toward -x, near the goal line.
- Vehicle tickBoost: boostInputDirectionRatio 0.8, boostForceScale 21.5
  * mut.boostStrengthScale, maxBoostSpeed 2200 UU/s; the force is 0 when
  the speed along the boost direction is >= 22 m/s.
- Ideas kept out: changing the boost governor's closing check (the sim
  does not model the 22 m/s cap); showing the private lobby code (not
  needed for auto play).

## Car speed, session guards, goal speed and win rate (v4.50.0)

Sources read: Tuning.lua (VehicleVariants standard / medpace, Settings
maxBoostFuel 100), Vehicle.lua (maxDriveSpeed = Tuning.VehicleVariants[mut.vehicle].maxDriveSpeed),
Modes.lua (hoops and volleyball set vehicle = "medpace"), CarPresets.lua
(only box / suspension / density / friction, no speed), ClientState.lua
(session fields, state.practice, replaying), ClientHUD.lua (HUD hidden on
session.replay, "Stop Watching" on spectating, testDrive, Practice /
Freeplay label, Countdown max(1, ceil), GoalSpeed.kmh, Scored By card),
CARNET_LocalPlay.lua (goal fx event: team, x, y, scorerSlot, speed m/s),
ResultsScreen.lua (reward.totalCoins, Balance line), ClientWorld.lua
(state.replay, replayLead), ClientMenu.lua (profile.stats keys).

Values:
- Car speed: Tuning.VehicleVariants.standard = {} (maxDriveSpeed 1450
  UU/s = 14.5 m/s), medpace = { maxDriveSpeed = 1725, ... } (17.25 m/s).
  Modes.lua sets vehicle = "medpace" for hoops and volleyball. The bot
  used 14.5 in the plan search estimate (15.5 / 15.0 with the +1.0 / +0.5
  margin), the beaten check and the aerial sideways limit.
- Session flags: ClientState.session.replay hides the HUD (ClientHUD
  v201), session.spectating shows "Stop Watching", session.testDrive is
  the garage test drive, session.kind is "match" / "private" /
  "tournament" / "freeplay", state.practice hides the score cells and
  shows "Practice" / "Freeplay" with "No Clock" / "No Score".
- Goal speed: CARNET_LocalPlay emits _fx("goal", team, x, y, scorerSlot,
  sqrt(vx^2 + vy^2)) with the ball speed in m/s. ClientHUD calls
  GoalSpeed.kmh(speed) and shows "N km/h" only when speed > 0 and the mode
  is not hoops or volleyball. km/h = m/s * 3.6.
- Win rate: profile.stats has matches and wins; the bot shows
  wins / matches * 100 rounded.
- Balance: ResultsScreen shows "Balance {n}" from reward.totalCoins.

Ideas kept out: a kickoff flag for hoops and volleyball (the ball is
launched up at kickoff, so the normal aerial / volley plan already handles
it); a goal speed record in the COACH line (the toast is enough and the
line is already long); scaling the boost reserve with the kickoff tank
(START_BOOST 33; the tank refills to 100 in about 1.5 s on the ground).

## Live phases, forfeit vote, mutator flags and map (v4.49.0)

Sources read: ClientWorld.lua (state.phase, replay, skipped, replayLead),
ClientHUD.lua (Countdown phaseEnd, Goal scorer, End full time, 30 Seconds
Remaining callout, forfeit event toast), ClientState.lua (state, on,
forfeit event), CarBallConfig.lua (COUNTDOWN 3, GOAL_TIME 3.4, GOAL_REPLAY,
START_BOOST 33), World.lua (goaltend noBoostAndJump, carCollision, seek),
Tuning.lua (Mutators, BallVariants), QueueStrip.lua (queue.follower),
NetBridge.lua (applyMods arenaId, customMap), ResultsScreen.lua (res.ranked).

Values:
- Phases: ClientWorld/ClientHUD use state.phase = Countdown (phaseEnd -
  server time, COUNTDOWN 3), Play, Goal (scorer = team 1/2, replay,
  replayLead, skipped) and End (Full Time). ClientHUD shows "30 Seconds
  Remaining!" when the clock is between 27 and 30.5 s in Play.
- Forfeit: ClientState emits "forfeit" with { votes, needed, voted,
  expiresIn }; ClientHUD toasts "A Teammate Voted To Forfeit (votes/needed)"
  when not voted.
- Mutators: Tuning.Mutators adds carCollision (false), ball ("standard" /
  "cube" / "puck" / "hoops" / "heatseeker"), seek (false) and goaltend
  ("none" / "noBoostAndJump"). World.lua blocks boost, jump and side flip
  inside the own goal when goaltend == "noBoostAndJump".
- Queue: QueueStrip hides Cancel when queue.follower is true (the party
  leader started the search).
- Map: NetBridge applyMods sets ClientState.arenaId = mut.arena or
  "standard" and ClientState.customMap for custom maps.
- Boost: CarBallConfig.START_BOOST = 33 fuel at kickoff; the 4 remaining
  me.boost > 30 checks now use boostReserve(w.mut, 10).

Ideas kept out: auto-skipping the goal replay (the bot sends nothing
outside Play); mirroring server notices or admin announcements (the game
already shows its own toasts).

## Ping jitter, rank result notes, profile stats and Shot Trainer acts (v4.48.0)

Sources read: ClientState.lua (jitterWindow, stepInterp, on, emit, mySlot),
CarBallConfig.lua (Net.interp 0.055, Net.maxInterp 0.16), ActionPredict.lua
(fx events, onTouch, onActionShot, slotOf), ResultsScreen.lua (showRank,
rankLine), ClientMenu.lua (profile stat keys), Vehicle.lua (addBoost,
tickBoost, maxBoostFuel * mut.maxBoostScale), Tuning.lua (Settings
maxBoostFuel 100, boostRegenRate 45, Mutators maxBoostScale 1).

Values:
- Jitter: ClientState.stepInterp keeps the last 2 s of `{ at = os.clock(),
  v = workspace:GetServerTimeNow() - snapshotTime }` in jitterWindow. With
  12 or more samples it sets interp = clamp(max(v) - min(v) + 0.035,
  0.055, 0.16). pingJitter returns (max - min) * 1000 ms with the same 12
  sample gate. netLead = 0.05 + clamp(ping / 2000, 0, 0.15) +
  clamp(jitter / 2000, 0, 0.08): 42 ms ping and 18 ms jitter gives 0.080 s
  (was 0.071 s), 150 ms ping and 80 ms jitter gives 0.165 s.
- Rank notes: ResultsScreen showRank sets RankNote to Placed! / Rank Up! /
  Rank Down / Placement Match first, then reduced ("Teammate Left · Loss
  Reduced"), boosted ("Underdog Bonus") and shielded ("top" = Top Scorer ·
  Loss Reduced, "both" = Top Scorer, Lower Rated Team · Loss Reduced,
  other = Lower Rated Team · Loss Reduced). res.rank.mmr is the current
  rating (RankEmblem.setRating).
- Profile stats: ClientMenu.lua stat keys are matches, wins, goals,
  assists, saves, shots; HomeScreen adds winStreak and lostStreak.
- Boost tank: Vehicle.lua addBoost and tickBoost cap fuel at
  maxBoostFuel * mut.maxBoostScale (100 * scale) and treat a negative
  scale as infinite. boostReserve scales the 30 / 10 reserve by the same
  scale, clamped 0.25..4.0 so a tiny or huge mutator tank keeps a fair
  share.
- Shot acts: ActionPredict.lua emits "fx" with ("act", slot, name, points)
  for aerial (airT >= 0.35 s, ball speed > 30, ball y > 10 studs, not
  grounded), fliphit and powershot (flip hit with speed > 12, not
  grounded). The Shot Trainer accepts the matching act for the shot and
  keeps the 3.2 m touch check as a fallback.

Ideas kept out: using ClientState.interp directly for the lead (the bot
reads the predicted client world, not the interpolated view, so the
snapshot spread is the right signal); changing the aerial jump lead with
ping (the height lead already has a 0.06 s margin and the sim does not
model ping).

## Forum and wiki ideas (v4.25)

Sources read: Sidestrike Soccer wiki guides "1v1: Solo Match Tips", "Kickoff
Guide", "Ball Control" (sidestrikesoccer.wiki, Nov 2026) and RLSideSwipe tips
threads on Reddit (boost management, kickoff, recovery).

Ideas that match what the bot already does:
- boost reserve: never spend the whole tank on one challenge (we keep 30%).
- keeper: time the jump, boost only if the ball is reachable (keeper block).
- clear to the side, not the middle (clear direction from our goal).
- after a miss, recover first (fast fall).

Two ideas tested in the match simulator (24 matches each, AI Brain):

| idea | W-D-L | goals for | goals against |
|---|---|---|---|
| baseline | 20-3-1 | 4.50 | 0.79 |
| score aware tempo (lead 2 -> defend from 10 m, trail 2 -> 5 m) | 20-3-1 | 3.58 | 1.12 |
| aim at the post on the kickoff | 22-2-0 | 4.29 | 1.21 |

Both were kept out: the tempo rule scored less, the kickoff post aim won more
games but let in more goals.

## No rewards toast, freeplay reset hint and coach render (v4.66.0)

Sources: the game dumps in `potassium/src` (ResultsScreen.lua, ClientHUD.lua,
ClientState.lua, HomeScreen.lua, ClientMenu.lua, QueueStrip.lua,
Controls.lua, ClientWorld.lua).

- ResultsScreen.lua fillRewards: no crate shows Name "No Toolbox" and Why
  "No Rewards This Match" when reward is nil. The bot now toasts
  `NO REWARDS  no toolbox this match` in that case, except when the match
  ended early or a bot finished it (those already have their own notes).
- ClientHUD.lua freeplay menu: the reset button says "Reset Car And Ball".
  The freeplay toast now adds `reset car and ball in the game menu`.
- Remaining dump strings checked and already covered: game settings
  (mouse tilt, roll, stick roll, jump boost, audio, music, goal fx, touch),
  forfeit vote, ranked leave warning, spectate, replay, freeplay, drill,
  pause, overtime, 30 s, own goal, full time, go, map, ping too high,
  toolbox drops, daily limit, premium pass, season end, join gift, title,
  owned and equipped items, party names, lost streak, starter hint, double
  bolts, bot skill names, ranked ranks.
- Still not used: shop perk names (Name Glow, Shop Plus, Fast Toolboxes,
  Double Bolts From Every Match, Double XP From Every Match, Honk In
  Matches), map maker labels (Map Maker, Community Maps, Back To Editor,
  Leave Map) and team size labels (Just You, In Threes). They are menu
  text only and the bot does not act on them.

## Madium run and load crash (v4.67.0)

Evidence checked on the PC: Madium is a full executor (getgenv, writefile,
readfile, require, hookfunction, getconnections, queue_on_teleport, etc. in
`Madium/Tools/lsp/executorDocs.json`). Esteban opened `sidestrike soccer.luau`
at 08:17:21Z; `Workspace/SidestrikeWraith/assets` was created at 08:17:24Z
(WindUI CreateWindow ran) and `sidestrike-wraith-stats-3508967215.json` was
written at 08:17:55Z with default config and total 0. At 08:17Z main was
4.53.0 (4.54.0 landed 08:56Z, 4.55.0 at 09:12Z, 4.56.0 at 09:21Z).

Offline harness (`tools/offline_harness.lua` + `tools/run_harness.py`) runs
the real script in a mock Roblox sandbox with a fake 1v1 match:
- 4.53.0 loads and plays (moved 180/180 ticks, max stick 0.84).
- 4.66.0 failed at load: `attempt to index function with 'fire'` at
  `pushCmd.fire = ...` (added in 4.56.0) and then `attempt to index
  function with 'clock'` at `step.clock = ...` (added in 4.55.0). Luau does
  not allow fields on functions, so 4.55.0 to 4.66.0 crashed at load in any
  executor. Both are fixed in 4.67.0 (callable table pushCmd,
  state.stepClock).
- After the fix 4.67.0 loads, plays (moved 180/180, max stick 0.84), and
  re-hooks Controls.sample when it is replaced.
- Module paths match the dumps: ReplicatedStorage.SS2D.World and
  PlayerScripts.ClientState / NetBridge / Controls. NetBridge stores
  `sample = function() return Controls.sample() end`, so replacing
  Controls.sample works.
- Still unknown: why 4.53.0 did not play in Madium at 08:17Z. The new
  diagnostics (step error warn, Game state card, diag(), init notice,
  empty modules warn) will show the exact reason on the next run.

## Harness end to end auto play (v4.68.0)

The 4.67.0 harness only proved that the script loads and moves the car.
4.68.0 extends it to the whole auto play path in the mock sandbox:

- Attack: ball parked at x = +8 (opponent side), car at 0. The bot drives
  toward the ball on 60/60 ticks (sx > 0).
- Defend: ball parked at x = -8 (our side). The bot drives back on 60/60
  ticks (sx < 0).
- Auto Play off: `api.config.autoPlay = false` stops all input (0 moved
  ticks in 40). Turning it back on moves again (40/40).
- Goal phase: `ClientState.state.phase = "Goal"` stops all input (0 moved
  in 40); back to Play moves again (38/40).
- Auto Queue: with `session = nil`, `queue = nil` and `autoQueue = true`,
  the bot calls `ClientState.act("playPublic", { size, mode })` once.
- Hook: the game replacing `Controls.sample` is re-hooked by step; the
  hook returns jump and side flip once (second call in the same tick has
  them false).
- Stop: `api.stop()` gives `Controls.sample` back to the game's own
  function.

The mock World does not apply the bot input to the car, so aerial jumps
cannot be checked here; the 90 s match simulator (`tools/match_sim.py`)
covers aerials and the rest of the brain.

## Next big feature plan (v4.69.0)

Idea: **Aerial Lab** (measured aerial tuning, learns from each match).

- Why: Esteban said the bot does not know how to fly. The brain has an
  aerial state machine and the COACH line shows `aerials hits/attempts`,
  but the jump lead is a fixed value and the hit rate is not split by
  height or distance.
- What the game gives us (ActionPredict.lua): `aerial`, `fliphit`,
  `powershot` and `critical` events with points, plus the hit event the
  bot already reads. The bot already counts `aerials` and `aerialHits`
  per match.
- Plan: keep a small table in the stats file with aerial attempts and
  hits per height band (low < 4 m, mid 4 to 8 m, high > 8 m) and per jump
  lead bucket (0.20, 0.28, 0.36, 0.44 s). After each match, nudge the
  jump lead toward the bucket with the best hit rate (bandit style, small
  step, never below 0.2 s or above 0.5 s). Show a new STATS card `Aerial
  Lab` with hits / attempts per band, the best band and the current jump
  lead. Add a reset button.
- Offline check: match_sim can measure aerial hit rate before and after
  tuning (like the learning curve in docs/learning.md), and func_test can
  check the bandit update and the band table.
- Risk: the sim is a model, so the tuned lead must stay close to the
  measured physics value (Tuning.lua jump and gravity) and only move in
  small steps.

## Aerial Lab results (v4.70.0)

`python tools/match_sim.py --aerial-lab --matches 12` (AI Brain + height
jump lead, 12 matches per lead):

| jump lead offset | aerial tries | aerial hits | hit rate | goals for | goals against |
|---|---|---|---|---|---|
| -0.08 s | 2.33 | 2.25 | 96% | 4.75 | 0.75 |
| +0.00 s | 2.58 | 2.50 | 97% | 5.58 | 0.58 |
| +0.08 s | 3.33 | 2.75 | 82% | 4.67 | 0.83 |

The bandit picks `0.00 s` (smoothed score 0.76), which matches the
physics value in Tuning.lua: the height jump lead is already right, and
jumping earlier (+0.08 s) only adds tries and misses. The lab still
matters in real matches: if the game changes jump or gravity, or the
server adds lag, the bandit can move the lead by 0.08 s steps and the
card shows which height band is weak.

## Round 4.77.0 research review (deep search first)

Rule: every Captain message starts with a deep internet search and a
short review before designing. Sources read for this round:

- NicEastvillage/SideSwipe (RLBot script that plays Sideswipe on the
  YZ plane, Python): the game is 2D on a wall, so a 2D planner is the
  right model.
- Cronus Zen ZURN 3.5 (Rocket League script): kickoff routines (left /
  right / full kickoff) and simple timed inputs.
- tateware "AI Aim Assist vs Traditional Aimbot 2026": smoothing moves
  the aim along a curve instead of snapping; reaction times that cluster
  too tightly look robotic, so perturb them inside bounds.
- cherryhacks "Best Aimbot Settings 2026": smoothing / humanization in
  the 20 to 40 range reads as natural aim.
- Reddit "What I learned playing against Nexto": shadow defense, goal
  line defense, setting up aerials, better kickoffs.
- rlbot.org FAQ: Nexto is the reference 1v1 bot (ground control, low
  boost waste).
- upcomer "Rocket League Sideswipe beginner tips": fast aerial = jump
  and boost at the same time; feather boost (tap instead of hold) for
  longer air time and easier first touches.

### Ideas tested in match_sim (12 matches each, AI Brain + height lead)

| idea | W-D-L | goals for | goals against | aerial hit rate |
|---|---|---|---|---|
| current (hold boost, 0.12 s jump delay) | 12-0-0 | 5.58 | 0.58 | 97% |
| feather boost near the ball (dl < 3.2, closing >= 6) | 11-1-0 | 3.67 | 0.83 | 92% |
| feather boost only very close (dl < 1.8, closing >= 10) | 12-0-0 | 5.58 | 0.58 | 97% |
| fast aerial (boost right after jump) | 12-0-0 | 5.58 | 1.00 | 77% |

Result: feathering far from the ball loses goals and hit rate, and
feathering only very close changes nothing in the sim. Fast aerial
gives up goals against (1.00 vs 0.58) and drops the hit rate to 77%
because the car leaves the ground before it is lined up. The current
governor (closing speed cap 14 m/s, 0.12 s jump delay) stays.

### Idea shipped: stick smoothing in the humanizer

From the aim-assist article: a human thumb moves the stick along a
short curve, it does not snap from one side to the other. The humanizer
now limits how far the stick can move per tick (`stickStep`: 0.5 normal,
0.42 high, 0.6 low). A full reversal takes 2 ticks (about 0.07 s), so
the bot still reacts fast, but the stick path looks like a thumb and
not a keyboard. Off when Humanizer is off. Tests in func_test check the
first step, reaching the target, the smooth release and the level
scaling.

## Round 4.78.0 research review (deep search first)

Sources read for this round:

- Android Police "Rocket League Sideswipe starter's guide": the four
  kickoffs high ranked players use are Pancake (jump over the ball and
  tap boost), Fake (drive in with boost, turn back before contact),
  Brodoff (air roll flick at the center of the ball) and Slow (drive
  slowly, then cut off the opponent with a flip). "Mastering the kickoff
  is very important to retain control of the ball."
- Upcomer Sideswipe beginner tips: do not ball chase, rotate out after
  your play, do not take the ball from your teammate, and if you are in
  the back for the kickoff do not rush forward.
- ExitLag "Rocket League Sideswipe ranks and tips" (2026): the fastest
  climb comes from boost control, patient defense in 2v2 and clean
  flips off the wall.
- YouTube "How to take KICKOFFS like Grand Champions in 2026" and
  "Never Lose a Kickoff Again": the kickoff is a mix-up, not one move.
- Thesis "Transformer-Based Classifiers that Distinguish Human Aim from
  Smooth and Humanised Aimbot Trajectories" and the game-input-bypass
  README: humanised aim adds a longer reaction delay, distance gain,
  probabilistic overshoot and low-frequency drift. The bot already has
  reaction delay and stick smoothing (4.77.0); overshoot on a clamped
  stick does nothing, so it was skipped.

### Kickoff Lab results (v4.78.0)

`python tools/match_sim.py --kick-lab --matches 8` (AI Brain + height
jump lead, 8 matches per kickoff). A kickoff goal is the next goal
within 8 s after the kickoff:

| kickoff | kickoff goals for | kickoff goals against | rate | goals for | goals against |
|---|---|---|---|---|---|
| SIMPLE | 3.75 | 0.25 | 94% | 5.38 | 0.75 |
| FAKE | 4.38 | 0.12 | 97% | 6.12 | 1.38 |
| GOLD | 3.75 | 0.25 | 94% | 5.38 | 0.75 |
| PANCAKE | 1.25 | 2.50 | 33% | 2.12 | 3.25 |

The first touch is a bad metric: the FAKE kickoff lets the rival touch
the ball first on purpose and still scores more (6.12 goals for). The
next goal within 8 s is the metric that matches winning, so the Kickoff
Lab counts that. FAKE is the best kickoff (97%), GOLD and SIMPLE are
close (94%), and PANCAKE loses (33%), which matches the v4.10 kickoff
sweep. The bot picks the best of FAKE / GOLD 2 of every 3 kickoffs and
tries the other one on the third, so both keep getting data.

## Round 4.79.0 research review (deep search first)

Sources read for this round:

- 0xDI/game-input-bypass `humanizer.py`: five layers that make stick
  output look human: (1) reaction delay, when the input changes by more
  than a trigger the output stick is held for a uniform 80 to 150 ms;
  (2) exponential easing, a first-order low-pass with tau ~80 ms;
  (3) physiological tremor, an Ornstein-Uhlenbeck process at ~8 Hz with
  amplitude 0.006; (4) overshoot + correction, 8% for 35 ms on big
  snaps; (5) idle drift, the tremor keeps emitting when idle.
- rapidbot `crates/human/src/mouse.rs`: aiming is a sequence of
  ballistic submovements: nothing happens for a reaction time after the
  goal changes, then a stroke with a bell-shaped speed profile, then a
  short pause.
- Thesis "Transformer-Based Classifiers that Distinguish Human Aim from
  Smooth and Humanised Aimbot Trajectories": humanised aim adds a longer
  reaction delay, distance gain, probabilistic overshoot and
  low-frequency drift.
- Sideswipe guides (sideswipesoccer.wiki kickoffs, defense and saves;
  aoeah defense guide; exitlag 2026): win the second ball after the
  first touch, shadow defense without committing early, keep the car
  between the ball and your goal, collect boost on the way back.

### What was adopted

Reaction hold on big stick changes: when the stick target jumps by more
than 0.8 (a new direction, e.g. the ball bounces the other way), the
stick stays where it was for a random 80 to 150 ms (low 60 to 110 ms,
high 100 to 180 ms) before the smoothing starts. This is layer 1 of the
game-input-bypass humanizer and the reaction time in the rapidbot
mouse. The bot already had stick smoothing (4.77.0) and jump reaction
delay, so this closes the last gap in the stick path. Off when
Humanizer is off.

### What was skipped

- Exponential easing (tau 80 ms): at 30 Hz it moves 34% of the way per
  tick, so a full reversal takes ~0.2 s. The current smoothing (0.5 per
  tick, ~0.07 s) is faster and still curved, so it stays.
- Overshoot 8% for 35 ms: the stick is clamped to [-1, 1] and most
  targets are full deflection, so the amplified target is the same
  value. No visible effect.
- Idle drift: the bot keeps the stick at exactly 0 when idle on
  purpose (the zero stick test and the keeper wait), and a tiny drift
  would move the car during a wait. Skipped.
- Shadow defense speed matching: the bot already has SHADOW (moves to a
  point 6 m toward our goal from the predicted ball point) and KEEPER.

## Round 4.80.0 research review (deep search first)

Sources read for this round:

- Dignitas "How Shadow Defense Is The Ultimate Rocket League Defensive
  Skill": shadow defense means moving when the enemy moves and at the
  same speed, staying 2 to 3 car lengths away.
- Reddit "First Man & Second Man Roles: A 2v2 Guide": stay grounded and
  prepare to rotate back; challenge to relieve pressure or keep
  possession, not to chase.
- Medium "How Humanizer Works" and RawCheats "What is a Humanized
  Aimbot 2026": reaction time is not uniform, the delay distribution is
  shaped like real players (mostly fast, an odd slow one), reaction
  variance 15 to 25%.
- Android Police Sideswipe kickoff guide: the Slow kickoff (drive
  slowly, then cut off the opponent with a flip).

### Idea tested in match_sim (8 matches, AI Brain + height lead)

| kickoff | kickoff goals for | kickoff goals against | rate | goals for | goals against |
|---|---|---|---|---|---|
| SLOW (drive at 55% stick, flip at 2.6 m) | 0.00 | 1.12 | 0% | 0.88 | 2.00 |

Result: the Slow kickoff loses every kickoff against the sim rival (a
chaser that hits the ball at full speed) and drops goals for to 0.88.
The guide says it works against players who flip early, but the sim
cannot show that, so the bot does not pick it. The sim keeps the SLOW
row in `--kick-lab` as a reference.

### What shipped

- Reaction hold distribution: the humanizer hold is now right skewed
  like real players: base 80 to 111 ms (normal), and 15% of the time an
  extra 0 to 38 ms, never over 150 ms. Low 60 to 110 ms, high 100 to
  180 ms. Tests check the bounds and that the mean is below the middle.
- COACH line adds `|  kickoffs 3/4` when there are kickoff results.
- Copy Stats adds a `KICKOFFS` line.
- Shadow defense speed matching and 2v2 rotation: the bot already has
  SHADOW (moves to a point 6 m toward our goal from the predicted ball
  point) and SUPPORT (holds behind the ball when a mate is closer), and
  the sim does not model SHADOW, so nothing changed there.

## Round 4.81.0 research review (deep search first)

Sources read for this round:

- Sidestrike Soccer Wiki "Ball Control: Touch, Dribble & Shot Tips":
  angled touches keep possession, match the ball's speed before contact,
  time the jump before adding boost, keep a boost reserve after a missed
  challenge.
- Sidestrike Soccer Wiki "2v2: Rotation Guide": never both challenge the
  same ball; one attacks and the other covers; rotate back through a
  wide lane; slow possession when leading.
- Mogz "Every Single Mechanic in Rocket League Sideswipe in 2026":
  wave dash, super jump, turtle, wall catch, ceiling flick.
- gamebot.ai "Designing Fair Bot Behavior Without Predictable
  Patterns": controlled variance in reaction timings.

### What shipped

- Kickoff selector in Tune: Auto (the Kickoff Lab picker, default),
  FAKE, GOLD or SIMPLE. A forced kickoff is used on every kickoff and
  the Kickoff Lab card, the diag line and Copy Stats say
  `forced gold  ·  set Kickoff to Auto to use the best rate`.
- Tests: func_test checks the forced text and the Auto text; the
  harness forces Kickoff = GOLD and checks the action is GOLD KICKOFF.

### What was skipped

- Tempo control (slow when leading, press when trailing): tested in
  match_sim in v4.25 and scored less (3.58 vs 4.50 goals for).
- Wave dash, super jump, wall catch, ceiling flick: the bot has no
  offline model for them and the sim cannot measure them.
- Shadow speed matching: the sim does not model SHADOW.

## Round 4.82.0 research review (deep search first)

Sources read for this round:

- Vectree "How view-angle telemetry and mouse movement kinematics
  distinguish aimbots from human aim": naive humanizers add white noise
  (flat spectrum) or a sine wobble, and both look different from real
  tremor in the frequency domain.
- SigmaDrift (ckoi.dev): physiological tremor is damped during fast
  ballistic movement and returns to full amplitude during slow
  corrections and at rest.
- 0xDI/game-input-bypass humanizer.py: tremor as an Ornstein-Uhlenbeck
  process at about 8 Hz, amplitude 0.006 stick units.
- Sidestrike Soccer Wiki 1v1 guide and Vectree RL Sideswipe: kickoffs
  set the tone, defence is positional (sit slightly off the goal line,
  backflip saves and goal-line clears).

### What shipped

- Band-limited tremor: the humanizer tremor is now a smoothed noise
  (0.55 decay per tick, about 8 Hz at 30 Hz) instead of white noise,
  and the amplitude drops by half at full stick (proprioceptive
  damping). It still only applies while the stick is in use and decays
  to zero when idle. Tests check the mean step between samples (smooth,
  not white noise) and that the tremor is smaller at 0.8 stick than at
  0.2 stick.

### What was skipped

- Keeper off the goal line: the keeper already moves out for close
  shots (KEEPER block) and the sim sweep in v4.9 picked 7 m and 2.5 m
  as the best values.
- Kickoff first touch: the Kickoff Lab counts the next goal within 8 s
  because the FAKE kickoff lets the rival touch first on purpose.

## Round 4.83.0 research review (deep search first)

Sources read for this round:

- Vera "What If Your Inputs Could Vouch for You?": reaction time is not
  a number, it is a distribution, and its shape is the tell. Human
  reaction times fit an ex-Gaussian: a Gaussian part plus an exponential
  tail (mu, sigma, tau).
- Sidestrike Soccer Wiki "Kickoff Guide: Win the First Touch Every
  Match": assign roles (challenger, support, cover), use a short boost
  burst off the line, angle beats power, keep a third of boost for the
  second ball, recover toward your own half first.
- Sidestrike Soccer Wiki "Practice Guide": pick one focus per session,
  review one repeated mistake after each match, boost discipline first,
  jump timing before boost.

### What shipped

- Session kickoffs: the session summary (About "Last session", Copy
  Session and the session toast) adds `kickoffs 3/4` when the session
  has kickoff results. The kickoff win and loss blocks now also count
  `state.session.kickW` and `kickL`.
- Ex-Gaussian jump reaction: the jump reaction delay is now a normal
  part (-20 to +20 ms) plus an exponential tail with mean 30 ms, so
  most reactions are near the base and a few are slow, like real
  players. Tests check the mean, the tail cap and that the tail is rare.

### What was skipped

- Kickoff boost burst: Esteban's rule is no boost on the ground without
  a purpose and the boost governor only allows boost in AERIAL and
  KEEPER states, so a kickoff burst would fight the governor.
- Delayed challenge (Slow kickoff): tested in match_sim in v4.80.0 and
  lost every kickoff (0%).
- Angled deflection toward a flank: the game is 2D on a vertical plane,
  there is no flank to aim at.

## Round 4.84.0 research review (deep search first)

Sources read for this round:

- GINX "Best 2v2 kickoffs in Rocket League Sideswipe": there is nothing
  wrong with a classic kickoff; let the first man go and have the
  second man sit back until the ball is settled.
- TechRaptor "Rocket League Sideswipe Tips and Beginner's Guide":
  watch your partner. If they push forward, sit further back toward
  your own goal.
- Path of Botting "Movement & Positioning": the cursor glides to its
  target on a smooth curved path at a hand's speed, then clicks; it
  never snaps from point to point.
- Synthar changelog (v60): EMA smoothing is a real control with its
  own toggle and strength slider; movement paths each move their own
  way.
- Tribot "April 2026 Update: Acting Like a Human": mouse movement
  follows natural curves and spline paths instead of simple offsets.

### What was adopted

- The 2v2 support rule matches the GINX and TechRaptor advice: when
  the partner is closer to the ball, the bot already holds 4 units
  behind the ball toward its own goal at height 2.0 (SUPPORT). No
  change needed.
- Smooth stick movement (stickStep in v4.77.0, band-limited tremor in
  v4.82.0) already covers the Path of Botting, Synthar and Tribot
  notes about gliding, smoothing and curved paths. A spline path would
  add lag to a game where the stick is a direction, not a cursor.
- Session records now save the kickoff wins and losses, so the kickoff
  line that 4.83.0 added to the summary survives a reload and shows
  up in Recent sessions.
- The Kickoff Lab card and the Tune Kickoff dropdown now refresh
  during play, and the dropdown hint shows the current auto pick.

### What was skipped

- Sitting further back in SUPPORT (larger than 4 units): the current
  hold is already behind the ball and match_sim shows the 2v2 brain
  wins 8-2; moving it back would leave the second ball unclaimed.
- Cursor spline paths and click settle timers: this bot drives a
  virtual stick, not a mouse; there is no click to settle.
- EMA strength slider: the stick step is already tied to the Humanizer
  level (normal 0.5, high 0.42, low 0.6) and a second slider would
  only duplicate the Legit Level dropdown.

## Round 4.85.0 research review (deep search first)

Sources read for this round:

- Sidestrike Soccer Wiki "Boost Guide: Timing, Recovery & Aerial
  Tips": treat boost like currency. Chasing, recovering, shooting and
  aerials each have their own rhythm. Track your reserve: below about
  a third of the tank your next job is positioning, not aggression.
  Keep at least one-third boost after every challenge. Jump first,
  boost second. Wasted boost on lost challenges concedes more goals
  than saving it.
- Sideswipe Soccer "Defense and Saves" (Nov 2026): shadow the ball
  without committing early. When not to dive: you have zero boost and
  would arrive as a slow rolling obstacle; a teammate is already
  challenging; the ball is rolling to a soft save spot. Throttle
  restraint: rolling blocks stay controllable, full-boost panic pops
  soft rebounds. Clears: high and toward a corner, away from the
  center corridor.
- Sideswipe Soccer "Boost Economy & Aerials" (Nov 2026): short
  pulses, planned top-ups and intentional saves for the next contest.
  Jump to leave the ground, then feather boost to match ball height.
- Sideswipe Soccer "Kickoffs" (Nov 2026): pulse to close distance,
  coast the last car length so you can steer into the touch, keep
  reserve for the second challenge.

### What was adopted

- Boost Lab: the bot now records the boost left on every touch (the
  same 30 fuel reserve the boost governor already uses). Stats shows
  touches, kept 30% or more, and empty (10 or less) with a hint that
  follows the one-third rule. Copy Stats and Diag include it.
- Coach tip: two or more empty arrivals in a match now gives the tip
  "you arrived empty, keep 30% boost for the run back", straight from
  the Boost Guide's track-your-reserve rule.
- The existing rules already match the guides: boostReserve is 30
  fuel (30%) and 10 near the ball, the aerial state machine jumps
  before boosting, the keeper stops boosting inside 3.5 units, and
  the attack boost turns off inside 1.5 units of the ball (the coast
  step of the kickoff guide).

### What was skipped

- No-dive when out of boost: the bot already shadows when the rival
  reaches the ball first and the keeper never dives with zero boost;
  adding a boost check to the chase would make it give up winnable
  ground balls in match_sim.
- Soft-save throttle rule: the keeper already stops boosting inside
  3.5 units, and match_sim has no rebound model to measure it.
- Pad routes: pad positions are not in the world snapshot the bot
  reads, and the arena skin changes the layout.
- Kickoff pulse timing change: the bot already boosts only while
  more than 1.5 units from the ball and the Kickoff Lab shows FAKE
  and GOLD at 94-97% in match_sim, so there is nothing to fix.

## Round 4.86.0 research review (deep search first)

Sources read for this round:

- Sidestrike Soccer Wiki "Passing: Tips, Drills & Team Play": pass
  across open space, not at opponents. A space pass goes to a
  teammate ahead of the ball with an open lane. No lane means a safe
  clear, not a forced pass. Rotation first: recover behind the play
  after the pass. 2v2 and 3v3 reward passing far more than 1v1.
  Review every match: repeated missed passing options are the fastest
  thing to fix.
- NK Games Web "Rocket League Sideswipe Mobile game Guide 2026":
  stay goal-side whenever you can, between the ball and your net.
  Small boosts matter more than people think: a short, controlled
  burst often beats a long boost. An empty tank turns you into a slow
  defender with limited jumps.
- 148apps "Rocket League Sideswipe Duos Guide": be where the ball is
  going to be instead of always trying to go where it is; pass to
  your partner.
- ExitLag "Rocket League Sideswipe: Ranks, Tips" (Apr 2026): the
  fastest climb comes from boost control, patient defense in 2v2 and
  clean flips off the wall.

### Idea tested in match_sim (24 matches per config, team pass)

A team pass rule: when the teammate is ahead of the ball toward the
opponent goal with a clear lane (no rival within 2.5 of the ball to
mate line), aim at the teammate lead (0.25 s) instead of the goal.

| config | team pass | W-D-L | goals for | goals against |
|---|---|---|---|---|
| 2v2 safe | off | 18-2-4 | 4.42 | 2.08 |
| 2v2 safe | on | 17-2-5 | 4.04 | 1.75 |
| 2v2 brain | off | 20-3-1 | 4.79 | 1.58 |
| 2v2 brain | on | 20-1-3 | 3.88 | 1.75 |

Passing cut goals for by 0.9 in the brain config and gave up more, so
the bot does not pass on purpose. The option stays in the sim behind
`match_sim.py --pass-lab` for future tests.

### What was adopted

- Session assists: the results screen assists now count in the
  session (summary, Copy Session, About "Last session", saved record)
  and in the COACH line, so 2v2 and 3v3 team play shows up in the
  stats even without a pass rule.
- The rest of the guides match what the bot already does: goal-side
  positioning (keeper and SUPPORT), short boost bursts (boost
  governor and reserve), ball prediction (path search) and wall
  flips (WALL PINCH, BACKBOARD).

### What was skipped

- Team pass in the bot: the sim result above (worse goals for and
  against with the brain config).
- Back pass and cross pass: both need a 2D lateral axis or a
  deliberate pass back toward the own goal; the sim shows passing
  loses value, and a back pass into a 2v2 counter would feed the
  rival.
- Short burst cap (limit boost to pulses of 0.3 s): the governor
  already spends a token bucket of 30 tokens at 40/s (0.75 s) and
  stops below 30 fuel; a shorter pulse would slow every chase.
- Wall flip changes: the bot already has WALL PINCH and BACKBOARD
  plans in the shot catalog.

## Round 4.87.0 research review (deep search first)

Note: the daily web search limit was reached during this round, so
the pages below were the ones already fetched plus search snippets.
The ranked guide page itself could not be opened.

Sources read for this round:

- Sidestrike Soccer Skills (sidestrike-soccer.wiki/skills): skills
  are tools for space, possession and finishing. Short boost bursts
  are the safer habit; holding boost continuously takes fuel away
  from the final approach or the recovery after a miss. "The landing
  is part of the skill. Try to finish with the wheels on the ground
  and the vehicle aligned with the next play."
- Sidestrike Soccer Mechanics (sidestrike-soccer.wiki/mechanics):
  ball control starts before contact (angle, speed, contact point).
  Approach slowly and keep the ball close. Dribbling uses short
  movements and brief boost bursts. Tackling approaches from the
  side and recovers at once. Goalkeeping holds a useful position
  before chasing.
- Search snippet, Sideswipe Soccer Ranked guide: covers playlist
  choice, tilt stop-losses, party roles and lasting climb habits.
- Search snippet, GINX "How to dribble in Rocket League Sideswipe":
  dribbling keeps the ball on the hood of the car.
- Search snippet, Rocket Boost (Sideswipe wiki): there are no boost
  pads in Sideswipe; boost regenerates while the bottom of the car
  touches the ground.

### What was adopted

- Tilt Guard (off by default): after 3 losses in a row, Auto Queue
  pauses for 10 minutes and shows a TILT GUARD toast. This is the
  tilt stop-loss habit from the ranked guide, and it extends the
  existing BAD RUN rule (aggro down after 4 losses) with a real
  break. A win or turning the toggle off resumes the queue at once.
- Aerial landings: the Aerial Lab now counts each aerial landing and
  whether the car landed with the wheels down, from the Skills guide
  line that the landing is part of the skill.
- The rest of the guides match the bot: boost regenerates on the
  ground (boostTokens regen and the 30% reserve), short boost bursts
  (the token bucket stops long burns), slow approach near the ball
  (steerBehind and the 1.5 unit coast).

### What was skipped

- Feather boost in the air (pulsing boost every few ticks): the boost
  governor already stops the burn when the car is faster than 22 m/s
  along the boost and stops under 30 fuel; match_sim has no fuel
  pulse model to measure a pulse change.
- Dribble on the hood: the game is a 2D side view and the bot has no
  dribble input (the ball rolls off the hood in one tick); DRIBBLE
  FLICK is the closest shot and already exists.
- Slow approach everywhere: the chase already coasts inside 1.5
  units and the keeper stops boosting inside 3.5 units; lowering
  chase speed everywhere would lose races in match_sim.
- Tackle from the side: the bot does not tackle rivals, it only
  bumps by accident (the bump counter); adding a tackle plan needs a
  car to car collision model the sim does not have.

## Round 4.88.0 research review

No new web search was made this round: the daily web search limit of
the organization was reached on 2026-12-29 and returns on 2026-12-30
at 00:00 UTC. This round uses the sources already collected in
docs/research.md and makes no new claims.

What was adopted (all from notes already in this file):

- Tilt pause status: the Live card shows `TILT PAUSE 9:30` while
  Tilt Guard holds the queue (ranked guide tilt stop-loss note,
  4.87.0), so the user sees why Auto Queue is waiting.
- Recent sessions assists: the session record keeps assists since
  4.86.0; the Recent sessions list now shows them like kickoffs.
- Copy Stats AERIALS line: the Aerial Lab (bands, best lead and the
  4.87.0 landings) was missing from Copy Stats while the Kickoff and
  Boost labs were there.
- Toggles setup line: the Setup card lists Kickoff and Tilt Guard so
  the two queue affecting choices are visible at a glance.

What was skipped:

- Any new movement or kickoff rule: the 4.86.0 and 4.87.0 notes
  already cover the tested options (team pass lost in match_sim,
  feather boost and slow approach have no model, kickoff pulse is
  already at the coast step).
- New mechanics from memory without a source: the crew rule is to
  research first; with the search limit reached, the round stays on
  stats and UI work that follows from existing notes.

## Round 4.89.0 research review

No new web search was made this round either: the daily web search
limit returns on 2026-12-30 at 00:00 UTC. The round uses the notes
already in this file and makes no new claims.

What was adopted (from notes already in this file):

- Coach tip function: the match tip chain was inline code that no
  test could reach. It is now Stats.coachTip(m, kdK), a pure function
  with one test per tip, so the order (out of position, aerials,
  stalls, shots, touches, boost, empty arrivals, landings, bumps,
  kickoffs, goals) can not change by accident.
- Landing tip: from the 4.87.0 Skills note ("the landing is part of
  the skill, try to finish with the wheels on the ground"), a match
  with 2 or more aerial landings and less than half on the wheels
  now gets the tip "land on your wheels, flip back after the hit".
- Coach landings: the per match landing count (state.match.land and
  down, set in the same place as the 4.87.0 Aerial Lab landing) is
  shown in the COACH line as "landings 4/5 down".
- Tilt Guard timer notice: when the 10 minute pause from 4.87.0 ends
  by itself, manageQueue clears the pause and shows "TILT GUARD
  queue resumed"; turning the toggle off still resumes at once.

What was skipped:

- New movement, kickoff or boost rules: all the candidate changes in
  the 4.85.0 to 4.87.0 notes were either tested and lost in
  match_sim (team pass) or have no model to measure (feather boost,
  slow approach, side tackle).
- Resume Queue button: turning the Tilt Guard toggle off already
  resumes at once and the timer resumes by itself, so a third way to
  clear the pause would be redundant.

## Round 4.90.0 research review

No new web search was made this round: the daily web search limit
returns on 2026-12-30 at 00:00 UTC. The round uses the notes already
in this file and makes no new claims.

What was adopted (from notes already in this file):

- Session landings: the 4.87.0 Skills note says the landing is part
  of the skill ("try to finish with the wheels on the ground"). The
  per match landing count from 4.89.0 is now also counted per
  session and saved in the session record, so the end of session
  line, Copy Session and About show `landings 4/5`.
- Tilt pauses counted: the 4.87.0 ranked guide tilt stop-loss note
  is the base for Tilt Guard; every pause now adds one to the
  session and the record, shown as `tilts 1` in the session lines.
- Copy Stats TILT line: the guard state, loss run, pause time left
  and session tilts were only in the panel and diag; Copy Stats now
  has a TILT line from Stats.tiltCopy (pure function with tests).
- Coach loss run tip: the same ranked guide note says to stop after
  a losing run, so after 3 losses in a row the Coach tip is "3
  losses in a row, take a short break" before the other tips.
- Aerial Lab landing hint: with 4 or more landings and less than
  half on the wheels the Aerial Lab card adds "you land upside down
  a lot, flip back after the hit".

What was skipped:

- New movement, kickoff or boost rules: all the candidate changes in
  the 4.85.0 to 4.87.0 notes were either tested and lost in
  match_sim (team pass) or have no model to measure (feather boost,
  slow approach, side tackle).
- Resume Queue button: still redundant with the toggle and the timer.

## Round 4.91.0 research review

No new web search was made this round: the daily web search limit
returns on 2026-12-30 at 00:00 UTC. The round uses the notes already
in this file and makes no new claims.

What was adopted (from notes already in this file):

- Kickoff Lab hint: the 4.78.0 kickoff guide notes and the coach
  kickoff tip ("try another kickoff, you lose the kickoff often")
  now also show in the Kickoff Lab card: with 6 or more kickoffs
  and less than half won the card adds "you lose the kickoff a lot,
  try another kickoff". This matches the hints the Aerial Lab and
  the Boost Lab already have.
- Tilt Guard live note: the 4.87.0 ranked guide tilt stop-loss note
  is the base for Tilt Guard; the Toggles row now shows the live
  state (paused time left, losses in a row, or off) from the pure
  function Stats.tiltDesc, updated by UI.setTilt when it changes.
- New Session button: the session record work from 4.83.0 to 4.90.0
  (kickoffs, assists, landings, tilts) is now saved through one
  function, Stats.saveSession, used by Unload and by the new New
  Session button in About. The button saves the session to the list
  and starts a fresh one without unloading the script.
- Daily tilts: the daily record from the 4.39.0 day streak note now
  counts Tilt Guard pauses (daily t) and the Daily line on Home adds
  "Tilts 1" through Stats.dailyText.

What was skipped:

- New movement, kickoff or boost rules: all the candidate changes in
  the 4.85.0 to 4.87.0 notes were either tested and lost in
  match_sim (team pass) or have no model to measure (feather boost,
  slow approach, side tackle).
- Resume Queue button: still redundant with the toggle and the timer.

## Round 4.92.0 research review

No new web search was made this round: the daily web search limit
returns on 2026-12-30 at 00:00 UTC. The round uses the notes already
in this file and makes no new claims.

What was adopted (from notes already in this file):

- Home Session card: the session record now counts kickoffs,
  assists, landings and tilts (4.83.0 to 4.90.0) but the live panel
  only showed saved sessions in About. The Home tab has a Session
  card with the live counters (W/L, goals, saves, stalls, landings,
  tilts, minutes) from the pure function Stats.sessionLive, updated
  by UI.setSession when the text changes (same pattern as the Tilt
  Guard live note from 4.91.0).
- Copy Stats session and daily lines: Copy Stats adds a SESSION line
  (Stats.sessionLive) and a DAILY line (Stats.dailyText plus the day
  streak from 4.39.0), so a copied stats dump shows the current
  session and today at a glance.
- Diag session line: Copy Diag adds "session live ..." so a live
  check shows the session counters without the panel. The harness
  TILT phase checks it after 3 fake losses (W 0 L 3).
- New Session resets the Auto Queue limit: the Auto Queue Limit from
  4.41.0 counts matches per session (state.sessionMatches); New
  Session now clears it and queueLimitHit so the new session starts
  with a fresh queue limit.

What was skipped:

- New movement, kickoff or boost rules: all the candidate changes in
  the 4.85.0 to 4.87.0 notes were either tested and lost in
  match_sim (team pass) or have no model to measure (feather boost,
  slow approach, side tackle).
- Resume Queue button: still redundant with the toggle and the timer.

## Round 4.93.0 research review

No new web search was made this round: the daily web search limit
returns on 2026-12-30 at 00:00 UTC. The round uses the notes already
in this file and makes no new claims.

What was adopted (from notes already in this file):

- New Session also clears Stats.sessionW and Stats.sessionL: the
  ALL line in the stats summary keeps a session W/L ("S 3W 2L" from
  the 4.41.0 summary note); after New Session those two counters
  still showed the old session. They now reset with the rest.
- Last warmup on Train: Stats.data.lastWarmup was saved since the
  warmup work but only shown while the warmup was running in the
  same session. Stats.warmupLastText now feeds the Train warmup card
  after a reload, so the last WARMUP DONE line is still visible.
- Setup and warmup in Copy Diag: Copy Diag adds a "setup" line from
  the pure function Stats.setupLine (profile, rank preset, brain,
  humanizer, kickoff, auto queue, ground only, defense only) and a
  "warmup" line from Stats.warmupLastText, so a copied diag shows
  the current settings and last warmup for live checks.
- Setup line in Toggles adds Auto Queue: the Current Setup card
  shows Kickoff, Tilt Guard and now Auto Queue (the main queue
  toggle) so the summary matches the queue choices.

What was skipped:

- New movement, kickoff or boost rules: all the candidate changes in
  the 4.85.0 to 4.87.0 notes were either tested and lost in
  match_sim (team pass) or have no model to measure (feather boost,
  slow approach, side tackle).
- Resume Queue button: still redundant with the toggle and the timer.

## Round 4.94.0 research review

No new web search was made this round: the daily web search limit
returns on 2026-12-30 at 00:00 UTC. The round uses the notes already
in this file and makes no new claims.

What was adopted (from notes already in this file):

- Learning card values: docs/learning.md says the bandit value of an
  action is (s + 0.5) / (n + 1) with a small prior. The Stats
  Learning card only showed how many cells were seen; Learn.avgs and
  Learn.summary now add the average value of ground and aerial
  ("ground 58%  aerial 51%"), so the user sees what the bot has
  learned so far. Copy Stats adds a LEARNING line and Copy Diag adds
  a "learning" line with the same summary.
- Week report tilts: the daily record counts Tilt Guard pauses since
  4.91.0; the day record (Stats.data.days) now counts them too
  (dd.t) and the week report line adds "  T 2" when that day had
  tilt pauses.

What was skipped:

- New movement, kickoff or boost rules: all the candidate changes in
  the 4.85.0 to 4.87.0 notes were either tested and lost in
  match_sim (team pass) or have no model to measure (feather boost,
  slow approach, side tackle).
- Resume Queue button: still redundant with the toggle and the timer.

## Round 4.95.0 research review

No new web search was made this round: the daily web search limit
returns on 2026-12-30 at 00:00 UTC. The round uses the notes already
in this file and makes no new claims.

What was adopted (from notes already in this file):

- Tilt pause in the Queue status card: the Live card shows the Tilt
  Guard countdown since 4.88.0, but the Queue tab still said "Not in
  queue" while the guard held the queue. Stats.queueTilt appends
  "TILT PAUSE 9:30" to the Queue status text while paused.
- Auto Queue Limit in the Queue status card: the Auto Queue Limit
  from 4.41.0 counts matches per session (state.sessionMatches); the
  Queue status text now adds "AUTO QUEUE 3/5" when a limit is set
  and Auto Queue is on (Stats.autoQueueText).
- Mini HUD tilt countdown: while Tilt Guard holds the queue, the
  mini HUD shows the time left in place of the W/L text and "TILT"
  in place of the win streak (Stats.tiltClock), so the pause is
  visible with the panel hidden. updateStats stores the W/L text and
  skips the labels while paused.
- Copy Diag auto queue line: Copy Diag adds "auto queue on/off
  matches N limit M" so a copied diag shows the queue limit count.

What was skipped:

- New movement, kickoff or boost rules: all the candidate changes in
  the 4.85.0 to 4.87.0 notes were either tested and lost in
  match_sim (team pass) or have no model to measure (feather boost,
  slow approach, side tackle).
- Resume Queue button: still redundant with the toggle and the timer.

## Round 4.96.0 research review

No new web search was made this round: the daily web search limit
returns on 2026-12-30 at 00:00 UTC. The round uses the notes already
in this file and makes no new claims.

What was adopted (from notes already in this file):

- Home Session card kickoffs and assists: the session record counts
  kickoffs (4.83.0) and assists (4.86.0) and the saved session lines
  in About show them, but the live Session card from 4.92.0 did not.
  Stats.sessionLive now adds "kickoffs 4/6" and "assists 1" when the
  session has them, so the Home Session card, the Copy Stats SESSION
  line and the Copy Diag "session live" line match the saved record.
- Copy Stats setup and warmup lines: Copy Diag has a "setup" line
  from Stats.setupLine and a "warmup" line from Stats.warmupLastText
  since 4.93.0; Copy Stats now adds SETUP and WARMUP lines too, so a
  copied stats dump shows the current choices and last warmup.
- Auto Queue done in Queue status: the Auto Queue Limit from 4.41.0
  stops queueing after N matches and shows a toast (4.41.0), but the
  Queue status card still read "AUTO QUEUE 5/5" like it was waiting.
  Stats.autoQueueText takes a done flag and adds "  ·  DONE" when the
  limit was reached (state.queueLimitHit).
- Current Setup card Ground Only and Defense Only: Stats.setupLine
  (4.93.0) already lists groundOnly and defenseOnly; the Toggles
  Current Setup card now lists them too, so the card covers all the
  main choices.
- Copy Diag last match line: Copy Last Match (4.44.0) and
  Stats.lastMatchText show the last match in the panel only; Copy
  Diag now adds "last match ..." so a live check shows it without the
  panel.

What was skipped:

- New movement, kickoff or boost rules: all the candidate changes in
  the 4.85.0 to 4.87.0 notes were either tested and lost in
  match_sim (team pass) or have no model to measure (feather boost,
  slow approach, side tackle).
- Resume Queue button: still redundant with the toggle and the timer.

## Round 4.97.0 research review

No new web search was made this round: the daily web search limit
returns on 2026-12-30 at 00:00 UTC. The round uses the notes already
in this file and makes no new claims.

What was adopted (from notes already in this file):

- All-time tilt pauses: the Tilt Guard notes (4.87.0 to 4.95.0) count
  pauses per session, per day and per week, but there was no total.
  Every pause now adds to Stats.data.tilts; Stats.tiltCopy takes an
  optional 5th total and adds "  ·  total 5" to the Copy Stats TILT
  line, Copy Diag "tilt guard" adds "total N" and Reset Stats clears
  it.
- Copy Setup button: the setup line from 4.93.0 (Stats.setupLine) is
  now copied with one click from Toggles (Copy Setup, toast SETUP
  COPIED), so a user can share the current choices without opening
  About.
- Session card MVPs: the session record counts MVPs (saveSession,
  sessionSummary) and the Home Session card from 4.92.0 now shows
  "mvps 1" when the session has one (Stats.sessionLive).
- Coach line in Copy Stats and Copy Diag: the Coach report from 4.89.0
  is shown in the panel and printed, but a copied dump had no Coach
  text. The step saves the last Coach text in state.lastCoachTxt;
  Copy Stats adds a COACH line and Copy Diag adds "coach  ..." with
  the two lines joined by "  |  ".
- Week report header tilts: the week report from 4.94.0 counted tilts
  per day (T N); the header now adds "  ·  T 2" with the 7 day total.

What was skipped:

- New movement, kickoff or boost rules: all the candidate changes in
  the 4.85.0 to 4.87.0 notes were either tested and lost in
  match_sim (team pass) or have no model to measure (feather boost,
  slow approach, side tackle).
- Resume Queue button: still redundant with the toggle and the timer.

## Round 4.98.0 research review

No new web search was made this round: the daily web search limit
returns on 2026-12-30 at 00:00 UTC. The round uses the notes already
in this file and makes no new claims.

What was adopted (from notes already in this file):

- Match history opens newest first: the match history note from 4.44.0
  says the card shows the last 6 matches. The panel open call passed
  Stats.data.matches (oldest first) straight to renderMatches, so the
  first paint showed the 6 oldest of the 20 saved matches. The new pure
  function Stats.recentMatches(list, n) builds the newest-first list
  and both the open call and Stats.summary use it.
- Assists in match history and last match: assists are counted since
  4.86.0 in Coach and sessions, but match records did not save them.
  The record now stores a = assists; the Match history line adds " A1"
  and Stats.lastMatchText adds "  A1" when the match had assists.
- Tilt Guard note shows all-time pauses: the total from 4.97.0
  (Stats.data.tilts) now shows in the Toggles note through
  Stats.tiltDesc (4th arg, " Pauses so far: N."), updated by the step.
- Session card best chain: the session record keeps bestChain and the
  saved session text shows "best chain x2"; the Home Session card from
  4.92.0 now shows it too (Stats.sessionLive).
- Copy Diag last session line: Copy Diag from 4.93.0 shows the live
  session and last match; it now adds "last session ..." from
  sessionCopyText when a session was saved (4.91.0).

What was skipped:

- New movement, kickoff or boost rules: all the candidate changes in
  the 4.85.0 to 4.87.0 notes were either tested and lost in
  match_sim (team pass) or have no model to measure (feather boost,
  slow approach, side tackle).
- Resume Queue button: still redundant with the toggle and the timer.

## Round 4.99.0 research review

No new web search was made this round: the daily web search limit
returns on 2026-12-30 at 00:00 UTC. The round uses the notes already
in this file and makes no new claims.

What was adopted (from notes already in this file):

- Reaction line in Copy Stats and Copy Diag: the Reaction time card
  (reaction log note from 4.44.0) built its text inline in UI.setReact.
  The pure function Stats.reactText now builds the text (UI.setReact
  uses it), Copy Stats adds a REACTION line and Copy Diag adds
  "reaction ..." when reaction times were logged.
- Reset Shot Stats button: the Shot Trainer notes (4.71.0 to 4.80.0)
  save hits, attempts and best per shot (Stats.data.shots); there was
  no way to clear them. Train adds a Reset Shot Stats button that
  clears Stats.data.shots, resets the streak and refreshes the shot
  card, hit rate bar and Shot list.
- Tilt Guard note total when off: the total pauses from 4.97.0 and the
  Toggles note from 4.98.0 now show "Pauses so far: N." also when the
  toggle is off, so turning the guard off still shows how often it
  paused.
- Match line and history in Copy Stats and Copy Diag: the Match
  history line format lived inline in renderMatches. The pure function
  Stats.matchLine formats one match (renderMatches uses it); Copy
  Stats adds a HISTORY line with the last 6 matches (newest first via
  Stats.recentMatches from 4.98.0) and Copy Diag adds "history ...".

What was skipped:

- New movement, kickoff or boost rules: all the candidate changes in
  the 4.85.0 to 4.87.0 notes were either tested and lost in
  match_sim (team pass) or have no model to measure (feather boost,
  slow approach, side tackle).
- Resume Queue button: still redundant with the toggle and the timer.

## Round 5.0.0 research review (design pass)

No new web search was made this round: the daily web search limit
returns on 2026-12-30 at 00:00 UTC. The round uses the notes already
in this file and the Captain design skills.

What was adopted:

- Library: WindUI stays. docs/ui.md compared the main Roblox UI
  libraries in December 2026 (WindUI, Obsidian, Fluent, LinoriaLib,
  Rayfield) and picked WindUI as the active MIT modern sidebar library;
  a new library check needs web search, which is still limited.
- Design skills read from ~/.capy/drive/captain-pepe/skills:
  anti-slop-ui (direction first, contrast, every state real, no
  template default), impeccable (precision, verify the rendered
  surface), frontend-design (distinct identity grounded in the
  subject), better-colors (one accent ramp, measured contrast),
  better-layout (group with space, align to shared edges),
  better-typography (few sizes, hierarchy by weight and size),
  ui-ux-pro-max and ui-design-principles.
- Direction: midnight indigo glass for a fast neon car soccer bot.
  Deep indigo plates (#0A0E1A, #131A2E) with blue-violet accents
  (#4D9FFF to #8B6CFF), warm orange only for destructive actions
  (#FF7A3D). No cream background, no pill spam, no fake data.
- WindUI theme: the Wraith theme colors updated to the new palette and
  the accent list updated (Blue #4D9FFF, Orange #FF7A3D, Green #2BD576,
  Purple #B06CFF).
- Renders: indigo gradient background with soft violet and blue aurora,
  gradient brand tile and active tab pill, accent tick and letter
  spaced section labels, card top highlights, gradient toggles, sliders
  and progress bars, glass mini HUD.
- Cleanup: Win rate and Hit rate progress bars no longer repeat the
  percent in the title (the bar already shows the percent).

What was skipped:

- Switching to another UI library: WindUI is the active modern MIT
  library already integrated and tested; a different library needs a
  fresh web search (limit returns 2026-12-30 00:00 UTC) and a full
  remount.
- New movement, kickoff or boost rules: same reason as 4.98.0.

## 5.1.0: autonomous agent (no LLM)

- Web search: still blocked by the daily org limit (returns 2026-12-30
  00:00 UTC). No new web search; the round uses the notes already in
  docs/learning.md (online bandit) and docs/agent.md.
- Design: a small observe / decide / act / learn loop inside the bot
  loop, off by default. Observe reads ping, jitter, loss run, win streak,
  recent form and the weakest shot. Decide maps the situation to a short
  action list and picks with a bandit. Act changes settings or holds the
  queue. Learn credits the pending decision with the next match result.
- Learning rule: value = (s + 0.5) / (n + 1), same Laplace smoothing idea
  as the online bandit in docs/learning.md: starts at 0.5, one win gives
  0.75, one loss gives 0.25. Reward: win 1, draw 0.5, loss 0. Exploit the
  best value, explore a random action when roll < 0.25.
- Contexts and actions: ping -> hold / keep; tilt -> tilt_on / safe /
  keep; weak -> train_shot / keep; slump -> safe / defense / keep; hot ->
  aggro / auto_on / keep; steady -> keep. The first action is the default
  when memory is empty.
- Timing: tick every 2 s, decide on context change or every 45 s, hold
  queue 2:00, Tilt Guard pause 10:00 once per loss run.
- Why no LLM: the script runs inside the game client with no network or
  API keys; a table-driven bandit is small, fast and testable offline.
- What was skipped: live tuning of thresholds (needs a live test);
  new web search for bandit papers (daily limit); an agent phase in the
  match simulator (agent defaults off, pure functions cover the logic).

## Round 5.2.0 research pass (web, 2026-12-29)

Fresh web pass. The daily search answered this time. The wiki guide
pages still return only the navigation menu when fetched, so guide
details below come from the wiki hub descriptions and the search
snippets, not from the guide bodies.

Sources read:

- Bloxdex updates page (bloxdex.gg/games/sidestrike-soccer/updates):
  latest version published Dec 29, 2026 (17 hours before the fetch),
  3 versions in the last 7 days, title changed to "[🥳] Sidestrike
  Soccer" Dec 26 after "[⌛] Sidestrike Soccer", event "NEW SEASON"
  announced Dec 26.
- Bloxdex game page (search snapshot, same day): 2,860 to 4,142
  playing now, 84% liked, 52.1M visits; "NEW SEASON" listed under
  coming events with "Starts in 4d 17h", so it was not live yet.
- Bloxstatus update log (bloxstatus.com/games/sideswipe-soccer/updates):
  37 recorded updates since Nov 9, 2026; last logged publish Dec 26,
  2026 13:37 UTC; average gap 1.3 days, median 19 hours; Roblox does
  not post patch notes there, so the game itself and the developer
  group carry the notes.
- Sideswipe Soccer wiki hub and guide pages
  (sideswipesoccer.wiki/guides plus kickoffs, speed-goals, flip-resets,
  boost-and-aerials, defense-and-saves, ranked, controls, minigames,
  car customization, how-to-score): pages fetched returned navigation
  only; hub lists the guides and mentions the "Beginner Mistakes" page
  (ball chasing, bad kickoffs, early Ranked, cosmetics FOMO, script
  temptation) and a car tier list.
- Search snippets: bloxnew guide (flip reset = all four wheels touch
  the ball or a surface in the air, gives another dodge; about 38% of
  players have earned the First Flip Reset badge; casual and ranked
  1v1/2v2/3v3; rotate and keep a boost reserve), Reddit r/RLSideSwipe
  beginner guide (more car friction than Rocket League, air resistance;
  a flip reset lands on any surface including the ball and refills
  about 25% boost; the car flashes white), Roblox page (still titled
  "[UPD] Sidestrike Soccer", description unchanged).

What is new since the 5.0.0 notes:

- A new game version on Dec 29, 2026 (no public patch notes; the
  update log only records publish times). The New Year update on
  Dec 26 stays the last named event and the presentation refresh note
  at the top of this file still stands.
- "NEW SEASON" is scheduled, not live: bloxdex showed it starting in
  about 4 days 17 hours from the Dec 29 snapshot (early January 2027).
  The bot needs no change for it; the season pass tier and rewards
  already read from profile.season and profile.rewards.
- Update pace: the game ships most days (37 publishes since Nov 9,
  median gap 19 hours). Nothing in the Dec 26 or Dec 29 publish logs
  names a mechanics change.

What matches the bot (no change needed):

- Kickoff drills, boost meter budget (keep about a third after a
  touch), flip reset as a dodge refill and "keep boost for the run
  back" are already in the Kick Lab, Boost Lab, Aerial Lab, support
  rotation and boost governor.
- Speed goal badges (Rocket Shot 60 km/h, Thunderbolt 80 km/h, Sound
  Barrier 95 km/h) were listed as untraceable at the top of this file;
  the goal toast already reads the goal speed from the game's "goal"
  fx event (goalSpeedText, speed in m/s times 3.6), so they can be
  tracked now (proposal 3 below).
- Roll, optional jump, replays, 3v3 ranked keys "3" and Faster Stalls
  are already handled from the Nov 30 update.

### Proposal 1: top ball speed in Coach and match history

The "hit" fx handler already saves two numbers per match: topHit
(approach speed, shown in Coach as "top N m/s") and topBall (ball
speed, saved in state.match.topBall at line 3474). topBall is never
shown or stored.

- hitText (line 2254): add "  |  ball top N m/s" when
  (m.topBall or 0) >= 8, rounded with math.floor(v + 0.5). Coach line
  (line 6396) already calls hitText, so one change covers it.
- Match history: Stats.matchExtra (line 6231) adds
  tb = math.floor((state.match.topBall or 0) + 0.5). Stats.record
  (match entry, line 2922) stores tb = tonumber(extra.tb) or 0.
  Stats.matchLine (line 4399) appends " TB%d" only when tb >= 8;
  Stats.lastMatchText appends "  TB %d m/s" when tb is present. Copy
  Stats HISTORY and Copy Diag history pick it up through matchLine.
- Threshold 8 m/s is the same floor hitText uses before any hit is
  shown; below that no token is added, so old saves and quiet matches
  read the same as before.
- Tests: matchLine with tb = 27 ends " TB27"; tb = 0 has no TB;
  hitText / Coach text has "ball top 27 m/s".

### Proposal 2: flip reset counter in Coach, history and Copy Stats

The fx handler listens for "flipreset" (line 3487) but only sets
state.fxResetAt for stall timing. It does not count resets.

- fx handler, ev == "flipreset" and a == mySlot: increment
  state.match.flipResets and, when state.session exists,
  state.session.flipResets. The event comes from the game's own
  car ballreset (Vehicle.applyBallReset) and is already filtered to
  our slot, so it counts once per reset; no 0.25 s dedupe is needed.
- Coach line: add "  |  flip resets N" only when N > 0 (after stalls),
  reading m.flipResets.
- History: matchExtra adds fr = tonumber(state.match.flipResets) or 0;
  Stats.record stores fr = tonumber(extra.fr) or 0; Stats.matchLine
  appends " FR%d" when fr > 0; Stats.lastMatchText appends "  FR %d".
- Copy Stats: new FLIPS line using a pure Stats.flipTotal(matches)
  that sums fr over the stored matches (last 20):
  "FLIP RESETS  N in the last M matches" (nothing when total is 0).
- Tests: matchLine with fr = 2 ends " FR2"; fr = 0 omits FR;
  flipTotal sums only numeric fr values and ignores nil.

### Proposal 3: goal speed record and the three speed badges

goalFx.speed is captured on every goal (line 3500). goalSpeedText
(line 1653) converts it with math.floor(speed * 3.6 + 0.5) km/h, but
the value is thrown away after the toast. That leaves Rocket Shot
(60 km/h), Thunderbolt (80 km/h) and Sound Barrier (95 km/h) as the
only badge milestones the bot cannot track (top of this file).

- Goal handler (line 7203): when not ownNow, goalFx.team == myTeamNow,
  modeNow is not "hoops" or "volleyball", and speed > 0: kmh =
  math.floor(speed * 3.6 + 0.5). Update
  Stats.data.speed = { best = max(best, kmh), last = kmh } and set
  m.topGoalKmh = max(m.topGoalKmh or 0, kmh).
- Badges: in Stats.record, check the best against 60, 80 and 95 and
  add each unseen name to hits (the existing MILESTONE toast path at
  line 6314): "Rocket Shot" at 60+, "Thunderbolt" at 80+, "Sound
  Barrier" at 95+. Store seen flags in Stats.data.speed.badges
  ({ rocket, thunder, barrier }) so each fires once; the existing
  hatTrick flag style. Stats.reset clears Stats.data.speed.
- Display: COACH line adds "  |  top goal N km/h" when m.topGoalKmh
  is above 0; matchExtra adds gs = m.topGoalKmh or 0 and Stats.record
  stores it as gs; matchLine appends " GS%d" when gs >= 60.
- Copy Stats adds a SPEED line when Stats.data.speed.best is set:
  "SPEED  best N km/h  ·  last N km/h  ·  Rocket Shot done  ·
  Thunderbolt 0/1  ·  Sound Barrier 0/1".
- Tests: pure helper checks 59 -> no Rocket Shot, 60 -> Rocket Shot,
  79 -> no Thunderbolt, 80 -> Thunderbolt, 95 -> Sound Barrier; seen
  flags make a repeat 96 km/h goal fire no second toast; hoops and
  own goals record nothing.

### Proposal 4: empty tank on concessions

The Boost Lab already counts touches with 10 or less fuel as "empty"
(Stats.boostRecord, line 4236; 30% reserve rule 30 fuel). Nothing
checks the fuel left when the rival scores, which is the mirror of
the "keep a third for the run back" rule.

- Rival score block (line 7345, if state.lastOpScore and
  op > state.lastOpScore): it runs once per rival goal. Read our car
  boost from the same world table already in hand (w.cars[c.slot or
  ClientState.mySlot].boost, the same field the touch check reads at
  line 7411). Increment state.match.conceded; if boost <= 10 also
  increment state.match.concededEmpty. Own goals by us count as a
  rival goal through the same score change, which is correct.
- Coach tip (Stats.coachTip, line 4424): insert after the existing
  m.empty >= 2 branch: "elseif (m.concededEmpty or 0) >= 2 then
  return "you conceded on an empty tank, keep 30% to get back"".
  Earlier tips keep priority, so nothing that fires today disappears.
- COACH line adds "  |  conceded N (empty M)" only when M > 0.
  matchExtra adds ce = m.concededEmpty or 0; Stats.record stores
  ce = tonumber(extra.ce) or 0; matchLine appends " CE%d" when ce > 0.
- Tests: coachTip({ concededEmpty = 2 }) returns the empty-tank line;
  concededEmpty = 1 falls through to the next rule; matchLine with
  ce = 2 includes " CE2".

What was skipped:

- Movement, kickoff or boost rule changes: still no offline model for
  the new claims and the tested ones (team pass, slow kickoff, tempo)
  lost in match_sim. Nothing in the Dec 26 or Dec 29 logs names a
  mechanics change.
- NEW SEASON prep (event page, pass reset, cosmetic tier list): no
  game data shape to read yet and the bot already reads profile.season
  and profile.rewards live; revisit after the event goes live.
- Wiki "Beginner Mistakes" script-temptation note and cosmetics FOMO:
  editorial advice, no build item.

Suggested CHANGELOG bullets (for the round that ships the above):

- Coach hit line adds top ball speed; Match history and Copy Last Match
  save "TB" (top ball m/s) when it is 8 m/s or more.
- Flip resets are counted from the game's flipreset fx event and shown
  in Coach, Match history ("FR"), Copy Last Match and Copy Stats.
- Goal speed record and speed badges: best and last goal speed in
  Copy Stats, "GS" in Match history at 60 km/h or more, and one-time
  MILESTONE toasts for Rocket Shot (60 km/h), Thunderbolt (80 km/h) and
  Sound Barrier (95 km/h).
- Concessions on an empty tank are tracked (boost 10 or less when the
  rival scores), shown in Coach and Match history ("CE"), with a new
  Coach tip after two.
- Research note: fresh web pass 2026-12-29; Dec 29 version, NEW SEASON
  event scheduled, wiki guide bodies not readable (nav only).

## Round 5.3.0 research pass (badges confirmed, NEW SEASON set; web, 2026-12-29)

What was read (all headless; no browser):

- Full badge table fetched from https://bloxnew.com/sideswipe-soccer/badges/
  (33 rows; parsed from the page HTML, not a search snippet). Names and
  "How to get it" text below are copied from that table.
- Second badge list (top 12 with counts) from
  https://newtoplay.com/games/sideswipe-soccer; all 12 names and
  descriptions match bloxnew. Counts do not match between trackers
  (bloxnew: Level 50 5,786 players; newtoplay: 1,642), so counts and
  percentages are tracker snapshots only.
- Update log https://bloxdex.gg/games/sidestrike-soccer/updates (Dec 26
  version, title changes "[🥳]" after "[⌛]", event "NEW SEASON"
  announced Dec 26; Nov 21 "3 new badges: Rocket Shot, Thunderbolt,
  Sound Barrier"; Dec 22 "NEW YEARS UPDATE" announced for Dec 26 19:00
  UTC).
- Event page https://bloxdex.gg/events/4954434839834133113-new-season
  (official Roblox event listing "New Season", scheduled Sat Jan 2,
  7:00 PM - 8:00 PM UTC; "Starts in 3d 22h" at fetch; schedule history
  has no changes; 2,582 interested "as of 1 day ago"; rewards and
  instructions "will be added by the community once contributions
  open"). The bloxdex game page was serving a cached "Starts in 4d 17h".
- Update timestamps https://bloxstatus.com/games/sideswipe-soccer/updates:
  42 updates since Nov 9, 2026; latest Dec 29, 2026 12:08 UTC, previous
  Dec 29 03:16 UTC; Dec 27 14:01 and 01:37 UTC; Dec 26 21:16 and 13:37
  UTC; average gap 1.2 days, median 17 hours. The site only records
  publish times, not notes.
- https://www.sidestrikesoccer.wiki/ (hub read), /badges returned 404,
  /updates/Sidestrike-Soccer-patch-notes is a generic tracker page dated
  2026-11-23 with no badge thresholds or mechanic numbers.
- https://newgame.co.jp/metaverse/roblox/72198716631731/sidestrike-soccer/news
  mirrors the official Roblox group announcement dated 2026/12/27 04:21
  JST titled "NEW YEARS UPDATE 🥳 SIDESTRIKE SOCCER" linking
  roblox.com/communities/405870620 announcements
  eed168e9-7b53-4c9f-8d91-339c097095fa. The Roblox announcement and event
  URLs returned 404 or shell HTML through webfetch, so the announcement
  body was not read.
- https://sideswipesoccer.wiki/guides snippet still lists the Season Pass
  guide ("Tier 20 / 40 track, Bolts vs XP") and a "Speed Goals in Casual
  before chasing Sound Barrier in Ranked" note. Guide pages fetched in
  round 1 were navigation only.

Confidence:

- High on badge names and requirements: 33 rows, and every badge checked
  against a second tracker agrees. Three speed badges were added Nov 21
  per the bloxdex log.
- High on "no named mechanics change": both Dec 29 publishes and both
  Dec 27 publishes have no public notes; the update logs only record
  timestamps. There is no patch-note evidence for any movement, boost or
  mode change since the Dec 26 New Year update.
- Medium on NEW SEASON timing: the date comes from the official Roblox
  event listing reproduced by bloxdex, not from the game page or group
  post body. Rewards, tier reset rules and any new modes are not
  published yet.
- Changed from earlier notes: round 1 quoted "about 38% of players" for
  First Flip Reset from a bloxnew guide snippet. The bloxnew badge table
  now shows 3,112,351 players / 14.0% (Uncommon), so 38% is not used;
  the badge is an early/common one either way. Bloxnew's "Rarest First"
  ordering also does not follow its own counts (Exclusive Pick shows
  67,394 players above Level 50 at 5,786), so rarity labels are ignored.

Full 33 badge list (bloxnew wording; bot status as of main 5.2.0 + merged
5.3.0 branches):

| Badge | How to get it | Bot status |
|---|---|---|
| Welcome | Join Sideswipe Soccer for the first time. | gap -> Proposal 3 |
| Tutorial Graduate | Finish the tutorial. | gap -> Proposal 3 |
| First Goal | Score your first goal in a match. | gap -> Proposal 3 |
| First Win | Win your first match. | gap -> Proposal 3 |
| First Save | Make your first save in a match. | gap -> Proposal 3 |
| Toolbox Opener | Open your first toolbox. | gap -> Proposal 3 |
| First Flip Reset | Get a flip reset in a match. | in flight (round 1 Proposal 2) |
| Rocket Shot | Score a goal at 60 km/h or faster. | in flight (round 1 Proposal 3) |
| Thunderbolt | Score a goal at 80 km/h or faster. | in flight (round 1 Proposal 3) |
| Sound Barrier | Score a goal at 95 km/h or faster. | in flight (round 1 Proposal 3) |
| Hat Trick | Score 3 goals in one match. | tracked (badgeText) |
| Hoops Win | Win a Hoops match. | tracked (MODE_BADGES) |
| Heatseeker Win | Win a Heatseeker match. | tracked (MODE_BADGES) |
| Volleyball Win | Win a Volleyball match. | tracked (MODE_BADGES) |
| 10 Wins | Win 10 matches. | tracked (MILESTONES) |
| 100 Wins | Win 100 matches. | tracked (MILESTONES) |
| Regular | Play 25 matches. | tracked (MILESTONES) |
| Veteran | Play 100 matches. | tracked (MILESTONES) |
| 100 Goals | Score 100 goals. | tracked (MILESTONES) |
| Goal Machine | Score 250 goals. | tracked (MILESTONES) |
| Playmaker | Get 50 assists. | tracked (MILESTONES) |
| The Wall | Make 50 saves. | tracked (MILESTONES) |
| Level 10 | Reach level 10. | tracked (PROGRESS_MILESTONES) |
| Level 25 | Reach level 25. | tracked (PROGRESS_MILESTONES) |
| Level 50 | Reach level 50. | tracked (PROGRESS_MILESTONES) |
| Season Pass Tier 20 | Reach tier 20 of a Season Pass. | tracked (PROGRESS_MILESTONES) |
| Season Pass Tier 40 | Reach tier 40 of a Season Pass. | tracked (PROGRESS_MILESTONES) |
| Nitro Rank | Reach Nitro in any ranked playlist. | gap -> Proposal 1 |
| Velocity Rank | Reach Velocity in any ranked playlist. | gap -> Proposal 1 |
| Overdrive Rank | Reach Overdrive in any ranked playlist. | gap -> Proposal 1 |
| Hyperdrive Rank | Reach Hyperdrive in any ranked playlist. | gap -> Proposal 1 |
| Exclusive Pick | Open an Exclusive Toolbox. | not tracked (no confirmed field) |
| Event Finisher | Finish an event reward track. | not tracked (event tier only in reward) |

What is new since the 5.2.0 notes:

- The full 33-name badge list is confirmed, including the exact wording
  "Score a goal at 95 km/h or faster" for Sound Barrier (and 80 for
  Thunderbolt, 60 for Rocket Shot) and "in any ranked playlist" for all
  four rank badges. The three speed badges were added in the Nov 21
  update, separate from the Dec 26 New Year update.
- The rank ladder order is confirmed as Nitro -> Velocity -> Overdrive
  -> Hyperdrive by the badge list and the old ranked notes. Bot already
  knows labels above Hyperdrive (Apex I-III, Rush Legend) from real MMR
  splits; lower-tier MMR numbers are still not published.
- NEW SEASON is on the official event listing for Sat Jan 2, 2027
  19:00-20:00 UTC (one-hour listing window). No rewards or rules are
  published. The bot should expect a new pass id / tier reset and keep a
  recap of the outgoing season.
- Two more publishes on Dec 29 (03:16 and 12:08 UTC) with no notes. No
  new mechanics to build for the bot brain.

What matches the bot (no change needed):

- The 9 MILESTONES (lines 501-511), 3 MODE_BADGES plus Hat Trick
  (lines 553-591) and 5 PROGRESS_MILESTONES (lines 964-970) match the
  bloxnew names and numbers exactly.
- Profile flags tutorialDone, openedToolbox and stats wins/goals/saves
  are already read (starterHintText at line 6940, progressFromProfile
  lines 742-752). Welcome is implicit when a profile table exists.
- profile.season.id is already captured as passId (line 756) and pass
  tier as passTier (line 755); profile.ranked is read across all four
  playlists in rankedRanksText (lines 3251-3259). Neither is saved as a
  badge/season recap yet.
- Pass tier toasts re-arm by themselves after a reset:
  progressMilestoneReached (lines 997-1010) compares previous and new
  progress, so a drop from tier 40+ to tier 1 does not fire a wrong
  toast, and hitting 20/40 again later toasts again.
- New Season needs no queue or timing change. If the event changes
  anything in-game it will arrive through profile.season and rewards.

### Proposal 1: rank badge tracker (Nitro / Velocity / Overdrive / Hyperdrive Rank)

The four rank badges are "reach <tier> in any ranked playlist". The bot
already sees the full label, including the split ("Hyperdrive II",
"Overdrive I"), in profile.ranked keys "1", "2", "3", "m" through
rankEntryLabel (lines 3231-3247). It never maps that label to the badge
ladder.

- Pure helper `rankBadgeLevel(ranked, ranks)`: scan rankEntryLabel for
  each of the four ranked keys, and every `r` in Stats.data.ranks (rank
  history, last 12 changes, line 7311-7327). Lowercase match the tier
  prefix: nitro -> 1, velocity -> 2, overdrive -> 3, hyperdrive -> 4.
  Apex or Rush Legend labels also count as 4 (they sit above Hyperdrive
  in the ladder). Placement counters like "3/5", "-", nil and non-table
  input return 0 / are ignored. No MMR guesses below Hyperdrive II.
- `newRankBadges(from, to)` returns the crossed names in order:
  "Nitro Rank", "Velocity Rank", "Overdrive Rank", "Hyperdrive Rank".
  Example: 0 -> 2 returns Nitro Rank and Velocity Rank; 3 -> 3 returns
  none.
- Track `Stats.data.rankBadge` (0..4, highest ever). In the rank history
  block (lines 7311-7327), after a rank change, compute
  `level = rankBadgeLevel(ClientState.profile and ClientState.profile.ranked, Stats.data.ranks)`;
  when level > (tonumber(Stats.data.rankBadge) or 0), set it, set
  Stats.dirty = true, and fire one `UI.notify("MILESTONE  " .. name, true)`
  per crossed name. This runs once per change, not every frame.
- Persistence: load `dec.rankBadge` in Stats.init next to `dec.ranks`
  (lines 2752-2754), clear `Stats.data.rankBadge = nil` in Stats.reset
  next to line 3024. Export/import already carries Stats.data.
- Display: `rankBadgeText(level)` returns
  `"RANK BADGES  Nitro done  ·  Velocity done  ·  Overdrive 0/1  ·  Hyperdrive 0/1"`.
  Add it to the Copy Stats text at line 9410 after `info.rankHist`, to
  the Stats tab Milestones paragraph at lines 9331, 9675 and 10045 after
  `badgeText(...)`, and to Copy Diag after the best win line (line 5430)
  as `rank badges ...`.
- Tests: nil/empty -> 0; "Nitro II" -> 1; {["2"] = "Velocity 3/5"} stays
  placement; {["1"] = "Hyperdrive III"} -> 4; {["3"] = "Apex II"} -> 4;
  ranks history r = "Overdrive I" alone -> 3; newRankBadges(0, 2) gives
  two names; rankBadgeText(2) shows Nitro and Velocity done and the other
  two 0/1.

### Proposal 2: season rollover recap for NEW SEASON

NEW SEASON is listed for Jan 2, 2027 19:00 UTC and the game already
presents a new `profile.season.id`. The bot overwrites
Stats.data.progress every 2 seconds (line 6900) and never keeps what the
outgoing season reached.

- Track `Stats.data.season = { id, tier, level, baseW, baseM, baseG, at }`
  and `Stats.data.seasons = { ... }` archive (oldest first, keep last 3).
  `baseW/baseM/baseG` are Stats.data.total.w/m/g when this season was
  first seen, so archived season wins/matches/goals are deltas since the
  bot saw the season start (label them "with bot" if needed; no claim of
  full season totals).
- Pure `seasonStep(saved, pr, total, now)` returns
  `(season, archiveCopy, rolled)`:
  - pr.passId == "" (legacy flat profile without season.id): return
    saved unchanged, rolled false, nothing archived.
  - saved nil or saved.id == pr.passId: keep id, update tier = max(old,
    pr.passTier), level = max(old, pr.level), recompute wins/matches/goals
    as max(0, total.<x> - base<x>), rolled false.
  - saved.id ~= pr.passId: archiveCopy = saved (with its final deltas);
    new season starts with id = pr.passId, base = current total w/m/g,
    tier = pr.passTier, level = pr.level, at = now; rolled true.
  - Never archive on repeated ticks with the same id; empty saved.id does
    not archive.
- Where: progress block lines 6895-6909. After `local pr = progressFromProfile(prof)`
  (line 6898), call `Stats.seasonStep` with Stats.data.season, pr,
  Stats.data.total, os.time(). If rolled, append archiveCopy (cap 3) to
  Stats.data.seasons, set dirty, and notify
  `"NEW SEASON  last: Tier N · Level M"` once. Then assign
  Stats.data.season. The prev/current milestone compare (line 6903) stays
  as is and handles tier 20/40 again next season.
- Persistence: load `dec.season` and `dec.seasons` in Stats.init near
  `dec.progress` (lines 2737-2739); clear both in Stats.reset near line
  3014. Export/import already carries them.
- Display: pure `Stats.lastSeasonText(list)` returns the newest archived
  record as `"LAST SEASON  Tier 28 · Level 34  ·  12W 18M  ·  31 goals"`
  or "" when none. Add to Copy Stats after GAME PROFILE in the text at
  line 9410 (only when non-empty), to Copy Progress in progressReport
  (lines 1058-1080, add an optional 5th argument or call
  Stats.lastSeasonText(Stats.data.seasons) at line 9448), and to Copy
  Diag after best win (line 5430).
- Tests: first seen season sets id and base silently (rolled false);
  same id twice never duplicates; tier 22 -> 27 keeps 27; new id archives
  once with final tier 27 and level 30, resets tier to 1; empty id is
  ignored; archive capped at 3; lastSeasonText(nil) is "", newest record
  formats correctly.

### Proposal 3: starter badge checklist from profile flags

Six early badges are derivable from data the bot already reads:
Welcome, Tutorial Graduate, First Goal, First Win, First Save, Toolbox
Opener. They are not shown anywhere as a checklist.

- Extend progressFromProfile (lines 723-766): default `joined = false`,
  `tutorialDone = false`, `openedToolbox = false`; when prof is a table
  set joined = true, tutorialDone = prof.tutorialDone == true,
  openedToolbox = prof.openedToolbox == true. goals/wins/saves/matches
  already come from prof.stats (lines 742-752).
- Pure `starterBadgeList(p)` returns six `{ name, done }` rows in
  badge order above: Welcome = joined; Tutorial Graduate = tutorialDone;
  First Goal = goals >= 1; First Win = wins >= 1; First Save = saves >= 1;
  Toolbox Opener = openedToolbox. `starterBadgeText(p)` returns "" when
  not joined, else
  `"STARTER BADGES  Welcome done  ·  Tutorial Graduate 0/1  ·  First Goal done  ·  First Win 0/1  ·  First Save done  ·  Toolbox Opener 0/1"`.
- Display: add the line to progressReport (lines 1058-1080, before
  "Milestones" or right after it) and to the Stats tab Milestones
  paragraph at lines 9331, 9675 and 10045 after progressText(...), only
  when non-empty. Copy Diag can add `starter badges ...` after best win
  (line 5430). No new toasts: these are account-start badges and would
  all fire at once on an old account.
- Tests: nil progress -> ""; {joined = true} -> only Welcome done;
  joined with tutorialDone false and openedToolbox false -> both 0/1;
  wins 1 / goals 2 / saves 1 / both flags true -> all six done; text
  contains exact names and "done"/"0/1" markers.

What was skipped:

- Gameplay / sim changes: no named patch notes on Dec 29 or Dec 27 and
  no new mechanics claim. Existing rejected or in-flight sim ideas stay
  untouched.
- Lower rank MMR thresholds (Nitro, Velocity, Overdrive I-III): badge
  list gives names only. Proposal 1 uses the displayed rank label, so
  no guessed MMR numbers.
- Exclusive Pick and Event Finisher: the profile drawTier flag only says
  a draw tier exists (used by starterHintText) and reward.event carries
  points/tier/tierUp for one match only. No confirmed field says
  "exclusive toolbox opened" or "event track finished", so both stay
  untracked until we see the real profile/reward shape.
- First Flip Reset badge toast: round 1 Proposal 2 counts resets and
  shows them in Coach/history but does not toast the badge. When that
  task lands, a one-time "First Flip Reset" hit at the first counted
  reset (reset count >= 1) would complete it; noted for Gear, not
  re-proposed here.
- NEW SEASON rewards or pass reset values: not published before Jan 2.
  Re-check the event page after Jan 2 19:00 UTC.
- Roblox group announcement body and wiki badge page: announcement URL
  404 / event page shell; sidestrikesoccer.wiki /badges 404. Not needed
  for the proposals.

Suggested CHANGELOG bullets (for the round that ships the above):

- Rank badge tracker: Nitro Rank, Velocity Rank, Overdrive Rank and
  Hyperdrive Rank are derived from ranked labels and rank history; one
  MILESTONE toast per new rank badge; `RANK BADGES` line in Copy Stats,
  Milestones and Copy Diag.
- Season rollover recap: the bot keeps a per-season record (id, peak
  pass tier, peak level, wins/matches/goals since season start), archives
  the last 3 seasons when profile.season.id changes and shows
  `LAST SEASON` in Copy Stats/Copy Progress/Copy Diag, with a
  `NEW SEASON  last: ...` toast on rollover.
- Starter badges: Copy Progress, Milestones and Copy Diag show Welcome,
  Tutorial Graduate, First Goal, First Win, First Save and Toolbox
  Opener done/0-1 from profile flags and stats.
- Research note: fresh web pass 2026-12-29; 33 badges confirmed (speed
  goals 60/80/95 km/h); NEW SEASON listed Jan 2 19:00 UTC with no
  rewards published; Dec 29 publishes have no notes.

Suggested check.py needles:

- `rankBadgeLevel`
- `newRankBadges`
- `rankBadgeText`
- `seasonStep`
- `lastSeasonText`
- `starterBadgeList`
- `starterBadgeText`
- `RANK BADGES  `
- `LAST SEASON  `
- `STARTER BADGES  `

## Shipped in 5.8.0 (2026-12-30)

- Proposal 1 (rank badge tracker): `Stats.rankBadgeTier`, `Stats.rankBadgeLevel`,
  `Stats.newRankBadges`, `Stats.rankBadgeText`, `Stats.data.rankBadge` saved
  and reset, MILESTONE toast per crossed badge, STATS Badges card, Copy
  Stats / Copy Badges / Copy Progress / Copy Diag lines. Placement labels
  like `3/5` and `-` count for nothing; a label that names a tier (for
  example `Velocity 3/5`) counts for that tier.
- Proposal 3 (starter badge checklist): `Stats.starterBadgeList`,
  `Stats.starterBadgeText`, profile flags `joined`, `tutorialDone`,
  `openedToolbox` in `progressFromProfile`, lines in Copy Progress, Copy
  Stats, Copy Badges, Copy Diag and the STATS Badges card.
- Extra: overtime record from the saved match list (`Stats.otRecord`,
  `Stats.otText`) in the Win rate card, Copy Stats and Copy Badges.
- Season rollover recap shipped in 5.7.0 with `Stats.seasonRoll` and
  `Stats.seasonRecapLine` (keeps the last 5 seasons).
