# Panel design: Wraith UI

The panel is **Wraith UI**, the hand-made match sheet library in this repo
(`wraith-ui.luau`). The script downloads it from the release tag
(`v5.8.0/wraith-ui.luau`), with a jsDelivr mirror.

Look: a printed match sheet. Cream paper, black ink, thin rules and one
accent block. Sharp corners, no glass, no gradients, no icon font. The type
does the work.

## Why not a UI library

Up to 5.6.0 the panel ran on WindUI (Footagesus, MIT). It worked, but it
looked like every other script panel: indigo glass, rounded cards, the same
icon set. 5.7.0 dropped the dependency and draws the panel in the repo;
5.8.0 polishes it as a real print sheet:

- one file, no downloads besides the script itself
- the look is ours: paper and ink, not a theme on top of a template
- the whole palette is five tokens, so a new accent repaints the panel
- the library has its own mount test (`tools/ui_lib_test.py`, 72 checks)

## Palette

| Token | Value | Use |
|---|---|---|
| Paper | `#F3EEE3` | window background, input rows |
| Card | `#FBF8F0` | cards, toggles, sliders, dropdowns |
| Ink | `#191712` | headings, titles, the W mark, primary buttons, active tab |
| Soft | `#6C6557` | descriptions, section labels, footer, idle tabs |
| Rule | `#CFC5B0` | 1 px hairlines, card edges, ruler ticks, ledger margin |
| Accent | `#4D9FFF` (Blue, default) | the accent block, active tab bar, section squares, on switches, progress fill |
| Good | `#1F8A4C` | good toasts |
| Bad | `#C63A1F` | danger buttons, bad toasts |

Accent choices (Tune > Accent): Blue `#4D9FFF`, Orange `#FF7A3D`, Green
`#2BD576`, Purple `#B06CFF`. `WraithUI:AddTheme` stores the theme and
`WraithUI:SetTheme("Wraith")` repaints every bound part, including the
stateful bits (toggle labels, dropdown rows, tabs, section squares).

## Type

| Font | Where |
|---|---|
| Oswald | window title, tab labels, section labels (tracked caps), titles, buttons |
| Roboto Mono | descriptions, values, chips, toasts, footer, tab index numbers |
| Special Elite | the W in the brand mark |

Roblox has no letter spacing, so tracked labels put a space between letters
(`H O M E`).

## Layout

- **Top bar** (46 px): ink square with the W mark and a 2 px accent strip,
  the title, the author line (`v5.8.0 free no key`), the version tag chip
  (ink block with an accent edge) and two window buttons (`–` and `×`) that
  invert to ink on hover. The bar is the drag handle.
- **Tab strip** (34 px): tabs sit side by side, each with a small mono sheet
  index (`01`..`07`) and tracked caps title. The active tab is an ink block
  with paper text, an accent number and a 3 px accent bar under it; the rest
  are soft and darken on hover. A rule runs under the strip.
- **Body**: one scrolling page per tab. Pages use a vertical list with 8 px
  gap and 14 px side padding; card inner padding is 10 px. A 1 px ledger
  margin runs down the left side of the page.
- **Crop marks**: small ink ticks at the four corners, like a printed sheet.
- **Foot**: `WRAITH  ·  MATCH SHEET  ·  SIDESTRIKEWRAITH` on the left and
  the sheet index on the right (`01 / 07  ·  LIVE STATUS`), updated when the
  tab changes.
- **Shadow**: a hard offset sheet behind the window (`Ink` at 0.82
  transparency, +5 px), like a page dropped on the desk.

`–` and `×` both close the panel; the script's `OnClose` switches to the
mini HUD, so the bot never loses its status strip.

## Widgets

| Widget | Look |
|---|---|
| Section | 4 px accent square, tracked caps label, hairline to the right |
| Paragraph | card with a 3 px ink bar on the left, Oswald title, mono description, optional chips on the title line, optional inline ink buttons (accent on hover) |
| Button | card row with title, description and a `›` that slides on hover; `Variant = "Primary"` is an accent block with paper text; pressed state dims |
| Toggle | card row with title and description, an `ON` / `OFF` mono label and a 40 x 20 switch (rule track, accent + paper knob when on; the knob slides) |
| Slider | card row with title, value readout (accent; whole numbers when `Step` is 1 or more), description and a 4 px rail with an ink handle, 5 ruler ticks; drag or click on the rail, the handle turns accent while dragging |
| Dropdown | card row with the current value and `▾` / `▴`; click opens a paper list under the row with a `▸` marker on the selected option and an ink hover row |
| Keybind | card row with an ink chip; click the chip, it turns accent and says `PRESS KEY`, press any key |
| ProgressBar | card row with title, accent percent on the right, description, an accent fill and 5 ruler ticks |
| Dialog | ink scrim over the sheet, paper card with an accent top bar, title, text and buttons; the card settles in on open |
| Toast | paper slip at the top right with a 3 px accent (or bad) side bar, a title rule and the text; leaves after `Duration` |

Hover and press states use `TweenService` when it is there (toggle knob,
button chevron, dialog settle) and set the end state right away in the mount
tests, which have no tween service.

## API

The shape is the one the panel code already calls:

```lua
WraithUI:AddTheme({ Name = "Wraith", Accent = ..., Paper = ..., ... })
WraithUI:SetTheme("Wraith")
WraithUI:Notify({ Title = ..., Content = ..., Icon = ..., Duration = ... })
local win = WraithUI:CreateWindow({ Title = ..., Author = ..., Folder = ..., Size = ... })
win:Tab({ Title = ..., Desc = ... })   -- Tab:Section, Paragraph, Button, Toggle,
                                       -- Slider, Dropdown, Keybind, ProgressBar
win:Tag({ Title = ... })
win:Dialog({ Title = ..., Content = ..., Buttons = { { Title, Variant, Callback } } })
win:SetUIScale(1)
win:Close() / win:Open() / win:OnClose(fn) / win:OnOpen(fn) / win.Closed
```

Elements keep the WindUI method names the script uses: `Set`, `Select`,
`Refresh`, `SetTitle`, `SetDesc`, `GetValue`. Paragraphs expose
`ParagraphFrame.UIElements.Title` and `.Desc` (the Agent card paints them).

## Mini HUD and fallback

The mini HUD strip and the fallback notice (shown when the library cannot
be downloaded) use the same palette: paper strip, ink edge, 4 px accent
block, ink brand tile with the W, mono labels.

## Tests

- `tools/ui_lib_test.py`: mounts `wraith-ui.luau` in a mock Roblox sandbox
  and fires every widget, plus tab positions, footer sheet index, crop marks,
  toggle labels, slider/dropdown/keybind states, ruler ticks and theme
  repaint (72 checks).
- `tools/ui_mount.py`: mounts the whole `makeUI()` panel with the library
  mock and checks the mini HUD, the fallback card, the theme, every tab
  callback and the Badges card / Copy Badges / Copy Stats / Copy Progress
  lines.
- `tools/render_ui5.py`: draws the Home page, the Stats page and the mini
  HUD to `docs/renders/ui-v5-*.png`.
- `tests/check.py` runs both, parses and compiles `wraith-ui.luau`, checks
  the library needles and the loader pin.
