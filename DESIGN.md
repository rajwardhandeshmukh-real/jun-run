# JUN RUN — design

## Intent
An original side-scrolling platformer (Mario-style mechanics, all-original names, characters and art)
for a TI-Nspire CX II-T calculator. Played by classmates and friends in quick-to-medium rounds.
Colourful. 30+ hand-made levels with hidden easter eggs.

## Goals
- Runs on TI-Nspire CX II-T as a single `.tns` built from one Lua script.
- Preview on the laptop in TI-Nspire CX Student Software 6.3.0 (already installed), which runs the same script.
- 30 hand-made levels (6 worlds x 5) + 1 secret bonus level = 31.
- Each level beatable in ~30-90 s.
- 8 hidden easter eggs, with a found-counter shown on the pause and ending screens.

## Non-goals
- No save/progress (per user). World select replaces it: all 6 worlds open from the title screen.
- No sound (Nspire Lua has none). No reuse of the original game's characters, art or names.

## Anti-goals
- Caricature: hero is Korean via name, colours and outfit; eyes are 1-px dots like any tiny sprite.
- Unfair levels: every gap jumpable, no blind deaths.
- Frame drops on the real calculator: draw only visible tiles.

## Constraints
- Nspire Lua API (`on.paint(gc)`, `on.timer`, `timer.start`, `on.arrowKey`, `on.charIn`, `on.escapeKey`,
  `on.enterKey`, `platform.window:invalidate()`), Lua 5.1-style.
- Screen 318x212. Tiles 16 px, so 13 rows tall.
- No key-held state: movement is driven by key-repeat presses (each press keeps the run "alive" ~6 frames).

## Approaches
1. **Hand-made text-map levels** — chosen by the user. Each level a list of strings; best quality, deliberate easter eggs.
2. Generated levels — rejected: levels feel samey, eggs cannot be placed deliberately.

Platform: Lua was chosen over Python (Nspire Python is too slow for smooth platforming).

## Game
- **Hero:** Jun — red cap with a taegeuk (red/blue) emblem, blue jacket, black hair.
- **Pick-ups:** won coins (100 = extra life); Kimbap (grow big = take one extra hit); Gold Ginseng (8 s invincible, rainbow flash).
- **Enemies:** Blob (walks, stompable), Spiker (walks, NOT stompable), Flapper (flies in a sine wave, stompable),
  Bouncer (hops, stompable).
- **Tiles:** ground, brick (big Jun breaks it), ? block (coin or power-up), hidden block (invisible until bumped),
  spikes, cloud platform (one-way), pipe-style tube, goal flag.
- **Worlds and palettes:** 1 Han River Park (green), 2 Desert (orange), 3 Ice (cyan), 4 Cave (purple),
  5 Sky (pink/blue), 6 Volcano (red/black).
- **Lives:** 5. Game over → title. Beating 6-5 → ending screen with egg count.
- **Controls:** ◀ ▶ (or 4/6) run, ▲ / 8 / enter jump, esc pause/back, on title ▲▼ choose world.

## Easter eggs (8)
1. Konami-style code on the title (▲▲▼▼◀▶◀▶) → rainbow Jun.
2. Hidden block in 1-1 that spells "HI" in coins.
3. Secret tube in 2-3 → secret bonus level 7-1 "Coin Heaven".
4. Climb above the screen top in 3-2 → hidden 1-up row.
5. Fake wall in 4-4 → treasure room.
6. Type "jun" on the title → moon-jump mode.
7. Stand still 10 s on the 5-5 cloud → a smiling sun appears.
8. Tiny credits room behind the 6-5 flag.

## Calls made after review (builder's calls, user can override)
- **OS compatibility:** sprites drawn with `fillRect` only (no `image.new`), plain apiLevel 2.0 calls, so the
  script runs on any CX/CX II OS 3.x+. Install guide tells the user to update the calculator OS if the .tns
  will not open.
- **Egg counter:** counts eggs found since the game was opened (session), title-screen eggs included.
  Game over does not wipe it; closing the document does. Beating 6-5 (from any start) shows the ending.
- **Key repeat:** assume pressing jump stops ◀/▶ repeat. So horizontal speed is kept through the whole jump
  (air momentum), and level gaps are capped at 4 tiles, below the measured max jump of a running start.

## Left to the builder
Exact level layouts, physics numbers, sprite pixel designs, file layout inside `project 1/`.
Test logic (level validation, physics) with a Lua 5.1 stub of the Nspire API on the laptop.
