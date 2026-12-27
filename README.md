# Sidestrike Wraith

Free auto play script for **Sidestrike Soccer** on Roblox. No key, no ads, no window.

## What it does

- **Auto play**: drives, jumps, boosts and flips into the ball.
- **Auto keeper**: blocks and clears the ball when it comes to your goal.
- **Auto shot aim**: looks at the keeper and aims at the open post.
- **Auto queue**: finds the next match by itself, even after a win or a loss.
- **Human-like timing**: smooth stick, small noise, short random pauses.

## How to use

1. Open **Sidestrike Soccer** in Roblox.
2. Open **Potassium** and paste this line in the console box:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/ezurinho/sidestrike-wraith/main/loader.luau"))()
```

3. Press **Execute**.

The loader always downloads the newest version, so you only paste it once.

## Files

- `loader.luau` - short loader for Potassium.
- `sidestrike.luau` - the full script.

## Settings

At the top of `sidestrike.luau` there is a `CONFIG` table:

```lua
local CONFIG = {
	enabled = true,
	autoPlay = true,
	autoQueue = true,
	preferredSize = 2,
	aim = "auto", -- "auto" | "low" | "high"
}
```

## Stop it

Run `getgenv().SidestrikeWraith.stop()` in Potassium.

## Note

Use only on your own account. You are responsible for what you do with it.

## License

MIT
