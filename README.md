# Lua & LÖVE2D Games

A collection of playable games and interactive experiments built with **Lua** and **[LÖVE](https://love2d.org/)**. The repository includes arcade gameplay, procedural generation, pathfinding, progression systems, and a small real-time particle simulation.

The projects are maintained independently and can be run from their own directories.

## Projects

| Project | Description | Runtime |
| --- | --- | --- |
| [SNAKEVERSE](SNAKEVERSE-Source/) | Neon-themed snake arcade game with classic modes, campaign worlds, boss encounters, challenges, deterministic daily runs, unlockables, achievements, and local save data. Includes a standalone HTML5 edition. | LÖVE 11.4+ or a modern browser |
| [Echoes of the Labyrinth](Echoes-of-the-Labyrinth/) | Procedurally generated maze exploration game. Uses iterative depth-first maze carving, breadth-first search for reachability and goal placement, collision-aware movement, and a camera. | LÖVE 11.4+ |
| [Cosmic Snake](SnakeGame/) | A compact, classic snake game with a cosmic background, score persistence, sound effects, and particle feedback. | LÖVE |
| [Lua Particle Simulation](LuaParticleSim/) | Interactive particle experiment with randomized motion, edge bouncing, color variation, and fade-out. | LÖVE |

## Getting started

### Requirements

- Git
- [LÖVE 11.4 or newer](https://love2d.org/) for the Lua games
- A modern browser for the SNAKEVERSE web edition

Confirm that LÖVE is installed and available on your command line:

```bash
love --version
```

### Clone the repository

```bash
git clone https://github.com/pansuriyaForam/Games.git
cd Games
```

### Run a project

Run each game from the repository root by passing its directory to LÖVE:

```bash
love SNAKEVERSE-Source
love Echoes-of-the-Labyrinth
love SnakeGame
love LuaParticleSim
```

To play SNAKEVERSE in a browser, open [SNAKEVERSE-Source/web/index.html](SNAKEVERSE-Source/web/index.html), or use the published [itch.io page](https://pansuriyaforamben.itch.io/snakeverse).

## Controls

### SNAKEVERSE

| Action | Keyboard |
| --- | --- |
| Move | Arrow keys or W/A/S/D |
| Navigate menus | Arrow keys, W/A/S/D, or Tab |
| Confirm | Enter or Space |
| Pause / resume | P, Space, or Esc |
| Restart run | R |
| Mute audio | M |
| Fullscreen | F11 |

SNAKEVERSE also supports pointer and touch controls in its web edition. See [the full controls reference](SNAKEVERSE-Source/Documentation/Controls.md).

### Echoes of the Labyrinth

| Action | Key |
| --- | --- |
| Move | W/A/S/D or arrow keys |
| Select maze size | 1 (Small), 2 (Medium), 3 (Large) |
| Generate a new maze | R |
| Continue after winning | Enter |
| Quit | Esc |

### Cosmic Snake

Use the arrow keys to steer. Press Enter on the title screen to start and R to restart after a run ends.

### Lua Particle Simulation

Hold the left mouse button to emit particles at the pointer.

## Project structure

```text
Games/
├── .github/                     # Issue and pull request templates
├── Echoes-of-the-Labyrinth/     # Procedural maze game
│   ├── src/
│   │   ├── core/                # Camera
│   │   ├── entities/            # Player movement and collision
│   │   └── world/               # Maze generation and queries
│   └── tests/                   # Phase 2 test suite
├── LuaParticleSim/              # Particle simulation
├── SNAKEVERSE-Source/           # Main arcade game and browser edition
│   ├── src/                     # Gameplay systems and UI modules
│   ├── tests/                   # Phase-based test suites
│   ├── Documentation/           # Controls and known limitations
│   └── web/                     # Self-contained HTML5 edition
├── SnakeGame/                   # Earlier Cosmic Snake implementation
├── CODE_OF_CONDUCT.md
├── CONTRIBUTING.md
├── LICENSE
└── README.md
```

## Tests

The two projects with built-in automated suites can be tested with LÖVE:

```bash
love Echoes-of-the-Labyrinth --test
love SNAKEVERSE-Source --test
love SnakeGame --test
```

Both commands return a non-zero exit status when their test runner reports a failure. The suites cover selected gameplay and utility behavior; they are not exhaustive end-to-end tests of every screen, platform, or browser interaction.

A GitHub Actions workflow also checks Lua syntax across the repository before running these suites on pushes and pull requests.

## Development notes

See [AUDIT.md](AUDIT.md) for the current audit findings, regression coverage, and remaining manual checks.

- Each game owns its configuration and runtime entry point; run it from the repository root as shown above.
- Keep gameplay rules separate from rendering and input where the existing project architecture supports it.
- Prefer deterministic tests for algorithms and state transitions.
- Do not commit generated archives, local save data, editor state, or build output.
- SNAKEVERSE's third-party asset and runtime attributions are documented in [THIRD_PARTY_LICENSES.txt](SNAKEVERSE-Source/THIRD_PARTY_LICENSES.txt).

## Contributing

Bug reports, focused fixes, documentation improvements, and well-scoped gameplay enhancements are welcome. Please read [CONTRIBUTING.md](CONTRIBUTING.md) and [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md) before opening a pull request.

## License

The repository's original code is distributed under the MIT License; see [LICENSE](LICENSE). SNAKEVERSE also includes a third-party attribution inventory. Check the relevant notices before redistributing bundled assets or runtime components.

## Author

**Foram Pansuriya**

- GitHub: [@pansuriyaForam](https://github.com/pansuriyaForam)
- itch.io: [pansuriyaforamben](https://pansuriyaforamben.itch.io/)
