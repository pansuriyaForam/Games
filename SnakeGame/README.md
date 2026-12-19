# Cosmic Snake

A classic grid-based Snake game built with Lua and LÖVE2D, with a starfield background, particle effects, sound effects, and persistent high scores.

## Features

- Keyboard controls using the arrow keys.
- Fixed-step movement that retains elapsed time between frames.
- Collision detection for walls and the snake's body, including safe movement into a tail cell that vacates on the same tick.
- Food spawning that selects from available cells and safely detects a full board.
- A board-cleared victory state when every cell is occupied.
- High-score persistence through LÖVE's filesystem.
- Screen shake, sound effects, and particle bursts.

## Run

Install [LÖVE2D](https://love2d.org/), then run from this directory:

```bash
love .
```

Press **Enter** to start. Use the **arrow keys** to steer. Press **R** after a game over or board-clear victory to restart.

## Tests

Run the gameplay regression tests with:

```bash
love . --test
```

The tests cover free-cell food spawning, full-board handling, tail-safe collision, fixed-step timing, and reverse-input rejection.

## Project structure

- `main.lua` — LÖVE callbacks, setup, and game-state routing.
- `snake.lua` — movement, collision, growth, and rendering.
- `food.lua` — food placement and rendering.
- `particles.lua` — food-collection particle effects.
- `background.lua` — animated starfield.
- `ui.lua` — score, high score, screens, and screen shake.
- `settings.lua` — board dimensions and movement interval.
- `utils.lua` — grid collision helper.
- `tests/gameplay_tests.lua` — gameplay regression tests.

## License

This project is covered by the repository's [MIT License](../LICENSE).
