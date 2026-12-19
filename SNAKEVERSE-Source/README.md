# SNAKEVERSE — A Neon Arcade Adventure (v2.2)

**SNAKEVERSE** is a neon cyberpunk arcade game built with **LÖVE2D (Lua)** and accompanied by a self-contained **HTML5 Canvas Web Edition** (`web/index.html`). It expands classic grid-based snake gameplay with a 5-world Campaign, multi-phase Boss Encounters, 5 Challenge scenarios, an offline deterministic Daily Challenge, power-ups, unlockable skins, and achievements.

## Implemented Features

- **Classic Modes (4)**: `EASY`, `NORMAL`, `HARD` (clear Level 10 for Victory), and `ENDLESS` (infinite high-score run) with BFS-verified non-dead-end obstacle generation.
- **Campaign Mode (5 Worlds)**:
  1. *World 1: Neon City* — Learn the flow of the grid.
  2. *World 2: Cyber Forest* — Weave through living neon barriers.
  3. *World 3: Crystal Cavern* — Boss Encounter vs. **Prism Warden**.
  4. *World 4: Digital Abyss* — Endurance under pressure (no-shield rule).
  5. *World 5: Final Arena* — Final Boss vs. **Neon Overlord**.
- **Challenge Mode (5 Scenarios)**: *Time Attack*, *Endurance Survival*, *Limited Space* (18x12 arena), *Obstacle Rush*, and *Pure Arcade (No Power-Ups)*.
- **Offline Daily Challenge**: Deterministic date-seeded challenge (`YYYY-MM-DD`) that produces the same configuration across both LÖVE2D and HTML5 editions with zero internet dependency.
- **Core Gameplay**:
  - Smooth 60 FPS interpolated movement between grid ticks and a 2-slot direction input queue (prevents 180-degree self-reversal and dropped rapid turns).
  - Tail-safe self-collision (chasing your vacating tail is safe when not growing) and free-cell food spawning.
  - **5 Food Types**: Normal, Golden (rare timed bonus), Speed (Turbo 2x score), Slow (Chill), and Mystery (`?`).
  - **3 Active Power-Ups**: **Shield** (absorbs 1 fatal collision and wraps safely on wall impact), **Magnet** (pulls nearby food toward the head), and **Slow Motion**.
- **Progression & Customization**:
  - **7 Unlockable Skins**: *Classic Green*, *Neon Cyan*, *Electric Purple*, *Golden Snake*, *Fire Snake*, *Rainbow Snake*, and *Cyber Snake*.
  - **12 Achievements** with animated in-game toast notifications (7 Classic + 5 Campaign/Boss/Challenge/Daily).
  - **3 Arena Themes**: *Midnight Neon*, *Cyber Grid*, and *Deep Space*.
  - Local save persistence (schema v4, with automatic migration from earlier saves and legacy `highscore.txt`), lifetime statistics screen, and in-app Reset Game Data option.
- **Audio**: Preserved original sound effects (`eat_food.mp3`, `game_over.wav`) paired with procedural LÖVE2D `SoundData` arcade SFX and ambient neon synthwave music, with independent Music/SFX toggles, volume controls, and mute.

## Supported Platforms

| Platform | Package | Requirements |
| :--- | :--- | :--- |
| **Windows (64-bit)** | `SNAKEVERSE-Windows.zip` | Standalone fused executable (no separate Lua/LÖVE install required). |
| **Linux (x86_64)** | `SNAKEVERSE-Linux-x86_64.tar.gz` | Portable `SNAKEVERSE.AppDir` bundle with LÖVE 11.5, LuaJIT, SDL2, and OpenAL included. |
| **Web (HTML5)** | `SNAKEVERSE-Web.zip` | Any modern desktop or mobile browser (upload directly to itch.io as an HTML5 game, or open `index.html` locally). |
| **Source (Cross-Platform)** | `SNAKEVERSE-Source.zip` | LÖVE2D 11.4+ (works on Windows, Linux, macOS, Android, iOS). |

## Installation & Launch

### Windows
1. Extract `SNAKEVERSE-Windows.zip` to a folder (keep all `.dll` files alongside `SNAKEVERSE.exe`).
2. Double-click `SNAKEVERSE.exe` to play.

### Linux (x86_64)
1. Extract `SNAKEVERSE-Linux-x86_64.tar.gz`:
   ```bash
   tar -xzf SNAKEVERSE-Linux-x86_64.tar.gz
   cd SNAKEVERSE-Linux-x86_64
   ```
2. Launch the game:
   ```bash
   ./SNAKEVERSE.sh
   ```
   See `Linux/README-Linux.md` for details and optional single-file AppImage packing instructions.

### Web (HTML5 / itch.io)
- **itch.io**: Upload `SNAKEVERSE-Web.zip`, check **"This file will be played in the browser"**, and save.
- **Local**: Extract `SNAKEVERSE-Web.zip` and open `index.html` in Chrome, Firefox, Edge, or Safari.

### Running from Source
1. Install **LÖVE2D 11.4 or 11.5** from [https://love2d.org/](https://love2d.org/).
2. Extract `SNAKEVERSE-Source.zip`, open a terminal in `SNAKEVERSE-Source/`, and run:
   ```bash
   love .
   ```
3. To run the built-in automated test suites:
   ```bash
   love . --test
   ```

## Controls

| Action | Keyboard | Mouse / Touch |
| :--- | :--- | :--- |
| Move Snake | Arrow Keys or `W A S D` | Swipe on arena or On-Screen D-Pad |
| Navigate Menus | Arrow Keys, `W A S D`, or `Tab` | Click / Tap |
| Confirm / Select | `Enter` or `Space` | Click / Tap |
| Pause / Resume | `P`, `Space`, or `Esc` | Pause button in HUD |
| Restart Run | `R` (during play, pause, game over, or victory) | Restart button |
| Mute / Unmute Audio | `M` | Sound button in HUD |
| Toggle Fullscreen | `F11` | Settings menu |
| Back / Cancel | `Esc` | Back button |

See `Documentation/Controls.md` for complete details.

## Source-Code Structure

```text
SNAKEVERSE-Source/
├── conf.lua                    # LÖVE2D window, HiDPI, and save identity config
├── main.lua                    # Main loop, mode routing, input handling, and --test runner
├── settings.lua                # Grid dimensions, 4 classic modes, and 3 arena themes
├── storage.lua                 # Persistent local save/load (schema v4 + legacy migration)
├── skins.lua                   # 7 unlockable snake skins
├── achievements.lua            # 12 achievements and toast notification queue
├── audio.lua                   # Original SFX + procedural LÖVE2D SoundData synthesizer
├── background.lua              # Ambient neon particles and glowing arena grid
├── particles.lua               # Burst particles and floating score popups
├── eat_food.mp3                # Food collection sound effect
├── game_over.wav               # Game over sound effect
├── src/
│   ├── core/
│   │   ├── display.lua         # Responsive virtual-resolution scaling and scissor mapping
│   │   ├── transition.lua      # Screen fade transitions
│   │   └── utils.lua           # Collision, clamping, interpolation, and HSV helpers
│   ├── entities/
│   │   └── snake.lua           # Interpolated snake, 2-slot input queue, eyes, and abilities
│   ├── world/
│   │   ├── food.lua            # 5 food types, timed spawns, and free-cell placement
│   │   └── obstacles.lua       # BFS-validated non-dead-end obstacle placement
│   ├── campaign/
│   │   └── campaign.lua        # 5 Campaign worlds, objectives, and sequential unlocks
│   ├── challenges/
│   │   └── challenges.lua      # 5 Challenge Mode scenarios and rule evaluators
│   ├── boss/
│   │   └── boss.lua            # Multi-phase Boss Encounter state machine & telegraphs
│   ├── daily/
│   │   └── daily.lua           # Deterministic offline Daily Challenge generator
│   └── ui/
│       ├── components.lua      # Reusable cards, buttons, and keyboard focus system
│       ├── screens.lua         # Menu, HUD, Pause, Game Over, Victory, Skins, Stats, Credits
│       └── phase4_screens.lua  # Campaign, Challenge, and Daily Challenge UI screens
├── tests/
│   ├── phase2_tests.lua        # Core snake, collision, magnet, BFS, and food tests
│   ├── phase3_tests.lua        # Transition, focus, display scaling, and v1 migration tests
│   └── phase4_tests.lua        # Campaign, challenges, boss, daily seed, and v4 migration tests
├── snakeverse-icons/           # Application icons (PNG 16px–1024px and Windows .ico)
└── web/
    └── index.html              # Self-contained HTML5 Canvas + Web Audio Web Edition
```

## Building from Source

1. **Create a `.love` archive** (from inside `SNAKEVERSE-Source/`):
   ```bash
   zip -9 -r SNAKEVERSE.love conf.lua main.lua settings.lua storage.lua skins.lua achievements.lua audio.lua background.lua particles.lua eat_food.mp3 game_over.wav src/ tests/
   ```
2. **Windows Fused Executable**:
   ```cmd
   copy /b love.exe+SNAKEVERSE.love SNAKEVERSE.exe
   ```
   Distribute `SNAKEVERSE.exe` alongside LÖVE 11.5's `.dll` files and `license.txt`.
3. **Linux AppImage**:
   Place `SNAKEVERSE.love` inside a LÖVE 11.5 `AppDir`, set `FUSE_PATH="$APPDIR/SNAKEVERSE.love"` in `AppRun`, and pack with `appimagetool`.

## Credits & Licensing

- **SNAKEVERSE** source code is licensed under the **MIT License** (see `LICENSE`), matching the in-game Credits screen.
- **LÖVE2D** (zlib license) and its bundled runtime libraries (LuaJIT, SDL2, OpenAL Soft, FreeType, libmpg123, and others) are included in the Windows and Linux binary distributions under their respective open-source licenses (see `license.txt` inside each platform package and `THIRD_PARTY_LICENSES.txt` in the source package).

## Known Limitations

See `Documentation/Known-Issues.md` for platform testing status and current limitations.
