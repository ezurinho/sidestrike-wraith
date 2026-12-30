# Panel design: WindUI

The panel is built on **WindUI** (Footagesus, MIT license). The hand-drawn
"Broadcast Scoreboard" look from 4.36.0 is gone. WindUI gives the panel a
real app shell: sidebar tabs with Lucide icons, rounded cards, toggles,
sliders, dropdowns, keybinds, paragraphs with buttons and notifications.

## Why WindUI

The panel was compared against the main Roblox script UI libraries in
December 2026:

| Library | License | State | Look | Verdict |
|---|---|---|---|---|
| WindUI (Footagesus) | MIT | v1.6.66, Oct 2026, active | modern sidebar app, Lucide icons, search, themes | picked |
| Obsidian (deividcomsono) | MIT | active | dense two-column Linoria-style menu | too busy for 7 simple tabs |
| Fluent (dawid-scripts) | MIT | last push 2024 | acrylic blur | stale |
| LinoriaLib (mstudio45) | MIT | maintained fork | classic cheat menu | old look |
| Rayfield | MIT | most used | 2022 look, key system, analytics unless disabled | dated, extra requests |

WindUI won because it has the most modern look, every element this panel
needs (tabs, sections, toggles, sliders, dropdowns, keybinds, paragraphs
with buttons, notifications), a custom theme API (`AddTheme` / `SetTheme`),
and it is actively maintained under MIT.

Sources:
- https://github.com/Footagesus/WindUI
- https://footagesus.github.io/WindUI-Docs/docs
- https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua
- https://raw.githubusercontent.com/Footagesus/WindUI/main/main.client.lua

## How it loads

1. `game:HttpGet` downloads the WindUI dist from GitHub:
   `https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua`
2. If that fails, it tries the jsDelivr mirror:
   `https://cdn.jsdelivr.net/gh/Footagesus/WindUI@main/dist/main.lua`
3. The source must be a string of at least 10 KB and `loadstring` must
   return a function. The result must be a table with `CreateWindow`.
4. Everything runs inside `pcall`. If both sources fail, the script warns in
   the console and shows the fallback notice: a 336 x 100 midnight indigo
   glass card (`#0A0E1A` fill, r12, `#283456` outline, blue-violet accent
   bar and brand tile), the version heading, the note "UI library failed to
   load. The bot is still running. Press End to unload.", an orange
   `UNLOAD` button, and a toast line under the note. The bot keeps playing
   with a no-op UI table, so no feature breaks.

WindUI also downloads its icon set (Lucide) from the Footagesus/Icons repo
at load time. That is part of the library.

## Theme "Wraith"

`WindUI:AddTheme` registers the midnight indigo glass theme (5.0.0): deep
indigo plates, blue-violet accents and the same two team accents (home
blue, away orange):

| Token | Value | Use |
|---|---|---|
| Accent | #4D9FFF (Blue) | active tab, accents, toggle on |
| Background | #0A0E1A | window background |
| Dialog / ElementBackground | #131A2E | cards, dialogs |
| Outline | #283456 | borders |
| Text | #F4F7FF | primary text |
| Placeholder / Icon / SliderIcon | #9CA8C8 | secondary text, icons |
| Button | #1C2646 | buttons, toggle track |
| Toggle / Slider / Checkbox / Primary | #4D9FFF | on state, slider fill |
| PanelBackground | #FFFFFF at 0.95 transparency | panel glass |
| LabelBackground | #05070F at 0.83 transparency | labels |

Accent choices (Tune > Accent): Blue `#4D9FFF`, Orange `#FF7A3D`, Green
`#2BD576`, Purple `#B06CFF`. Orange `#FF7A3D` is passed as `Color` on the
destructive buttons (Unload, Reset Stats, Reset Player). The version tag
uses `#16203A` with a border. `WindUI:SetTheme("Wraith")` is called again
after the window is created.

The offline renders in `docs/renders/` use the same palette plus the
preview polish: indigo gradient background with soft violet and blue
aurora, gradient brand tile and active tab pill, accent tick and letter
spaced section labels, card top highlight, gradient toggles, sliders and
progress bars. Progress bar titles no longer repeat the percent label
(`Win rate`, `Hit rate`; the bar shows the percent). `ui-v4-mini.png` and
`ui-v4-fallback.png` mirror the live mini HUD and fallback notice (same
sizes, radii, colors and text positions).

## Window

```lua
WindUI:CreateWindow({
    Title = "Sidestrike Wraith",
    Icon = "trophy",
    Author = "v4.43.0  free  no key",
    Folder = "SidestrikeWraith",
    Theme = "Wraith",
    Size = UDim2.fromOffset(660, 560),
    HideSearchBar = true,
    Topbar = { Height = 44, ButtonsType = "Mac" },
    OpenButton = { Enabled = false },
})
```

The library's own OpenButton is off: the panel uses its own mini HUD strip
instead. `Window:OnClose` and `Window:OnOpen` keep the mode in sync when the
window's own close button is used.

4.38.0 adds three WindUI calls after the window is created:
- `Window:Tag({ Title = "v" .. VERSION, Icon = "github", Color = "#1c1c1c", Border = true })`
  shows a small version pill in the top bar.
- `Window:SetUIScale(CONFIG.uiScale)` sets the panel scale (0.8 to 1.2,
  default 1). The UI Scale slider in Tune calls it again on change.
- `Window:Dialog({ Title, Content, Icon, Buttons })` is used by Reset Stats
  and Reset Player. The dialog has Cancel (Secondary) and Reset (Primary);
  the callbacks call `dlg:Close()` themselves because WindUI dialog buttons
  do not close the dialog on their own.

## Tabs

| Tab | Icon | Content |
|---|---|---|
| Home | house | Live card (status, action, clock, profile / AI Brain / keeper line), Quick Actions (Copy Loader, GitHub, Mini HUD, Unload), Server card (players, ping, FPS, boost used, running for), You card (executor, device, version, matches, mode), Game Mode dropdown, Form card (last 6 results), Daily progress bar (today's wins vs goal, day streak), Progress bar (level, XP to next level, Bolts, Pass tier, challenges, session XP) |
| Toggles | toggle-left | 11 toggles with icons and one-line descriptions, Safe defaults note, Current Setup card |
| Queue | list | Auto Queue toggle, Auto Queue Limit slider, Rotate Modes toggle, Mode, Team Size, Type, Legit Level, Rank Preset, Profile, Rank Goal dropdowns, Rank Goal note, Daily Goal slider, Ladder card with the current rank in brackets |
| Tune | sliders-horizontal | Stick Power and Stick Speed sliders, Audio (Sound Volume slider), Window (UI Scale slider), Theme (Accent dropdown), 4 keybinds (Auto Play, Hide Panel, Mini HUD, Warmup), Export Model and Import Model buttons, Player card, How keys work card |
| Train | dumbbell | Warmup card with Start / Stop Warmup button, Shot Trainer toggle, Shot dropdown, shot card (name, timing, keys, hint, feedback), Hit rate progress bar (hits / attempts, best, streak), Shot list card, Drill dropdown |
| Stats | bar-chart-3 | Win rate progress bar, Rank card, Match history card, Rank goal progress bar, Coach card, Rival card, Reaction time card, Learning card, Maps card, Rank history card, Stall Chain Trainer card, Heatmap card, Last clip card, Milestones card (badges + mode badges + Hat Trick + level and pass milestones), Actions (Copy Last Clip, Copy Stats, Copy Last Match, Copy Week Report, Copy Progress, Reset Stats) |
| About | info | Version card, Loader card, Last session card, Earnings card (total XP, Bolts, Pass XP, matches, last reward), Actions (Copy Loader, Copy Repo Link, Unload), Backup (Export All, Import All, Reset Player, Copy Diag), Note |

## Mini HUD

The mini HUD stays custom because WindUI has no compact strip. It lives in
its own ScreenGui (`SidestrikeWraithMini`, DisplayOrder 1000) as a 236 x 28
midnight indigo glass strip: `#0A0E1A` fill, r9 corners, `#283456` outline,
3 px accent-to-violet bar (`#8B6CFF` end), gradient `W` brand tile, two
1 px separators between FPS / ping / W-L, streak and a small x. Hovering
the strip lifts the fill to `#131A2E`; hovering x lifts it to `#F4F7FF`.
Click the strip to open the window; x hides it. Changing the accent in Tune
recolors the bar gradient, tile gradient and streak.

Keys: Hide Panel (default `RightShift`) cycles panel -> mini -> hidden,
Mini HUD (default `F2`) toggles mini / panel, Warmup (default `F3`), Auto
Play (default `LeftShift`) and `End` to unload.

## Notifications

`UI.notify` calls `WindUI:Notify` with title "Sidestrike Wraith", the text
as content, icon `check` (good) or `circle-alert` (bad) and a duration from
`ACCENTS.toastDuration(text)`: 2.2 s up to 32 characters, +0.03 s per extra
character, capped at 4.2 s, so long lines (forfeit votes, badges) stay
readable. The short ping sound still plays when Sounds is on, at the volume
set by the Sound Volume slider (0 = silent).

In fallback mode `UI.notify(text, good)` writes `ACCENTS.toastLine(text, 56)` on the
card's toast line (whitespace collapsed, 56 chars plus `...` max), colored
green `#2BD576` for good and orange `#FF7A3D` for bad. The failure note
above it is never overwritten by a toast.

## Heatseeker, overtime, mutators and premium (4.46.0)

- Heatseeker prediction: `predictBall` copies the live seek state
  (`World.seekState` / `World.setSeek`) into the prediction world, so the
  predicted path curves toward the goal like the real ball. `seekPlan`
  returns `leave` when the ball is flying at the other goal, `attack`
  when it is flying at your goal and empty when there is no seek.
  `pathHitsGoal` checks the predicted path against the goal box and
  `seekStepAside` gives the stick direction to step out of the ball line.
  When the ball is on a scoring path to the other goal, the bot shows
  `LET IT GO` and steps aside (or holds in the air).
- Overtime: `liveScoreText(my, op, clock, ot)` adds `OT` to the score
  line when `ClientState.state.ot` is set (Home Live card and clock
  line). A toast shows `OVERTIME  next goal wins` once per match.
- Match notes: `matchNotes` adds `PRIVATE MATCH`, `CHALLENGE MATCH`,
  `TOURNAMENT MATCH` (when the result has no series) and `PARTY MATCH
  leader picks next` from `res.kind`, `res.challenge` and
  `res.partyFollower`.
- Mutators: `jumpTimeForHeight(y, gscale)` uses `9.81 * gscale` and the
  keeper passes `w.mut.gravityScale`. `mutatorsText(mut)` lists the
  values that differ from the default: `Gravity 0.5  ·  Car 1.2  ·
  Jumps 2`. The Home Mutators card shows that line or `Standard rules`.
- Season Pass Premium: the Home Progress card and Copy Progress show
  `Pass Tier 8 Premium` when `profile.season.premium` is true.

## Action stats, overtime and tournament (4.45.0)

- Stats Action stats card: `actsText(Stats.data.acts)` shows the totals
  from the results screen: `Shots 12  ·  Power shots 2  ·  Flip hits 5  ·
  Aerials 3  ·  Assists 1`. `Stats.record` reads
  `res.players[mySlot].acts` (`actsFromResult`) and adds it to the saved
  totals (`actsAdd`); when the game does not send `acts`, it falls back to
  `goals`, `assists`, `saves` and `shots`. Copy Stats adds an
  `ACTION STATS` line.
- Match history, Last match and Copy Last Match: `matchTimeText(m)` adds
  `OT` and the match length (`res.duration`, `m:ss`) after the score, for
  example `W 3-2  OT  ·  4:32  G2 S1 ST3  +18  MVP`.
- Tournament note: `matchNotes(res)` reads `res.tourney` (`bestOf`,
  `winsA`, `winsB`, `res.winner`) and adds `TOURNAMENT  series 2-1  ·
  best of 3` (green when your team won the series, orange when the other
  team did).
- COACH line: when the results screen sends power shots or flip hits, the
  line adds `|  power 2  flip 3`.
- AFK and rejoin toasts: `ClientState.afk` and `ClientState.rejoin` show
  `AFK  move or you get kicked` (orange) and `REJOIN  match in progress`
  (green) once per change.
- Defense Only: the car waits 3.5 units in front of the own goal line
  (`defenseHome`), not at the center of the goal box.

## Mode aim, profile and sessions (4.44.0)

- Home Game profile card: `profileStatsText(progress)` shows the game
  profile record from `profile.stats`: `Win streak 3  ·  48 matches`,
  `Lost streak 2  ·  48 matches` or `No game profile data yet`. It updates
  with the Progress card when the profile changes.
- Stats Mode records card: `modesText(Stats.data.modes)` shows the wins
  and losses per mode (all sizes and types): `SOCCAR 5W 3L  ·  HOOPS 1W 0L`.
- Queue status card: when a match starts, the wait of that queue is saved
  in `Stats.data.waits[mode:size:type]` (`queueWaitAdd`). The card adds
  `Avg wait 0:45 (3)` to the first line (`queueWaitText`,
  `queueStatusLine`).
- About Recent sessions card: `sessionsText(Stats.data.sessionList)` lists
  the last 5 sessions newest first: `12-27 21:04  W 3  L 1  ·  14 min  ·
  XP +240`. The Last session card and the Copy Session button share
  `sessionCopyText(lastSession, sessions)`.
- Claim reminder toast: `claimReadyText(profile.challenges)` counts daily
  and weekly challenges that are done and not claimed; the toast shows
  once per count change.
- Aim per mode (`modeAim`): hoops aims at the rim center, one ball radius
  above the ring; volleyball aims low at the middle of the opponent's
  floor; other modes keep the goal aim.

## Live status, rivals and modes (4.43.0)

- Home Live card: when `ClientState.queue` is set, the status is `QUEUE` and
  the desc shows the first line of the queue status (mode, timer, players
  waiting, start countdown) instead of the action. `UI.setQueueStatus`
  updates both the Queue status card and the Live card.
- Rival card: `Stats.data.opp[id]` keeps `g` (goals conceded), `high` (high
  balls) and now `w` / `l` (matches won and lost against that rival). The
  card text comes from `rivalText(name, rec)`:
  `RIVAL  shadow  3 goals (1 high)  ·  2W 1L`.
- Per-mode records: `modesText(Stats.data.modes)` adds up wins and losses
  per mode across sizes and types: `SOCCAR 5W 3L  ·  HOOPS 1W 0L`.
  `Stats.summary().modes` carries it and Copy Stats adds a `MODES` line.
- Session W/L: `state.session.w` and `.l` count the session results;
  `sessionSummary` shows `W N  L N`; `lastSession` saves them and the Last
  session card shows them.
- MVP marker: match history entries save `mvp = 1`; `Stats.lastMatchText`
  and the match history list add `MVP` for those matches.
- Mode tips: `modeTip(mode)` returns one line from the Modes.lua blurbs;
  when not in queue the Queue status card shows the players in the queue
  and the tip for the selected mode.

## Queue status and drops (4.42.0)

The Queue tab has a Queue status card (it replaces the old static Rank Goal
help text). Every 0.5 s the script reads `ClientState.queue` and
`ClientState.population` and updates the card only when the text changes
(`UI.setQueueStatus`):
- `queue.waited` + elapsed time -> wait timer (`clockText`, m:ss).
- `queue.state == "teleporting"` -> `MATCH FOUND` with `waiting for players`
  or `joining the match server`.
- `queue.ranked` -> `RANKED 2V2` with `queue.here` searching and
  `queue.window` (±window).
- casual -> `MODE 2V2` with `queue.here` waiting on this server,
  `queue.cross` (looking on all servers) and the start countdown from
  `queue.botFillAfter - waited`.
- `queue.party > 1` -> `PARTY OF N` prefix.
- idle -> `Not in queue` plus the players in the selected queue from
  `population`: `c<size>_<mode>` for casual, `r<size>` playing and
  `sr<size>` searching for ranked (`queuePopulationText`). `population.off`
  hides the counts.

Match notes (`matchNotes`) come from the results screen: `reward.crate`
(toolbox tier; `crateWhy == "firstWin"` adds FIRST WIN, `"cap"` shows the
daily limit), `reward.extraCrates`, `reward.blueprint`, `reward.unlocked`
(new items), `reward.challenges` (challenges done), `res.teammateLeft`,
`res.forfeit`, `res.endedEarly`, `res.replaced` and `reward.custom`.
`Stats.data.rewards` counts crates, blueprints and challenges; the Earnings
card adds a `Drops:` line when any are above zero.

The Home Progress card title shows the active boost timers from
`profile.xpBoostUntil` and `profile.boostUntil` (`boostText`, `durText`),
and the desc shows `Toolboxes N` from the sum of `profile.crates`
(`cratesText`).

## Queue modes (4.41.0)

The Mode dropdown lists the open game modes from the game's own `Modes.lua`:
`soccar`, `hoops`, `heatseeker`, `volleyball` and `mutators`. `snowday` is
retired (Christmas only) and `mutators` is casual only (`RANKED_MUTATORS` is
false in the game). Ranked is soccar only (only soccar has `ranked = true`).

| Mode | Team sizes | Ranked |
|---|---|---|
| soccar | 1, 2, 3 | yes |
| hoops | 1, 2 | no |
| heatseeker | 1, 2 | no |
| volleyball | 1, 2 | no |
| mutators | 1, 2 | no |

`queueModeFor(mode, type)` returns `soccar` for ranked and the sanitized
mode for casual. `clampSize(mode, size)` keeps a valid size, drops 3 to 2
on the 2v2 modes and turns nil into 2. `sizeValues(mode)` returns the
dropdown values (`{"1","2","3"}` or `{"1","2"}`). The Team Size dropdown
refreshes when Mode or Type changes; when the size is clamped the panel
shows a `TEAM SIZE 2` toast. Old saved settings are fixed in `Stats.init`.

Ranked results (`res.rank` from `ResultsScreen showRank`) show toasts:
`PLACED <label>`, `RANK UP <label>`, `RANK DOWN <label>`,
`PLACEMENT MATCH <label>` and `MMR +N` / `MMR -N` (`rankResultLines`).
The MVP rule from `ResultsScreen mvpOf` (`mvpCheck`): top points on the
board, active player, at least one point. MVP matches show `MVP  top
points`, add to `Stats.data.mvps` (ALL line: `MVP N`) and to the session.

## Progress and rewards (4.40.0)

The game profile (`ClientState.profile`) and the results screen
(`ClientState.results.reward`) carry the account progress. The script reads
them every 2 seconds (only when the values change) and after every match:
- `profile.level`, `profile.xp`, `profile.xpThis`, `profile.xpNext` -> level
  and XP bar (`xpProgress`).
- `profile.coins` -> Bolts.
- `profile.season.tier` -> Season Pass tier.
- `profile.challenges.daily.list` / `weekly.list` (`done`, `claimed`) ->
  challenge counts (`challengeCounts`, `challengeText`).
- `results.reward.xp`, `bonusXp`, `coins`, `passXp`, `passTier`,
  `passTierUp`, `level`, `leveledUp`, `event.points/tier/tierUp` -> REWARD
  toast, lifetime totals (`Stats.data.rewards`), last reward
  (`Stats.data.lastReward`) and the Earnings card.
- Level 10/25/50 and Season Pass Tier 20/40 are real game badges and are
  tracked in the Milestones card (`progressMilestones`, `progressText`,
  `progressMilestoneReached`).

## Accent colors (4.39.0)

The Theme dropdown in Tune picks the accent color. `ACCENTS` maps the name
to a hex value: Blue `#2F8CFF` (default), Orange `#FF6A2B`, Green
`#22C55E`, Purple `#A855F7`. On change the script calls `WindUI:AddTheme`
again with the new `Accent`, `Toggle`, `Slider`, `Checkbox` and `Primary`,
calls `WindUI:SetTheme("Wraith")`, and recolors the mini HUD bar, logo and
streak. The choice is saved in `CONFIG.accent`.

## Progress bars (4.38.0)

WindUI `ProgressBar` elements (`Title`, `Desc`, `Value = { Min, Max,
Default }`, `DisplayMode = "Percent"`, `:Set(v)`, `:SetTitle`, `:SetDesc`)
show the numbers that used to be plain text:
- Home Daily: today's wins vs the daily goal (0 to 100%).
- Home Progress: XP inside the current level (0 to 100%).
- Train Hit rate: hits / attempts for the selected shot.
- Stats Win rate: win percent with W / L / streak / best / goals / saves /
  avg in the description.
- Stats Rank goal: climb percent from the rank you had when you set the
  goal.

## Volleyball net, aerial jump timing and party wait (4.47.0)

- Home Live card: in volleyball the action shows NET POP (ball on your
  side, lob over the net), SPIKE (ball on their side, hit down at their
  floor) or LET IT GO (the ball is already going over the net).
- Home Live card: status PARTY and action WAITING FOR LEADER when Auto
  Queue waits for the party leader, with a toast
  `PARTY  waiting for leader`. The Queue status line starts with
  `PARTY OF 3  ·  waiting for leader`.
- Train Shot Trainer: the AERIAL timing line now says
  `jump by ball height + boost` (the jump uses the ball height, not a
  fixed 0.72 s).
- STATS Match notes: `MATCH SERVER  next match` when the results screen
  offers Next Match on the same server.

## Match drop label, freeplay and drill toasts (4.65.0)

- Reward toast: `TOOLBOX  match drop` for a normal toolbox drop.
- Toast: `FREEPLAY  practice is waiting for you` once when freeplay
  starts.
- Toast: `DRILL  retry shot is in the game menu` once when the game's
  drill starts.
- HOME render: Freeplay card shows `Freeplay  ·  Infinite boost  ·  Goals
  on  ·  No clock  ·  No score`.

## Ranked tag, replay hint and spectate toast (4.64.0)

- HOME Live card: `RANKED  2 - 1  1:12  OT` when the match is ranked.
- HOME Live card: `REPLAY  2 - 1  ·  Stop Watching skips` while the goal
  replay runs.
- Toast: `WATCHING  you are watching this match` once when spectating
  starts.

## Ranked leave note, session map fallback and pause toast (4.63.0)

- QUEUE Type dropdown: `Casual or ranked queue. Ranked always uses Soccar.
  Leaving ranked counts as a loss.`
- HOME You card: Map falls back to the freeplay map id in
  ClientState.session.map when arenaId is empty.
- Toast: `PAUSED  the match keeps running for everyone else` once when
  the pause menu opens during a match.

## Scorer title, forfeit note, daily reset toast and freeplay labels (4.62.0)

- Goal toast: other players' goals add the scorer title and streak:
  `GOAL  95 km/h  ·  OTHER TEAM  ·  Ana  ·  Champion  ·  streak 3`.
- Forfeit toast: `FORFEIT VOTE  1/2  ·  leaving counts as a loss  ·  open
  the menu to vote`.
- Toast: `DAILY LIMIT  toolbox reset ready` once the daily toolbox limit
  resets after a capped reward.
- HOME Freeplay card: `Freeplay  ·  Infinite boost  ·  Goals on  ·  No
  clock  ·  No score`.
- HOME render: You card shows the title, VIP, owned and equipped line;
  Game profile card shows `Season ends in 12d 4h`.

## Toolbox limit reset, drill guard and dodge count (4.61.0)

- Reward toast: `TOOLBOX  daily limit  ·  resets in 5h 12m` when the
  daily toolbox cap is reached.
- STATS COACH line: adds `dodges 4` when you dodged in the match.
- Auto Play: stays off while the game's drill, course or showcase is
  active.

## Mode word goal toast and event points (4.60.0)

- Goal toast: Hoops shows `BASKET!  ·  YOUR TEAM` and Volleyball shows
  `POINT!  ·  YOUR TEAM` (with YOU / OWN GOAL / scorer name when they
  apply); Soccar keeps `GOAL  95 km/h`.
- STATS COACH line: adds `event pts 190` (aerial 20, fliphit 30,
  powershot 40, save 50, goal 100).

## Premium pass hint, profile fallback and touch flag (4.59.0)

- Toasts: `PREMIUM PASS  tier 12 rewards waiting` once per session when
  the pass is not premium, still running and tier > 0.
- HOME Game profile card: falls back to profile.tier, profile.premium and
  profile.running when profile.season is missing.
- TUNE Game settings card: extras line adds the touch flag:
  `Goal flashes on  ·  Freeplay music off  ·  Lock stick off  ·  Air roll
  off  ·  Touch off`.

## Season end, VIP perk and zoom clamp (4.58.0)

- HOME Game profile card and COPY PROGRESS: add `Season ends in 12d 4h`
  or `Season ended` from profile.season.endsAt and profile.season.running.
- HOME You card: adds `VIP +25% XP` when profile.perks.shopplus is true.
- TUNE Game settings card: camZoom is clamped to 0.8..1.4.

## Settings extras, double bolts and phase toasts (4.57.0)

- TUNE Game settings card: sixth line `Goal flashes on  ·  Freeplay music
  off  ·  Lock stick off  ·  Air roll button off`.
- Toasts: `DOUBLE BOLTS  ready  ·  120` once per match when the results
  screen offers Double Bolts; `GO!` when the countdown ends; `FULL TIME`
  when the match reaches End.

## Lost streak, inventory, scorer name and starter hint (4.56.0)

- Toasts: `STREAK LOST  3 wins  ·  restore 120` once per lost streak value
  (profile.stats.lostStreak, profile.shop.prices.streak_restore);
  `TUTORIAL  not done yet` or `TOOLBOX  first one waiting` once per
  session (profile.tutorialDone, openedToolbox, drawTier, crates).
- HOME You card: adds `12 owned  ·  3 equipped` from profile.owned and
  profile.equipped.
- Goal toast: other players' goals add the scorer name:
  `GOAL  95 km/h  ·  YOUR TEAM  ·  Ana`.

## Player title, join gift, audio line and party names (4.55.0)

- HOME You card: adds `Title <name>` from the game profile title
  (profile.title via LocData.title) and `Not saved` when
  profile.persistent is false.
- TUNE Game settings card: fifth line `Audio 100%  ·  Music 100%  ·  Goal
  100%  ·  Pin 100%  ·  Match music on` (volume, musicVol, goalVol,
  pinVol, matchMusic).
- QUEUE status: the party wait line lists up to four member names:
  `PARTY OF 3 (Ana, Bob, Cy)  ·  waiting for leader  ·  `.
- Toasts: `JOIN GIFT  <item>` once per join gift (profile.joinGift via
  LocData.item), or `JOIN GIFT  ready` when the name is not loaded.

## Game settings, freeplay, own goal and toolbox pick (4.54.0)

- TUNE page: new Game settings card with four lines from the game's own
  settings: `Camera auto  ·  Zoom 1.0  ·  Smooth normal  ·  Side left`,
  `Aim stick  ·  Roll hold  ·  Stick roll on  ·  Jump boost off`,
  `Effects high  ·  Low fx off  ·  Shake on  ·  Goal fx all  ·  Music on`,
  `Quick chat on  ·  Popups on  ·  Trades on  ·  Help on`.
- HOME page: new Freeplay card: `Not in freeplay` or
  `Freeplay  ·  Infinite boost  ·  Goals on` (Normal boost / Goals off).
- HOME Server card: adds `Interp 85 ms` (the game's interpolation delay).
- HOME Live card: private matches add the party code, bots on/off and the
  bot level: `PRIVATE  ·  ABC123  ·  bots on  ·  Hard`.
- Toasts: `GOAL  95 km/h  ·  OWN GOAL` when the scorer slot is not in the
  roster; `TOOLBOX  new item`, `TOOLBOX  duplicate` or `TOOLBOX  crate`
  from the game cratePick event.

## Reward drops, save toast, notices and ranked ranks (4.53.0)

- Toasts: the reward toast adds `BOOST +12`, `TOOLBOX +1` (or
  `TOOLBOX  first win` / `TOOLBOX  daily limit`), `TOOLBOXES +2` and
  `BLUEPRINT +1` when the game results have them. `SAVE  big block` /
  `SAVE  teammate` / `SAVE  rival` from the game save event.
  `NOTICE  <text>` or `BADGE  <text>` from server notices.
  `ANNOUNCE  Admin: <text>` from admin announcements.
- Queue page: new Ranked ranks card: `1V1 APEX I  ·  2V2 HYPERDRIVE III
  ·  3V3 -  ·  MUTATORS -`.
- About page Earnings: the Last line shows the reward drops and bolt
  boosts too.

## Hit stats, reset confirmation, rival title and tutorial guard (4.52.0)

- Stats Coach card: the COACH line adds `hits 5  top 38 m/s` after the
  touches when the game sent at least one hit over 8 m/s (ActionPredict
  hit fx event).
- Stats Rival card: `RIVAL  shadow  ·  Rookie  ·  streak 3  ·  3 goals
  (1 high)  ·  2W 1L` (roster title and streak, title-cased like the
  game HUD).
- Home Live card: shows TUTORIAL while auto play is off in the tutorial
  session.
- Toasts: `GOAL  95 km/h  ·  YOU` when you touched the ball last and your
  team scored.

## Results next action, replay and pause status, ping warning and minigames (4.51.0)

- Home Live card: while in results with Auto Queue on, the action shows
  REMATCH, NEXT MATCH, QUEUE, WAITING FOR HOST, WAITING FOR LEADER or
  BACK TO BRACKET (same as the game's results button).
- Home Live card: during the Goal phase the title shows `GOAL  2 - 1  ·
  YOUR TEAM` (or OTHER TEAM) during the goal lead and `REPLAY  2 - 1`
  only while the replay is playing (ClientState.replaying); the action
  shows GOAL or REPLAY. With the pause menu, help or settings open the
  title shows PAUSED and the action MENU OPEN.
- Home Server card: `Players 8  ·  Ping 320 ms  ·  Too high to play  ·
  Jitter 18 ms  ·  FPS 60 / 58  ·  Boost used 18  ·  Running 12m 04s`
  when the game's own net RTT is over 0.3 s (ClientState.netLive and
  netRtt, ClientHUD MAX_RTT). The mini HUD ping shows that RTT in orange.
- Queue status: `MINIGAMES 1V1/2V2  ·  0:00  ·  starting match` when the
  game queue has more than one mode (queue.modes).
- Home Mutators card: adds Starter help when mut.starterHelp is on.

## Car speed, session guards, goal speed and win rate (4.50.0)

- Home Live card: private matches show `PRIVATE  2 - 1  1:12`, tournaments
  `TOURNAMENT  2 - 1  1:12` and practice `PRACTICE` (no score or clock).
  When auto play is off the status shows REPLAY, SPECTATING, TEST DRIVE,
  FREEPLAY or PRACTICE and the action shows WATCHING for replay and
  spectating. The countdown never shows 0.
- Home Live card clock: the clock is only added to the description when the
  title does not already show it (`ATTACK  ·  SAFE  ·  BRAIN OFF` in Play,
  `GET READY  ·  2:00  ·  SAFE  ·  BRAIN OFF` in the countdown).
- Home You card: `Potassium  ·  PC  ·  v4.50.0  ·  Matches 12  ·  Mode
  VOLLEYBALL  ·  Map STANDARD` (the live match mode while in a match).
- Home Game profile card: `Win streak 3  ·  48 matches  ·  30 wins (63%)  ·
  120 goals  ·  40 assists  ·  25 saves  ·  210 shots`.
- Toasts: `GOAL  95 km/h  ·  YOUR TEAM` once per goal (not in hoops or
  volleyball), and the reward toast ends with `Balance 1250`.

## Live phases, forfeit vote, mutator flags and map (4.49.0)

- Home Live card: between plays the title shows `KICKOFF  3  ·  0 - 0`,
  `GOAL  2 - 1  ·  YOUR TEAM` (or OTHER TEAM), `REPLAY  2 - 1` or
  `FULL TIME  2 - 1`, and the action shows GET READY, GOAL, REPLAY or
  FULL TIME.
- Home You card: `Potassium  ·  PC  ·  v4.49.0  ·  Matches 12  ·  Mode
  SOCCAR  ·  Map STANDARD` (the current arena from ClientState.arenaId).
- Home Mutators card: adds Car bumps, Ball cube / Ball puck, Seek and
  Goal lock when those mutators are on.
- Toasts: `30 SECONDS  push for the goal` and `10 SECONDS  last push`
  once per match, and `FORFEIT VOTE  1/2  ·  open the menu to vote` when
  a teammate starts a forfeit vote.
- Queue status: `leader queued` when the party leader started the search.

## Ping jitter, rank notes, profile stats and Shot Trainer acts (4.48.0)

- Home Server card: `Players 8  ·  Ping 42 ms  ·  Jitter 18 ms  ·  FPS 60
  / 58  ·  Boost used 18  ·  Running 12m 04s`. Jitter is the spread of
  the game's snapshot window (ClientState.jitterWindow, 12 samples).
- Mini HUD: the ping text turns orange when ping is over 120 ms or jitter
  is over 60 ms.
- Home Game profile card: `Win streak 3  ·  48 matches  ·  30 wins  ·
  120 goals  ·  40 assists  ·  25 saves  ·  210 shots` (profile.stats).
- STATS toasts: rank results add the new MMR total with the change
  (`MMR  1459  +18`) and the loss notes (`LOSS REDUCED  teammate left`,
  `UNDERDOG BONUS`, `LOSS REDUCED  top scorer`, `LOSS REDUCED  top
  scorer, lower rated team`, `LOSS REDUCED  lower rated team`).
- Train Shot Trainer: a hit is confirmed by the touch check, a goal, or
  the game's own act event for the shot (aerial, fliphit or powershot).

## Fallback

If WindUI cannot be loaded, `fallbackUI` builds a 320 x 74 notice in the top
right: charcoal box, orange bar, title with the version, the message "UI
library failed to load. The bot is still running. Press End to unload." and
an UNLOAD button. Every UI setter becomes a no-op and `notify` writes the
text into the notice, so the bot keeps running.

## No rewards toast, freeplay reset hint and coach render (4.66.0)

- Stats render Coach card: second mono line `event pts 190  ·  dodges 4  ·
  power 2  flip 5` under the score line, then the TIP line. Card height
  42 -> 54, page height unchanged (stats margin 25 -> 13).
- Panel Coach line already shows event pts, dodges and power/flip counts;
  the render now matches it.
- Freeplay toast text updated to include the reset hint.

## Load crash fix and runtime diagnostics (4.67.0)

- Home panel: new `Game state` card under the Live card. It shows
  `game ok  ·  session match  ·  state Play  ·  world ok  ·  car ok  ·
  ball -0.5 1.5` and `last error ...` when a step error happened.
- Home render: matching `Game state` card under Live; page height 736 ->
  786.
- About: diag text now includes state phase, overlay, paused, car, ball,
  last error, game line and hook status.

## Game state card polish and party invite toast (4.68.0)

- Home `Game state` card: title now carries the status (`Game state  ·  OK`,
  `Game state  ·  WAIT` or `Game state  ·  ERROR`) and the line drops the
  old `game ok` prefix: `session match  ·  state Play  ·  world ok  ·
  car ok  ·  ball -0.5 1.5`. Extra states: `queue`, `party N`, `tourney`,
  `afk`, `rejoin`, `last error ...`.
- Home render: the card shows the new title and a green OK pill on the
  right; page height stays 786.
- New toast: `PARTY INVITE  <name>` when the game sends a party invite.

## Text pass (4.69.0)

- Toast style: every toast is a short label, two spaces, a short note
  (`OVERTIME  next goal wins`, `NO REWARDS  no toolbox this match`).
  `BAD RUN: AGGRO DOWN` was the odd one out and is now `BAD RUN  aggro
  down`.
- Panel and toast texts checked for typos; README, docs and CHANGELOG
  checked for version 4.68.0 and the new features.

## Aerial Lab card (4.70.0)

- STATS: new `Aerial Lab` section after Reaction time with a paragraph
  card: `hits 5/9  ·  low 2/4  mid 3/4  high 0/1` and `best lead +0.08 s
  ·  games 3`. Empty state: `No aerial tries yet. Turn on AI Brain and
  jump for a high ball.`
- STATS Actions: new `Reset Aerial Lab` button (trash icon) clears the
  bands and the tuned lead and toasts `AERIAL LAB RESET`.
- Stats render: matching `Aerial Lab` card after Reaction time; page
  height 640 -> 686.

## Aerial Lab percent and course toasts (4.71.0)

- STATS `Aerial Lab` card: first line now shows the hit rate in percent:
  `hits 5/9 (56%)  ·  low 2/4  mid 3/4  high 0/1`.
- New toasts: `COURSE  map test run, the bot waits` and `SHOWCASE  the bot
  waits`.
- Game state card: adds `course` and `showcase` when they are open.

## Aerial Lab per band (4.72.0)

- STATS `Aerial Lab` card: second line now shows the tuned lead for each
  band: `lead low 0 s  ·  mid +0.08 s  ·  high 0 s  ·  games 3`.
- Stats render: same line in the `Aerial Lab` card; page height stays 702.

## Bump counter (4.73.0)

- STATS Coach card: second line adds `bumps 2` when the match had bumps.
- Coach render: `event pts 190  ·  dodges 4  ·  power 2  flip 5  ·  bumps 2`.
- New TIP text: `keep space from the rival, you got bumped`.

## Auto Queue connection guard (4.74.0)

- New toasts: `AUTO QUEUE PAUSED  ping 320 ms`, `AUTO QUEUE PAUSED  jitter
  120 ms` and `AUTO QUEUE RESUMED`.
- Live card: shows `QUEUE PAUSED` while Auto Queue waits for a better
  connection.

## Ranked guard toasts (4.75.0)

- New toasts: `RANKED PAUSED  ping 200 ms`, `RANKED PAUSED  jitter 80 ms`
  and `RANKED RESUMED`.
- Live card: `QUEUE PAUSED` also shows while the ranked guard waits.

## Missing field guards (4.76.0)

- Live card: shows `WAITING  game data` when the car or the ball is
  missing for a moment.
- Game state card: the title goes back to `OK` after a short error
  (state.lastError clears on the next good step).

## Session card, setup and queue limit (4.96.0)

- Home Session card: `Stats.sessionLive` adds `kickoffs 4/6` and
  `assists 1` when the session has them (same fields as the saved
  session record). Copy Stats SESSION and Copy Diag `session live`
  show the same text.
- Copy Stats: adds a `SETUP` line (`Stats.setupLine`) and a `WARMUP`
  line when a warmup was done (`Stats.warmupLastText`).
- Queue status card: when Auto Queue reaches its limit, the extra text
  is `AUTO QUEUE 5/5  ·  DONE` (`Stats.autoQueueText` done flag,
  `state.queueLimitHit`).
- Toggles Current Setup card: adds `Ground Only ON/OFF` and
  `Defense Only ON/OFF` to the Setup paragraph.
- Copy Diag: adds `last match ...` (`Stats.lastMatchText`).

## Tilt total, Copy Setup and Coach line (4.97.0)

- All-time tilts: every Tilt Guard pause adds to `Stats.data.tilts`.
  The Copy Stats TILT line adds `  ·  total 5` when the total is over
  zero (`Stats.tiltCopy` 5th arg) and Copy Diag `tilt guard` adds
  `total N`. Reset Stats clears it.
- Toggles: a Copy Setup button under the Current Setup card copies
  `Stats.setupLine(CONFIG)` (toast `SETUP COPIED`).
- Home Session card: adds `mvps 1` when the session has one.
- Copy Stats and Copy Diag: the last Coach text is saved in
  `state.lastCoachTxt`; Copy Stats adds a `COACH` line and Copy Diag
  adds `coach  ...`, with the two Coach lines joined by `  |  `.
- Copy Week Report: the header adds `  ·  T 2` when the 7 days had
  tilt pauses.

## Match history order, assists and Tilt note total (4.98.0)

- Match history and Form card: the panel open render shows the newest
  6 matches first (`Stats.recentMatches(list, 6)`), the same order
  `Stats.summary` uses.
- Match records save `a = assists`; the Match history line adds ` A1`
  and `Stats.lastMatchText` (Copy Last Match, Copy Diag) adds `  A1`
  when the match had assists.
- Toggles Tilt Guard note: `Stats.tiltDesc` adds ` Pauses so far: N.`
  from `Stats.data.tilts`.
- Home Session card: adds `best chain x2` when the session has a
  stall chain.
- Copy Diag: adds `last session ...` from `sessionCopyText` when a
  session was saved.

## Reaction, match line and shot reset (4.99.0)

- Reaction time card: `UI.setReact` uses `Stats.reactText(avg, last,
  log)` (`avg 120 ms  ·  last 100 ms  ·  log 100  120`).
- Copy Stats: adds a `REACTION` line and a `HISTORY` line with the last
  6 matches (`Stats.matchLine` joined by `  |  `). Copy Diag adds
  `reaction ...` and `history ...`.
- Train: a Reset Shot Stats button under the Shot list clears
  `Stats.data.shots`, resets the streak and refreshes the shot card,
  hit rate bar and Shot list (toast `SHOT STATS RESET`).
- Toggles Tilt Guard note: `Pauses so far: N.` also shows when the
  toggle is off.

## Fallback notice, glass mini HUD and toast timing (5.0.0 theme pass)

The 5.0.0 theme stopped at the WindUI panel. The two surfaces that do not
go through WindUI, the fallback notice and the mini HUD, still used the old
charcoal palette and flat shapes, and the renders showed a rounded glass
mini HUD the game did not build. This pass brings them onto the same
midnight indigo glass tokens.

- Shared palette block in `makeUI`: `ACCENT` from `accentColor(CONFIG.accent)`,
  `INDIGO #8B6CFF` (gradient end), `ORANGE #FF7A3D`, `GREEN #2BD576`,
  `BG #0A0E1A`, `PANEL #131A2E`, `BUTTON #1C2646`, `LINE #283456`,
  `TEXT #F4F7FF`, `MUTED #9CA8C8`. The pure helpers hang off the existing
  `ACCENTS` table (`ACCENTS.seq(c)`, `ACCENTS.toastDuration(text)`,
  `ACCENTS.toastLine(text, max)`) so they add no top-level locals; the main
  chunk is at Luau's 200-register limit. `ACCENTS.seq(c)` builds the
  blue-violet gradient used by both surfaces.
- Fallback notice (`fallbackUI`): 336 x 100 card, r12 corners,
  `ClipsDescendants`, `#283456` outline, 3 px r1.5 accent bar and 20 x 20 r6
  brand tile with gradient and `W` in `#F4F7FF`, heading in `#F4F7FF`, note
  in `#9CA8C8`, orange r7 `UNLOAD` button with `#0A0E1A` text. A separate
  toast line at the card bottom shows the last notification; the failure
  note is no longer overwritten by toasts.
- Mini HUD: `#0A0E1A` fill, r9 corners, `#283456` outline, clipped; 3 px
  accent bar at x=2 (`y 2..26`), gradient brand tile at x=8, separators at
  x=79 and x=125, FPS at x=32, ping at x=82, W-L (or tilt clock) at x=128,
  streak right-aligned to x=212, close at x=226. Hovering the strip swaps
  fill to `#131A2E`; hovering x lifts it to `#F4F7FF`. The Accent dropdown
  recolors both gradients, not just the flat background.
- Toasts: pure helper `ACCENTS.toastDuration(text)` = 2.2 s up to 32
  characters, +0.03 s per extra character, capped at 4.2 s; `notify` passes
  it to `WindUI:Notify.Duration`. Pure helper `ACCENTS.toastLine(text, max)`
  collapses whitespace and caps at `max` (default 56) plus `...` for the
  fallback toast line.
- Renders: `tools/render_ui4.py` mini HUD redrawn to match the live strip
  (same fill, separators, x offsets) and a new `ui-v4-fallback.png` renders
  the fallback card. All renders regenerated into `docs/renders/`.
- Tests: `tools/func_test.py` adds 10 checks for `ACCENTS.toastDuration` /
  `ACCENTS.toastLine`; `tools/ui_mount.py` records every `Instance` with parent
  links and asserts the mini HUD glass tokens, gradients, separators and
  accent-change propagation, toast durations for short/long/capped lines,
  and the fallback card structure, colors, preserved note and toast line
  (good, bad, whitespace collapse, cap).
## Autonomous agent (5.1.0)

- Home: new section **Agent** after Session with an Agent card. The card
  text comes from `Stats.agentLine(CONFIG.agent == true, Stats.data.agent)`
  and updates through `UI.setAgent(txt)` (step loop, 1 s throttle).
- Toggles: new **Agent** toggle after AI Brain (`bot` icon, default off,
  saved to disk). `UI.syncConfig` re-syncs toggles, sliders, dropdowns,
  Live and Setup after the agent changes a setting.
- Stats: new **Reset Agent** button after Reset Stats (clears
  `Stats.data.agent` and the pending decision, toast `AGENT RESET`).
- Copy Stats adds the agent line; Copy Diag adds `agent ...`.
- Renders: Home adds the Agent card, Toggles adds the Agent toggle, About
  Backup adds Reset Agent. PAGE_H: home 924, toggles 742, about 769.

## Agent surfaces glass pass (5.6.0)

- Home Agent card: midnight-indigo glass card with a purple edge and an
  `AGENT` pill in the header. The title stays purple `#B06CFF`; the desc
  line is purple when the agent is ON and falls back to muted `#9CA8C8`
  when OFF. `paintAgent` runs on first mount, on the Agent toggle, on
  Reset Agent and on every `UI.setAgent(txt)` refresh. Card text is
  unchanged.
- Toggles Agent row: purple `AGENT` tag pill, purple icon and switch ring,
  purple switch when ON; the ON/OFF thumb and description still read
  clearly against the panel.
- Stats Reset Agent button: purple `#B06CFF` (was orange), still right
  after Reset Stats.
- AGENT notifications: `notify` checks for an `AGENT` prefix and sends
  `Title = "Sidestrike Wraith  ·  Agent"`, `Icon = "bot"`, `Duration = 3.2`;
  other toasts keep the check/alert icon and 2.2 s duration. Content is
  untouched.
- Queue status card: when `setQueueStatus` receives text containing
  `AGENT HOLD `, the title and desc switch to purple; the next normal
  status restores title `#F4F7FF` and desc `#9CA8C8`.
- Renderer: `PURPLE`, `PURPLE_DIM`, `PURPLE_EDGE` added; Home Agent card
  gets the purple glass/pill, Toggles Agent row gets purple accent/tag,
  Queue status shows the AGENT HOLD strip, and Reset Agent now renders
  in Stats where the live button lives (removed from About). PAGE_H:
  stats 1010, about 736. All page PNGs regenerated in `docs/renders`.
- `ui_mount`: Paragraph mock now exposes `ParagraphFrame.UIElements`
  Title/Desc; new assertions cover the Agent card pill + ON/OFF colors,
  toggle purple tag and state painting, Reset Agent color, AGENT vs plain
  toast styling, and queue AGENT HOLD paint/clear.
