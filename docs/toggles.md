# Toggles and controls

All controls are saved to disk and loaded on start. Defaults are safe: only
Auto Play and Auto Keeper are on.

## Toggles page

| Control | Default | What it does |
|---|---|---|
| Auto Play | ON | Master switch. Off = the bot sends nothing. |
| Auto Keeper | ON | When the ball is heading to your goal, move to the ball's crossing point 2.5 m in front of the goal and block it. Jumps with boost only when the ball's height is reachable. The goal line is signed per side, so both teams defend the right goal. |
| AI Brain | OFF | Advanced play: aerials, flip shots, dashes, kickoff plays, stalls, pinches, wall pinch, shadow defense. Off = simple ground chase and hit. |
| Aim At Post | OFF | Look at the keeper and aim at the open post. Off = aim at the middle of the goal. |
| Learning | OFF | Online bandit that learns which play works in each situation. Needs AI Brain. |
| Humanizer | OFF | Reaction delay, band-limited stick tremor, stick smoothing, reaction hold on big stick changes, random misses, pauses, stall roll delay and stall chain cap. See `docs/humanizer.md`. |
| Ground Only | OFF | Never jump, never boost. |
| Defense Only | OFF | Stay in front of your goal and only defend. |
| Sounds | OFF | Play a short ping on every panel toast (win, loss, goal). |
| Training | OFF | No keeper, no auto queue. Shows a drill score in STATS. |
| Shot Auto Next | OFF | Shot Trainer moves to the next shot in the catalog after 3 hits in a row. |

## QUEUE tab

| Control | Default | What it does |
|---|---|---|
| Auto Queue | OFF | Queue the next match by itself. Backs off (3 s up to 30 s) when the queue does not start. |
| Mode | SOCCAR | soccar, hoops, heatseeker, volleyball, mutators. Snowday is retired. Ranked always uses soccar. |
| Team Size | 2 | 1, 2 or 3 for soccar; 1 or 2 for the other modes. Follows Mode. |
| Type | CASUAL | casual or ranked. Ranked always uses soccar. |
| Queue status | - | Live queue card: wait timer, players waiting or searching, start countdown, party size, players in the selected queue and the saved average wait for this queue (`Avg wait 0:45 (3)`). When idle it shows a tip for the selected mode. In a party, a member waits for the leader instead of queueing (toast `PARTY  waiting for leader`). When the leader queued and you are a follower, the line ends with `leader queued`. A queue with more than one mode shows `MINIGAMES 1V1/2V2` (queue.modes). The party wait line lists up to four member names: `PARTY OF 3 (Ana, Bob, Cy)  ·  waiting for leader`. |
| Ranked ranks | Your rank in every ranked queue from the game profile: `1V1 APEX I  ·  2V2 HYPERDRIVE III  ·  3V3 -  ·  MUTATORS -`. |
| Legit Level | NORMAL | Humanizer strength: low, normal, high. |
| Rank Preset | SAFE | Sets reaction, fail rate, precision, mechanics level, aggression, stick power and stick speed. |
| Profile | SAFE | One click play style: Safe, Aggro, Defense, Farm. |
| Rank Goal | NONE | Target rank for the Rank goal card in STATS: None, Hyperdrive II, Hyperdrive III, Apex I, Apex II, Apex III, Rush Legend. |

## TUNE tab

| Control | Default | What it does |
|---|---|---|
| Stick Power | 85% | Max stick output. Lower = softer turns. |
| Stick Speed | 50% | How fast the stick follows the target. Lower = smoother. |
| Kickoff | Auto | Kickoff used by the bot: Auto (Kickoff Lab best rate), FAKE, GOLD or SIMPLE. A forced kickoff shows in the Kickoff Lab card, the diag line and Copy Stats. |
| Key Auto Play | LeftShift | Key that turns Auto Play on and off. Click SET, then press any key. |
| Key Hide | RightShift | Key that cycles the panel: panel -> mini HUD -> hidden. Click SET, then press any key. |
| Key Mini | F2 | Key that switches between the panel and the mini HUD. Click SET, then press any key. |
| Key Warmup | F3 | Key that starts and stops the warmup. Click SET, then press any key. |
| Drill | FREE | Drill focus for Training: free (normal play), aerial (always try aerials), keeper (always play keeper), stall (always try stall resets, can start from the ground and chains up to 5), attack (never defends), defense (always defends). Works only with Training on. STATS shows the drill score and goals (attack), saves (defense) or the best stall chain and last timing (stall). |
| Game settings | The game's own settings from ClientState.settings: camera, zoom, smooth, side, aim, roll, stick roll, jump boost, effects, low fx, shake, goal fx, music, quick chat, popups, trades and help, plus the audio line (volume, music, goal, pin, match music) and the extras line (goal flashes, freeplay music, lock stick, air roll button). Camera zoom is clamped to 0.8..1.4. Adds the touch controls flag. |
| Export Model | - | Copy the learned model (brain + rival model) to the clipboard. |
| Import Model | - | Load a model from the clipboard. |

Keys are saved per player. If the key you press is already used by another
action, the two actions swap keys. `End` always unloads the script.

## TRAIN tab

| Control | Default | What it does |
|---|---|---|
| WARMUP | - | 2:30 automatic warmup: free play (45 s), catalog shots (60 s, 4 shots x 15 s), stall chain (45 s). Shows a countdown and a summary at the end. Pauses in the lobby and in results. |
| Shot Trainer | OFF | Trains one shot at a time. Turns off Training, the keeper and auto queue, and forces mechanics level 3. A hit counts on the 3.2 m touch check, a goal, or the game's own act event for the shot (aerial, fliphit or powershot). |
| Shot | FLIP SHOT | The shot to train (16 shots in the catalog). |
| Shot card | - | Name, timing, keys, hint, live feedback (READY, GO, HIT!, GOAL!, MISS), hits / attempts, best streak and a hit bar. |
| Catalog | - | 16 shot buttons with saved hits / attempts. Click one to pick it and turn the trainer on. |

## HOME tab

| Control | What it does |
|---|---|
| Live card | Status, action, clock (only when the title has none), score with OT in overtime, profile / AI Brain / keeper line. Between plays the status shows KICKOFF N · score (countdown, never 0), GOAL score · YOUR TEAM / OTHER TEAM, REPLAY score or FULL TIME score, and the action shows GET READY, GOAL, REPLAY or FULL TIME. Private matches show PRIVATE score, tournaments TOURNAMENT score and practice shows PRACTICE. Replay, spectating, test drive, tutorial, freeplay and practice show REPLAY / SPECTATING / TEST DRIVE / TUTORIAL / FREEPLAY / PRACTICE when auto play is off (WATCHING for replay and spectating). While in the queue it shows the queue line. In volleyball the action shows NET POP, SPIKE or LET IT GO. Status PARTY means Auto Queue waits for the party leader. While in results with Auto Queue on, the action shows REMATCH, NEXT MATCH, QUEUE, WAITING FOR HOST, WAITING FOR LEADER or BACK TO BRACKET (same as the game results button). REPLAY shows only while the replay is playing (GOAL during the goal lead). With the pause menu, help or settings open the status shows PAUSED and the action MENU OPEN. |
| Server card | Players, ping, jitter (ms), interp (ms), FPS (average / recent minimum), boost used and running time. Jitter is the spread of the game's snapshot window (ClientState.jitterWindow). The mini HUD ping turns orange when ping is over 120 ms or jitter is over 60 ms. When the game says the net RTT is too high to play (ClientState.netLive and netRtt over 0.3 s), the card shows `Ping 320 ms  ·  Too high to play` and the mini HUD ping shows that RTT in orange. |
| You card | Name, executor, device, version, matches, mode (the live match mode while in a match, else the queued mode) and the current map (Map STANDARD / HOOPS / VOLLEY / CUSTOM from ClientState.arenaId). Adds the profile title (`Title Champion`, profile.title via LocData.title) and `Not saved` when profile.persistent is false. Adds owned and equipped item counts (`12 owned  ·  3 equipped`) and `VIP +25% XP` when profile.perks.shopplus is true. |
| Game profile | Win streak or lost streak, matches, wins with win rate (30 wins (63%)), goals, assists, saves and shots from the game profile (profile.stats). |
| Freeplay | Freeplay state: `Not in freeplay` or `Freeplay  ·  Infinite boost  ·  Goals on` (Normal boost / Goals off). In freeplay with infinite boost the bot skips the boost tank and reserve. |
| Mutators | Active mutators when they differ from the default (Gravity 0.5 · Car 1.2 · Jumps 2), or Standard rules. Flag rules: Car bumps (carCollision), Ball cube / Ball puck (ball shape), Seek (heatseeker ball), Goal lock (no boost or jump inside your goal) and Starter help (mut.starterHelp). |
| Progress card | Level, XP bar, XP Boost, Bolts, Pass Tier (with Premium when the season pass is premium), challenges, session XP and Toolboxes. |
| Form card | Last 6 results with score, MMR change and MVP. |
| Daily card | Today's wins vs the daily goal, losses, goals and the day streak. |

## STATS tab

| Control | What it does |
|---|---|
| Win bar | Win rate of all games. |
| 8 cards | Wins, losses, streak, best streak, goals, saves, avg goals, games. |
| Rank line | Current rank and the last rank change ("was X"). |
| Rank history | Last 5 ranks, oldest to newest ("HYPERDRIVE III > APEX I > APEX II"). |
| All line | All games, session, learned cells, today line. |
| Maps line | Wins and losses per arena (e.g. "standard 12W 3L | hoops 2W 1L"). |
| Rival card | Rival name, roster title and streak, goals conceded, high balls and your wins / losses against that rival (2W 1L). |
| Coach line | Last match report: result and score, goals, saves, aerials hit, stalls and best chain, power shots and flip hits (when the game sends them), shots used, touches, hits and top hit speed (from the game hit event), time out of position, boost spent, and a TIP line. |
| Reaction time | Time from the ball entering 10 m to the first jump, flip, boost or touch: average, last and the last 8. |
| Kickoff Lab | Next goal within 8 s after each kickoff, per kickoff strategy (FAKE, GOLD, PANCAKE, SIMPLE), the best kickoff and how often the bot picks it. Reset Kickoff Lab clears it. |
| Stall chain trainer | Ideal timing (A ~0.2 s + LT), current chain, best chain, last timing in ms, 5 chain bars, feedback (PERFECT, TOO FAST, TOO SLOW, OFF CENTER, PURPLE CATCH, CHAIN xN) and totals. Best chain and total stalls are saved. |
| Rank goal | Current rank and MMR, the goal rank, a progress bar, the progress text (tiers climbed or MMR current / goal) and the games played since the goal was set. Set the goal in QUEUE. |
| Learned cells | How many bandit cells have data ("LEARNED 24 of 96 cells"). |
| Match history | Last 6 matches: W/L/D (blue win, orange loss, gray draw), score, overtime and duration (OT 4:32), goals / saves / stalls, MVP and the MMR change (blue +, orange -). The last 20 are saved. |
| Mode records | Wins and losses per mode across sizes and types (SOCCAR 5W 3L · HOOPS 1W 0L). |
| Match notes | Toasts after a match: toolbox, blueprint, new items, challenges, tournament series (TOURNAMENT series 2-1 · best of 3), private / challenge / tournament / party match, match server (MATCH SERVER  next match), teammate left, forfeit, ended early, bot finished and custom match. Rank results add the new MMR total with the change (MMR  1459  +18) and the loss notes (LOSS REDUCED  teammate left, UNDERDOG BONUS, LOSS REDUCED  top scorer / lower rated team). |
| Overtime toast | OVERTIME next goal wins, once when the match goes to overtime. |
| Clock toasts | 30 SECONDS push for the goal and 10 SECONDS last push, once per match in Play (not in overtime). |
| Forfeit vote | FORFEIT VOTE 1/2 · open the menu to vote when a teammate starts a forfeit vote (once per vote, not after you voted). |
| Goal speed | GOAL 95 km/h · YOUR TEAM (or OTHER TEAM, or YOU when you touched the ball last) from the game goal event, once per goal. Hidden in hoops and volleyball, same as the game HUD. |
| Own goal toast | `GOAL  95 km/h  ·  OWN GOAL` when the scorer slot is not in the roster (scorerSlot 0 or nil). |
| Goal word toast | Hoops shows `BASKET!` and Volleyball shows `POINT!` with the team, YOU, OWN GOAL or scorer name; Soccar keeps `GOAL  95 km/h`. |
| Join gift toast | `JOIN GIFT  <item>` once per join gift (profile.joinGift via LocData.item), or `JOIN GIFT  ready` when the name is not loaded. |
| Lost streak toast | `STREAK LOST  N wins  ·  restore P` once per lost streak value (profile.stats.lostStreak >= 2, price profile.shop.prices.streak_restore). |
| Starter hint toast | `TUTORIAL  not done yet` when profile.tutorialDone is not true, or `TOOLBOX  first one waiting` when the tutorial is done and a toolbox is waiting (profile.openedToolbox, drawTier, crates). |
| Double bolts toast | `DOUBLE BOLTS  ready  ·  P` once per match when profile.stats.doubleBolts > 0 (price profile.shop.prices.double_bolts). |
| Phase toasts | `GO!` when the match phase goes from Countdown to Play; `FULL TIME` when it reaches End. |
| Premium pass toast | `PREMIUM PASS  tier N rewards waiting` once per session when the pass is not premium, still running and tier > 0 (profile.premium, running, tier). |
| Toolbox pick toast | `TOOLBOX  new item`, `TOOLBOX  duplicate` or `TOOLBOX  crate` from the game cratePick event. |
| Save toast | SAVE big block for your own save, SAVE teammate for a teammate and SAVE rival for an opponent, from the game save event. |
| Server notices | NOTICE <text> from the game server and BADGE <text> for badge notices, from the game notice event. |
| Admin announcements | ANNOUNCE Admin: <text> from the game announce event. |
| Reward toast | REWARD XP +120 · BONUS +20 · BOLTS +45 · BOOST +12 · PASS +60 · EVENT +10 · TOOLBOX +1 (or TOOLBOX first win / TOOLBOX daily limit · resets in 5h 12m) · TOOLBOXES +2 · BLUEPRINT +1 · Balance 1250, from the game results. |
| Action stats | Totals from the results screen: shots, power shots, flip hits, aerials and assists (Shots 12 · Power shots 2 · Flip hits 5 · Aerials 3 · Assists 1). |
| Reset | Clear this player's stats, brain, rival model, history, matches, highlights, arenas, rank history, shots, stall, action stats, last session, last warmup and rank goal (click twice). |
| Copy Last Clip | Copy the last three goals / saves / results with their times. |
| Copy Stats | Copy the all-time line, rank, rank history, per-mode records, action stats, game profile record and maps line to the clipboard. |
| Heat row | 6 cells: where the bot touched the ball in the last match (left to right). |

## ABOUT tab

| Control | What it does |
|---|---|
| Last session | Stalls, best chain, goals, saves, shots, minutes, shots used per shot, XP / Bolts / Pass XP / MVP and how many sessions are saved. Saved when you stop the script. |
| Recent sessions | Last 5 sessions newest first: time, W/L, minutes and XP. |
| Copy Session | Copy the last session summary to the clipboard. |
| Copy Diag | Copies a short text dump of what the script sees (session phase, ranked profile fields, rank label / MMR, goal, shots). Also printed on stop. |
| Update check | Compares the version with the repo and shows when a newer version is ready. |
| Copy loader / Copy repo link / Unload | Copy the loader line, copy the repo link, or stop the script. |

## Profiles

| Profile | What it sets |
|---|---|
| Safe | AI Brain off, no aim at post, mechanics 0, aggro 0.50, keeper on, ground play. |
| Aggro | AI Brain on, aim at post, mechanics 3, aggro 1.0, fast stick. |
| Defense | AI Brain on, mechanics 2, aggro 0.35, Defense Only on. |
| Farm | AI Brain on, mechanics 1, Ground Only on, no aim at post. |

## Mini HUD

A compact strip in the top right with the W mark, FPS, ping, W-L and the win
streak. Use it to play without the big panel.

- Header MINI button, the Mini HUD key (default `F2`) or the Hide key
  (default `RightShift`) cycle: panel -> mini HUD -> hidden.
- Click the strip to open the panel again.
- The small x on the strip hides it; the Hide key brings the panel back.

## ABOUT tab (BACKUP)

| Control | What it does |
|---|---|
| Export All | Copy settings and stats as one JSON text to the clipboard. |
| Import All | Read that text back from the clipboard and apply settings and stats. |
| Reset Player | Clear only this player's stats file (click twice). |
