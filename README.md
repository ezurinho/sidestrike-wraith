# Sidestrike Wraith v4.2.0

Free auto play script for **Sidestrike Soccer** on Roblox. No key, no ads.

## What it does

- **AI brain**: every tick it reads the game (ball, ball speed, path, posts, rival,
  boost, goals, mode) and picks the best action: attack, shoot, aerial, keeper,
  clear, support or stall reset.
- **Mechanics**: ground hit, flip shot (red power shot), aerial flip, double jump,
  air control, speed flip / dash recovery, clear (up field), keeper hold / keeper
  rush, boost control, fast stall / flip reset (one chain only when time is short),
  ladder stall, 360 stall, gold shot, wall / ceiling / ground pinch.
- **Stats**: career panel with wins, losses, win %, streak, goals, saves, avg goals,
  best streak, games per mode, all-time line, last result, live match score and rank,
  last 8 results graph; saved to a local file and with a RESET button.
- **Saved settings**: toggles, selectors and sliders are saved to the same local file
  and loaded on start (when the executor has `writefile` / `readfile`).
- **Ball prediction**: uses the game's own physics to see where the ball will go.
- **Anticipation**: if an aerial chance is close but not ready yet, it sets up under the
  ball first (SETUP) and only then jumps and flips.
- **Auto shot aim**: looks at the keeper and aims at the open post.
- **Keeper**: stays between the ball and the goal, jumps and clears when needed.
- **Modes**: 1v1, 2v2, 3v3, casual and ranked; also hoops, heatseeker,
  volleyball and snow day use the real goal shape. In 2v2 / 3v3 it rotates
  and supports a teammate that is closer to the ball.
- **Auto queue**: queue mode, size and type (casual / ranked) are chosen in the panel.
- **Humanizer**: reaction delay 150-300 ms, stick tremor, random missed jumps,
  real pauses, rate limits (no remote spam). Level: low / normal / high.
- **Rank presets** (real ladder names): Unranked, Hyperdrive II, Hyperdrive III,
  Apex I, Apex II, Apex III and Rush Legend. Each preset sets reaction, fail rate,
  precision, allowed mechanics, aggression, stick power and stick speed.
- **Panel**: in-game UI with toggles (Auto Play, AI Brain, Auto Keeper, Aim At Post,
  Auto Queue, Humanizer, Sounds, Training), selectors (Queue Mode, Team Size, Queue Type,
  Legit Level, Rank Preset) and sliders (Stick Power, Stick Speed).
  Hide / show with `RightShift` (or the `–` button). Drag it by the title.
- **Low power**: if FPS drops below 28 the loop slows down and predicts less often.

## Look

Sticker-arcade HUD: cream paper, thick ink borders, hard shadows, lime / pink /
cyan stickers, Bangers titles. Tabs AUTO / QUEUE / TUNE / STATS with cascade
entrance, sliding toggles with a stretchy knob, rotating slider thumbs, win rate
bar, skewed stat cards, confetti and a shake on a win, soft panel tilt with the
mouse, animated diagonal stripes in the header.

![arcade](docs/renders/ui-v2-arcade.png)

## How to use

1. Open **Sidestrike Soccer** in Roblox.
2. Open **Potassium** and paste this in the console box:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/ezurinho/sidestrike-wraith/main/loader.luau"))()
```

3. Press **Execute**.

The loader always downloads the newest version, so you paste it only once.

## Panel

- RightShift: show / hide the panel.
- LeftShift: turn Auto Play on / off fast.
- A small toast shows WIN / LOSS and the score after every game.
- Drag the header to move it.
- Toggles: Auto Play, AI Brain, Auto Keeper, Aim At Post, Auto Queue.
- Selectors: Queue Mode, Team Size, Queue Type.
- Sliders: Stick Power (40% - 100%) and Stick Speed (20% - 100%).
- Bottom line shows the game state (live score + clock), FPS and ping, and the action
  the brain is doing now. The panel scales down on small screens.

## Stop it

```lua
getgenv().SidestrikeWraith.stop()
```

## Performance

The script is built to stay out of the way of the game:

- One `RunService.Heartbeat` connection with a 30 Hz throttle (`STEP_EVERY`).
- Ball prediction runs only every 8 steps (about 4 times per second).
- No loop for the UI: all panel animations use `TweenService` and events.
- No instance is created inside the loop.
- All game reads and the main step are wrapped in `pcall`.
- If the game is not loaded (lobby, menu, no match) it sends nothing.
- `getgenv().SidestrikeWraith.stop()` disconnects everything and removes the panel.

## Actions shown in the panel

`IDLE`, `LOBBY`, `QUEUE`, `CHASE`, `ATTACK`, `SUPPORT`, `SETUP`, `FLIP SHOT`,
`DRIBBLE FLICK`, `AERIAL`, `CEILING SHOT`, `BOUNCE SHOT`, `BACKBOARD`,
`WALL PINCH`, `CEILING PINCH`, `GROUND PINCH`, `FLY`, `DASH`, `KEEPER`, `STALL`, `PURPLE CATCH`, `RESET`,
`LADDER STALL`, `360 STALL`, `GOLD SHOT`, `WHITE SHOT`, `PURPLE SHOT`,
`PANCAKE KICKOFF`, `FAKE KICKOFF`, `GOLD KICKOFF`, `PAUSE`.

## Tests (local, no game)

```bash
python tests/check.py   # Lua parse + version + feature checks
python tools/sim.py     # offline shot conversion table
```

## Files

- `loader.luau` - short loader for Potassium.
- `sidestrike.luau` - the full script.
- `docs/mechanics.md` - notes on Sideswipe / Sidestrike mechanics and sources.
- `docs/sim-results.md` - offline shot simulator results table.
- `docs/humanizer.md` - humanizer and rank preset values with sources.
- `docs/research.md` - update notes and ranked meta used by the AI.
- `tools/sim.py` - small ballistic simulator for shot tests.
- `tools/render_ui.py` - renders the panel mockups to PNG.
- `tools/play_sim.py` - per-play simulator (touches, goals, saves, boost).
- `docs/renders/` - panel preview images.
- `tests/check.py` - local parse and feature checks (needs `pip install luaparser`).

## Note

Use only on your own account. You are responsible for what you do with it.

## License

MIT
