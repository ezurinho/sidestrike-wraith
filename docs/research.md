# Research notes (Sidestrike Soccer)

Collected notes from the game updates, the wiki and player guides. Simple English.

## Game updates

- **Update 30 Nov 2026**: match replays / match history; private 3v3; a new 3v3
  rank; ROLL button; optional Jump; "Faster Stalls" (faster stalls).
- **New Year update 26 Dec 2026**.
- The "Faster Stalls" setting means the stall meta is faster now: the bot should
  keep the stall in the fewest ticks and only chain when there is time.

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
- RLSideSwipe Flip Reset wiki: https://rlsideswipe.fandom.com/wiki/Flip_Reset
- RLSideSwipe guides (Aoeah, gamerjournalist, learnrl) linked in mechanics.md
