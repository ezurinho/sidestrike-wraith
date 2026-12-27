# Changelog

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
