# Games — Lua & LÖVE2D Game Collection

[[https://img.shields.io/badge/Play%20on-itch.io-FA5C5C?logo=itch.io&logoColor=white]](https://pansuriyaforamben.itch.io/)
[[https://img.shields.io/badge/Engine-L%C3%96VE2D%2011.4%2B-EA316E?logo=lua&logoColor=white]](https://love2d.org/)
[[https://img.shields.io/badge/License-MIT-blue.svg]](LICENSE)
[[https://img.shields.io/badge/Contributions-Open%20(Approval%20Required]-brightgreen.svg)](CONTRIBUTING.md)

A curated collection of games and interactive simulations built with **Lua**, **LÖVE2D**, and **HTML5 Canvas** by **Foramben Rasikbhai Pansuriya**.

Play published builds and browser editions on **[itch.io](https://pansuriyaforamben.itch.io/)**.

## Projects

| Project | Description | Tech Stack | Play / Source |
| :--- | :--- | :--- | :--- |
| **[SNAKEVERSE](SNAKEVERSE-Source/)** | Flagship neon cyberpunk snake arcade (v2.2) featuring 4 Classic modes, a 5-world Campaign with boss encounters, 5 Challenge scenarios, deterministic Offline Daily Runs, 7 unlockable skins, and 12 achievements. | Lua, LÖVE2D 11.4+, HTML5 Canvas & Web Audio | [Play on itch.io](https://pansuriyaforamben.itch.io/snakeverse) · [Source](SNAKEVERSE-Source/) |
| **[Cosmic Snake](SnakeGame/)** | Galactic-themed arcade snake featuring a dynamic gradient snake, starry particle background, high-score tracking, and sound effects. | Lua, LÖVE2D | [Play on itch.io](https://pansuriyaforamben.itch.io/cosmic-snake-a-galactic-adventure) · [Source](SnakeGame/) |
| **[AI-Dungeon-Maze](AI-Dungeon-Maze/)** | Procedurally generated dungeon maze with keyboard navigation and modular pathfinding/AI architecture. | Lua, LÖVE2D | [Source](AI-Dungeon-Maze/) |
| **[LuaParticleSim](LuaParticleSim/)** | Real-time interactive particle physics simulation with randomized velocities, colors, edge collisions, and fade-out lifecycle. | Lua, LÖVE2D | [Source](LuaParticleSim/) |

## Getting Started

### Prerequisites

- Install **[LÖVE2D](https://love2d.org/)** (v11.4 or v11.5 recommended) and ensure `love` is available in your system `PATH`.
- To play **SNAKEVERSE** without installing LÖVE2D, open `SNAKEVERSE-Source/web/index.html` in any modern browser or play directly on [itch.io](https://pansuriyaforamben.itch.io/snakeverse).

### Running Locally

```bash
git clone [https://github.com/pansuriyaForam/Games.git](https://github.com/pansuriyaForam/Games.git)
cd Games

Run any project by passing its directory to `love`:

```
# SNAKEVERSE (v2.2)
```
love SNAKEVERSE-Source
```

# Run SNAKEVERSE automated test suite
```
love SNAKEVERSE-Source --test
```

# Cosmic Snake
```
love SnakeGame
```

# AI-Dungeon-Maze
```
love AI-Dungeon-Maze
```

# LuaParticleSim
```
love LuaParticleSim
```

### Contributing 
This repository is open to community contributions, including bug fixes, gameplay enhancements, new levels/modes, documentation improvements, and new Lua/LÖVE2D projects.

All contributions require maintainer review and explicit approval before merging. Direct pushes to `main` are not permitted. Please read CONTRIBUTING.md and CODE_OF_CONDUCT.md before opening an issue or Pull Request.

### License
This repository is licensed under the MIT License — see LICENSE for details. Third-party asset attributions for SNAKEVERSE are listed in SNAKEVERSE-Source/THIRD_PARTY_LICENSES.txt.

## Links
This repository is licensed under the MIT License — see LICENSE for details. Third-party asset attributions for SNAKEVERSE are listed in SNAKEVERSE-Source/THIRD_PARTY_LICENSES.txt.

#### 2. `CONTRIBUTING.md` (Root — new)

# Contributing to `pansuriyaForam/Games`

Thank you for your interest in contributing! This repository is open for community contributions, and all Pull Requests are reviewed and merged **only after explicit approval by the repository maintainer (`@pansuriyaForam`)**.

## Approval & Governance Policy

- **Maintainer approval is required:** Every Pull Request targeting `main` must be reviewed and approved by `@pansuriyaForam` before it can be merged.
- **Discuss major changes first:** Before implementing large gameplay changes, new game projects, or architectural refactors, open a Feature Request issue so we can align on scope and design.
- **Maintainer discretion:** To keep the repository consistent, clean, and maintainable, PRs that do not align with project quality standards or gameplay direction may be requested for revision or declined.

## How to Contribute

1. **Fork the repository** on GitHub.
2. **Clone your fork locally:**
   ```bash
   git clone [https://github.com/](https://github.com/)<your-username>/Games.git
   cd Games