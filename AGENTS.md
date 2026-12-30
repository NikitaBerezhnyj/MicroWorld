# MicroWorld

A sandbox built on LÖVE 11.5: a small world where food, herbivores and predators live, evolve and form colonies, while the player controls the environment. Product details are in docs/SPEC.md, the plan in docs/TODO.md, findings in docs/PROGRESS.md, terms in docs/GLOSSARY.md, decisions in docs/adr/.

## Commands
- Run: `lovec src` (`love src` without a console)
- Test: `luajit tests/run.lua` (all) or `luajit tests/run.lua <name>` (only `tests/test_<name>.lua`)
- Smoke: `lovec src --smoke <scenario>` (the scenario runs through a screen and exits; any error or an unknown scenario gives a non-zero code)
- Balance: `luajit tools/balance.lua`

## Layout
- `src/` — LÖVE game root
- `src/sim/` — simulation in pure Lua, no `love.*`
- `src/screens/`, `src/ui/`, `src/render/` — screens, widgets, world drawing
- `src/i18n/` — interface texts by language
- `tests/`, `tools/` — run outside LÖVE: Lua scripts through LuaJIT, `tools/build.sh` packages a release

## Conventions
- `main` is merged only by the user, or when the user asks. Work happens on `type/description` branches cut from `dev` and merged back into `dev`.
- Commits: `type: short description`, subject only. No body, no trailers, no mention of AI.
- A release is built by pushing to `main` with a new number in `VERSION`.
- Documentation is written in English.
- Code must run on LuaJIT (Lua 5.1), not Lua 5.4.
- `src/sim/` takes randomness only from its own generator and does not depend on `pairs` order: the same seed gives the same world.
- Every visible text goes through `i18n`; screen code contains no strings.
- Comments explain only the "why" that the code cannot show.
