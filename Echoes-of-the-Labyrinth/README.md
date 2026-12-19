# Echoes of the Labyrinth

> **Status:** Active Development — Phase 2 Foundation (Playable Core)

A procedural labyrinth exploration game built with **Lua** and **LÖVE2D**, evolving from an earlier maze prototype into a modular, testable architecture.

More published games and playable builds: **[itch.io](https://pansuriyaforamben.itch.io/)**

## Current Features (Phase 2 Foundation)

- **Procedural Maze Generation:** Iterative DFS recursive backtracker with odd-dimension enforcement (sealed 1-tile outer walls) and optional braiding (`braidFactor`).
- **Guaranteed Solvability:** BFS distance mapping from spawn ensures every generated maze is solvable and places the goal meaningfully far from the start.
- **3 Size Presets:** Switch on the fly between Small (`15×11`), Medium (`21×15`), and Large (`31×21`).
- **Responsive Movement & Physics:** Normalized cardinal/diagonal movement, axis-separated smooth wall sliding, and clamped `dt` to prevent wall tunneling.
- **Smooth 2D Camera:** Exponentially smoothed follow camera that centers small mazes and clamps cleanly to maze bounds on larger maps.
- **Automated Verification:** Built-in Phase 2 test suite (`tests/phase2_tests.lua`) covering maze generation, solvability, movement, wall sliding, and camera behavior.

## Controls

| Key | Action |
| :--- | :--- |
| `WASD` / `Arrow Keys` | Move |
| `1` / `2` / `3` | Switch maze size (Small / Medium / Large) |
| `R` | Generate a new maze |
| `Enter` | Start next maze after clearing |
| `Esc` | Quit |

## Running Locally

Requires **[LÖVE2D](https://love2d.org/) 11.4+**:

```bash
cd Echoes-of-the-Labyrinth
love .