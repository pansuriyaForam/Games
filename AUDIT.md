# Engineering Audit

**Scope:** Repository-level source review and targeted gameplay corrections on `chore/portfolio-readiness`.

This report records the issues found and the checks actually executed. It is not a claim of exhaustive platform, visual, performance, or asset-provenance certification.

## Findings addressed

| Area | Finding | Change |
| --- | --- | --- |
| Cosmic Snake | Food placement used unbounded random retries and could hang when no free cell remained. | Food now chooses from the available cells and returns `false` when the board is full. |
| Cosmic Snake | Moving into the tail's current cell was treated as a collision even when the tail vacated on that same move. | Collision checks can ignore the final body segment for non-growth moves. |
| Cosmic Snake | Movement reset its timer to zero after a tick, discarding elapsed time and causing timing drift. | Movement now uses a fixed-step loop and retains leftover time. |
| Cosmic Snake | Sound effects were read from an implicit global variable. | The main module injects sound sources through `snake.setSounds`. |
| Cosmic Snake | A completely filled board had no explicit completion state. | Filling the last cell now enters a board-cleared victory screen. |
| Cosmic Snake | The project README had an outdated clone path and described controls/features inconsistently with the current source. | Run instructions, controls, structure, and test command have been refreshed. |
| Lua Particle Simulation | Particle velocity included frame delta at creation and then was applied per update, making movement frame-rate dependent. | Velocity is now stored in pixels per second and integrated with `dt`. |
| Lua Particle Simulation | Holding the mouse emitted particles every frame without a limit. | Emission is time-based (40 particles/second) and capped at 1,200 live particles. |
| CI | Cosmic Snake had no automated gameplay regression suite in the workflow. | Added a dedicated test runner and CI step; CI also syntax-checks every Lua source file. |

## Regression coverage

The automated workflow runs:

- Echoes of the Labyrinth: 6 tests
- SNAKEVERSE Phase 2: 7 tests
- SNAKEVERSE Phase 3: 4 tests
- SNAKEVERSE Phase 4: 6 tests
- Cosmic Snake: 8 tests

**Total: 31 automated test cases.**

Cosmic Snake tests cover free-cell food placement, full-board handling, tail-safe collision, fixed-step timing, reverse-input rejection, growth, and board-clear victory.

## Verification

- Repository-wide Lua syntax check using `luac5.1 -p`.
- Echoes of the Labyrinth test runner under LÖVE.
- SNAKEVERSE Phase 2, 3, and 4 test runners under LÖVE.
- Cosmic Snake gameplay regression runner under LÖVE.
- GitHub Actions workflow result checked for the development branch.

## Remaining manual checks

Automated tests do not replace hands-on gameplay testing. Before describing every game as release-ready, manually verify:

1. Cosmic Snake keyboard steering, sound playback, high-score persistence across restarts, game-over restart, and full-board victory presentation.
2. Lua Particle Simulation emission, visual trails, wall bouncing, and performance while holding the mouse for an extended period.
3. SNAKEVERSE menu navigation, all game modes, save migration with a real older save, boss encounters, and the HTML5 edition in supported browsers.
4. Echoes of the Labyrinth controls and visual behavior at small and large window sizes.
5. Third-party asset attribution and platform-specific packaging/licensing.

No changes in this audit branch are merged into `main` by this work.
