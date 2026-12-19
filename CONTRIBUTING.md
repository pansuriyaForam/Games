# Contributing

Thank you for considering a contribution.

This repository contains several independent Lua/LÖVE projects. Please keep changes focused on one project unless a repository-wide change is necessary.

## Before making a change

1. Check the relevant project's README and existing issue reports.
2. For substantial gameplay or architecture changes, open an issue first to discuss the scope.
3. Avoid introducing dependencies when the existing Lua/LÖVE APIs are sufficient.
4. Preserve existing controls and save compatibility unless a change explicitly requires otherwise.

## Local setup

Install Git and [LÖVE 11.4 or newer](https://love2d.org/), then clone the repository:

```bash
git clone https://github.com/pansuriyaForam/Games.git
cd Games
```

Run the project you are changing, for example:

```bash
love SNAKEVERSE-Source
love Echoes-of-the-Labyrinth
```

## Tests

Run the applicable automated suite before submitting:

```bash
love Echoes-of-the-Labyrinth --test
love SNAKEVERSE-Source --test
```

Include the commands you ran and their results in your pull request. If a change cannot be covered by automated tests, describe the manual verification performed.

## Pull requests

- Use a descriptive title and explain the user-visible or technical reason for the change.
- Keep each pull request focused; avoid unrelated formatting or generated-file changes.
- Include or update tests when changing gameplay rules, algorithms, persistence, or other testable behavior.
- Update the relevant README or documentation when controls, setup, or behavior changes.
- Include screenshots or a short recording for substantial visual changes when practical.
- Call out compatibility or save-data implications.

All pull requests require maintainer review before merging. Do not push directly to the default branch.

## Reporting bugs

Use the bug report issue template. Include the project name, operating system, LÖVE version, steps to reproduce, expected behavior, actual behavior, and relevant logs.
