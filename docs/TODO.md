# TODO

## chore: project skeleton

- [x] chore: replace the old game with a new skeleton and test runners
  - Do: remove the old `src/` and old assets. New `src/conf.lua`, `src/main.lua` (empty screen, resizable window), `tests/run.lua` (no libraries; without an argument all `tests/test_*.lua`, with an argument one file, a missing file or zero tests gives code 1), smoke mode `lovec src --smoke <scenario>` with a scenario registry: a few dozen frames and exit; in it `love.errorhandler` prints the error and exits with code 1 instead of showing the blue screen; scenario `boot`. First test `tests/test_skeleton.lua`.
  - Done when: the game starts, both runners fail on an unknown name.
  - Check: `luajit tests/run.lua skeleton && lovec src --smoke boot`

## feat: simulation core

- [x] feat: add the world, seeded randomness and growing food
  - Do: `src/sim/`: a random generator with its state in the world, a world with a fixed step, a spatial grid for neighbour search, food per docs/SPEC.md "Food". Parameters of all rules are collected in one file.
  - Done when: tests in `tests/test_world.lua` check reproducibility by seed and food growth with a density limit.
  - Check: `luajit tests/run.lua world`
- [x] feat: add animals with energy, genes and hunting
  - Do: herbivores and predators per "Animals": age, energy, genes with costs, food search, fleeing, hunting, satiety. The same gene bounds for all generations.
  - Done when: `tests/test_animals.lua` covers death by hunger, death by age, eating, hunting by size, the cost of speed and sight.
  - Check: `luajit tests/run.lua animals`
- [x] feat: add division, gene exchange and mutation
  - Do: "Reproduction". Every animal remembers the genes of the last few ancestors.
  - Done when: `tests/test_reproduction.lua` checks energy division, averaged genes, mutation size and bounds.
  - Check: `luajit tests/run.lua reproduction`
- [x] feat: add colonies
  - Do: "Colonies" for both species, one stickiness gene and shared rules; they differ only in defence and bite strength.
  - Done when: `tests/test_colonies.lua` covers clinging, shared food, slowness, defence, tearing off the edge, the joint predator bite, falling apart.
  - Check: `luajit tests/run.lua colonies`
- [x] feat: add walls and world generation
  - Do: "Walls and new world": wall grid, collision by radius, three generation types, three sizes, starting counts. In chambers every zone is reachable at least for small animals.
  - Done when: `tests/test_walls.lua` checks impassability, the narrow passage, reachability and reproducibility.
  - Check: `luajit tests/run.lua walls`

## feat: game view

- [x] feat: add fonts, theme and localized widgets
  - Do: M PLUS Rounded 1c Regular and Bold from the google/fonts repository together with OFL.txt in `src/assets/fonts/`; `src/i18n/` with English and a translate function; a theme with the colours from "Look"; button, toggle, slider, panel; screen stack.
  - Done when: the `widgets` smoke scenario draws all widgets and checks that the font has the glyphs `ҐґЄєІіЇї`, and that an unknown translation key is an error.
  - Check: `lovec src --smoke widgets`
- [x] feat: draw the world with gene-driven bodies and a camera
  - Do: game screen with the standard world: bodies per "Look", walls, colonies, birth and death effects, camera with panning and zoom, pause on Esc.
  - Done when: the world lives on screen and genes are visible on the body. Look at a screenshot and fix what reads poorly. Smoke scenario `world`.
  - Check: `lovec src --smoke world`
- [x] feat: add time controls and player tools
  - Do: "Tools and time": toolbar, brushes, pause, ×1/×4/×16 with a cap on steps per frame, food growth slider, hotkeys. Player actions go through `src/sim/` functions.
  - Done when: the `tools` smoke scenario applies every tool and speed and checks the world state.
  - Check: `lovec src --smoke tools`
- [x] feat: add population graph and organism inspector
  - Do: "Observation". Population history does not grow without bound.
  - Done when: the `inspect` smoke scenario selects an animal and shows the panel and the graph.
  - Check: `lovec src --smoke inspect`

## feat: menus and saves

- [x] feat: add main menu, new world screen and settings
  - Do: "Screens": menu with a living background, new world with all settings and the seed, pause menu, full screen, correct layout on resize.
  - Done when: the `menus` smoke scenario goes through the menu, creates a world of each type and returns.
  - Check: `lovec src --smoke menus`
- [x] feat: add save slots and the extinction summary
  - Do: serialization of the full world state (with the random generator) in `src/sim/`, 3 slots with overwrite confirmation, a corrupted file does not crash the game; summary screen.
  - Done when: test `tests/test_save.lua`: a saved and restored world after 1000 steps matches an uninterrupted one. Smoke scenario `saves`.
  - Check: `luajit tests/run.lua save && lovec src --smoke saves`
- [x] perf: hold 60 fps with 500 organisms
  - Do: `perf` smoke scenario: a world with 500 organisms, measure the average frame time without vsync at ×1, code 1 if over 16.6 ms; also print the numbers for ×16. Optimize simulation and drawing without changing behaviour (the same seed gives the same world as before the optimization).
  - Done when: the scenario passes.
  - Check: `lovec src --smoke perf`

## feat: balance

- [x] feat: add a headless balance report
  - Do: `tools/balance.lua`: 20 fixed seeds of the standard world, 600 s each; for each — population, extinction time of species, average genes, share of animals in colonies. Code 0 only if all three species are alive at the end in 16+ runs. `--quick`: 2 seeds of 60 s, code 0 if the run completed. `--seeds` and `--seconds` for experiments. Seeds may be computed by parallel LuaJIT processes through `io.popen`. Profile so that a full run fits in 5 minutes.
  - Done when: the report prints and the criterion matches docs/SPEC.md.
  - Check: `luajit tools/balance.lua --quick`
- [ ] feat: tune the default world to a stable balance
  - Do: start only if docs/PROGRESS.md has a "Playtest notes" section written by the user; otherwise change nothing and report status "blocked", asking the user to play the game and add the notes. Then change parameters, and rules if needed, until the full run passes. Keep to the prohibitions in "Goal". Colonies must actually arise (share noticeably above zero), and genes must not all hit their bounds. Keep a margin: 18+ of 20 on the fixed seeds and 16+ of 20 on others (`--seeds`), so that later small changes do not break the check. Commit every improvement and record the tried parameters and the result in docs/PROGRESS.md right away, so that an interrupted attempt is not lost.
  - Done when: the full run exits with code 0.
  - Check: `luajit tools/balance.lua`

## docs: project documentation

- [x] docs: describe the game in the readme
  - Do: replace the placeholders in README.md in English: what it is, features, how to run, controls, structure.
  - Done when: README has no `...` and its commands work.
