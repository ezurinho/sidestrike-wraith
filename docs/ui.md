# Panel design: Broadcast Scoreboard

The panel is a live sports broadcast overlay, not a dashboard. It borrows the
grammar of a TV score bug and a stadium scoreboard: flat plates, hairline
rules, condensed italic display type for names and big numbers, mono for
data, and two team colors.

## Why this concept

Sidestrike Soccer is a fast car-soccer game. The panel sits over the match,
so it has to read in one glance: who you are, the score and clock, what the
bot is doing right now, and the numbers that matter. A broadcast score bug
does exactly that: one hero strip with the big facts, then compact lists.

The previous look (dark glass, lime neon, rounded cards, rainbow mode tiles)
was the generic AI default. This one makes specific choices:

- **Flat, not glassy.** Opaque charcoal plates with 1 px hairline rules. No
  blur, no gradients, no glow, no diffuse shadows.
- **Straight corners.** Every block is a rectangle. The only rounded thing
  is nothing: there are no pills and no rounded cards.
- **Two accents, not a rainbow.** Home blue and away orange, plus neutrals.
  Blue means good / home / active; orange means bad / away / stop. The five
  game modes are plain text cells, not colored tiles.
- **Condensed italic display + mono data.** Names, page titles, big numbers
  and feedback use Oswald bold italic (FontFace, with a fallback). Labels and
  data use Roboto Mono. Body notes use Roboto Condensed.
- **Asymmetric hierarchy.** The HOME hero is a score bug: avatar and name on
  the left, clock and action in a separate right cell. Lists are rows with
  hairlines, not a grid of equal cards. STATS is two unequal columns: the
  record and match history on the left, the coach / reaction / stall cards
  on the right.
- **Motion with a job.** Stat numbers count up, bars fill, toggles slide
  120 ms, pages settle 6 px, the toast slides 8 px. Nothing bounces.

## Palette

| Token | RGB | Use |
|---|---|---|
| bg | 9, 11, 14 | panel background, sidebar |
| panel | 17, 21, 26 | rows, cards, header |
| panel2 | 25, 31, 38 | hover, bar tracks, inset |
| line | 42, 50, 60 | hairlines, borders |
| text | 242, 245, 248 | primary text |
| muted | 139, 150, 163 | labels, secondary |
| dim | 90, 100, 112 | notes, hints |
| home | 47, 140, 255 | active, win, good, primary button |
| away | 255, 106, 43 | loss, bad, stop, unload |
| homeDim / homeMid / homeLow | 22, 62, 120 / 28, 84, 160 / 20, 48, 90 | selected row, heat ramp |

## Type

| Role | Face | Sizes |
|---|---|---|
| Display | Oswald Bold Italic | 20-22 (name, clock, shot name), 14-18 (stat values, form tags), 12-13 (feedback, header title) |
| Head | Oswald Bold | 8-12 (labels, buttons, page name, action) |
| Body | Roboto Condensed Medium | 7-8 (notes, hints, catalog names) |
| Mono | Roboto Mono Medium | 6-8 (data rows, values, timers, keys) |

## Layout

- 560 x 420 panel, 34 px header, 104 px sidebar, 456 x 384 content area.
- Header: W mark, SIDESTRIKE WRAITH / page name, MINI, x, UNLOAD.
- Sidebar: text tabs with a 3 px blue marker on the active one.
- HOME: score bug (96 px), SERVER and YOU lists, QUICK ACTIONS and MODE
  strips, FPS / ping line, key hint, FORM strip.
- STATS: win bar, 8 stat cells, rank line, all line, MATCH HISTORY (6 rows),
  RANK GOAL card; right column: rival, coach, reaction card, learned, rank
  history, maps, stall chain trainer, RESET / COPY LAST CLIP / COPY STATS,
  heat row, last clip.
- Mini HUD: 236 x 28 strip with W mark, FPS, ping, W-L, streak and x.

## Motion

- Stat values count up over 240 ms (12 steps of 20 ms).
- Win bar, rank goal bar and shot bar fill over 250 ms (Quad Out).
- Toggle knob and track slide over 120 ms (Quad Out).
- Page switch: the page frame settles 6 px over 150 ms (Quad Out).
- Toast: slides 8 px in 150 ms, holds 2.2 s, slides out 150 ms.
- Panel open: scale 0.97 -> 1 over 160 ms (Quad Out).
- No Back easing, no confetti, no looping decoration.
