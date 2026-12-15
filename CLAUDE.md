# Tiny Fury — instructions for agents

2D platformer for a 6-year-old, built with **Godot 4.7** and **GDScript**. Target: web browser (GitHub Pages), gamepad first, keyboard fully supported.
Game design lives in `docs/GAME_DESIGN.md` (French). Read it before adding gameplay.

## Golden rules
- **Fun over challenge.** No game over, generous checkpoints, forgiving controls. A 6-year-old must be able to finish every level.
- **Gamepad first.** Every action must work with an Xbox/PlayStation pad. Register new inputs in `scripts/autoload/input_setup.gd`, never by hand in `project.godot`. Use the action constants from that file.
- **Juice everything.** Hits, jumps, landings and powers get particles, screen shake or sound. Prefer `GPUParticles2D`/`CPUParticles2D`, `Tween` and shaders.
- **Kind tone.** The heroine is angry but never mean; enemies are cartoonish and "pop" rather than die. No blood, no scary content.

## Code conventions
- GDScript with static typing (`var x := ...`, typed params and returns). Tabs for indentation.
- Files `snake_case.gd`; nodes `PascalCase`. One script per scene root.
- Load other scripts with `preload` into a `const` (do not shadow autoload names).
- Keep game rules in **static, pure functions** where possible so they can be unit-tested (see `scripts/player/player.gd`).
- Placeholder art is drawn in code (`_draw`, `Polygon2D`) until real assets exist. Only CC0 / self-made assets; record each asset's source and license in `assets/CREDITS.md`.

## Layout
- `scenes/` — `.tscn` scenes (`ui/title.tscn` is the entry point and leads to `main.tscn`, the first level)
- `scripts/autoload/` — singletons registered in `project.godot`
- `scripts/player/`, `scripts/level/`, `scripts/enemies/`, `scripts/fx/` — gameplay code
- `tests/` — headless unit and smoke tests

## Tests (must pass before any PR)
Agents: run `tools/test.sh` (same two commands, prints only failures + summary).
```sh
godot --headless --path . --import
godot --headless --fixed-fps 60 --path . -s res://tests/run_tests.gd
```
- New suite: `extends "res://tests/test_case.gd"`, methods `test_*`, in a file named `tests/test_*.gd` (discovered automatically).
- Test methods may `await` (e.g. `await tree.physics_frame`) for multi-frame tests; see `tests/test_autoplay.gd` (scripted playthrough with `Input.action_press`).
- `--fixed-fps 60` runs the simulation faster than real time (each frame = 1/60 s of game time): the whole suite, bot playthroughs included, takes well under a minute. Never rely on wall-clock time (`Time.get_ticks_*`) in gameplay that tests exercise (see `Fx.frame_clock`). `TEST_ONLY` / `TEST_SKIP` env vars filter suites. CI fails on any `SCRIPT ERROR` / `Parse Error` in the logs.

## Screenshots (visual QA)
```sh
xvfb-run -a ~/godot/godot --path . --rendering-driver opengl3 -s res://tools/screenshot.gd -- \
    --scene=res://scenes/main.tscn --frames=30,240,480 --right --jump
```
- Writes `build/screenshots/<scene>_<frame>.png` (git-ignored). `--right` holds right, `--jump` taps jump regularly; all options are optional.
- Needs a real renderer (not `--headless`). Look at the PNGs with the Read tool.
- **Every PR gets screenshots automatically** (except PRs touching only `docs/`, `tests/`, `.claude/` or `*.md`): CI job `screenshots` runs `tools/gallery.sh` (title, world map, one shot per world, small JPEGs, all in one Godot launch) and posts/updates a comment on the PR. On `main` the same shots refresh the README gallery (orphan branch `screenshots`, folder `main/`). When a PR adds a new scene or world, add it to the `SHOTS` list in `tools/gallery.sh`; do not commit screenshots to the repo.

## Workflow
- The team of agents and the issue → PR → review → merge cycle are described in `docs/SOFTWARE_FACTORY.md`. Agent roles live in `.claude/agents/`.
- One branch and one PR per issue; small PRs. Never push to `main` directly.
- **Save tokens** (rules in `docs/SOFTWARE_FACTORY.md`): one short session per issue, no subagent unless needed, rely on CI instead of re-running checks, screenshots only for visual work.
- PR description: what changed, how to test it with a gamepad. Screenshots come from the CI comment; for visual work, check them before merging and link them in the description.
