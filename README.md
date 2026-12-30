# MicroWorld

<p align="center">
    <img src="assets/icon/icon.svg" alt="MicroWorld icon" width="25%">
</p>

A sandbox about a tiny world where food grows, herbivores graze and predators hunt them.

## Overview

You do not control the creatures. You change their environment (walls, food, newcomers) and watch what survives. Animals that feed well divide, their children inherit slightly mutated genes, and speed, sight and size all cost energy, so the population drifts on its own.

## Features

- Evolution by natural selection: speed, size, sight, stickiness and (for herbivores) caution.
- Genes you can see: flagellum length, eye size, body size, spikes and membrane thickness.
- Colonies of sticky cells that share food and protect each other.
- A dividing cell pinches into two; a starving one pales and an old one turns grey.
- Empty worlds, random walls or chambers with narrow passages, in three sizes, repeatable by seed.
- Tools to draw walls and to add or remove food and animals, at ×1, ×4 or ×16 speed.
- A population graph and an inspector with each animal's genes and those of its ancestors.
- Three save slots.

## Technologies Used

- [LÖVE](https://love2d.org/) 11.5, Lua 5.1 (LuaJIT).
- [M PLUS Rounded 1c](src/assets/fonts/OFL.txt), under the SIL Open Font License.

## Getting Started

1. Install LÖVE 11.5.
2. Clone the repository and run the game from its root:

   ```sh
   git clone https://github.com/NikitaBerezhnyj/MicroWorld.git
   cd MicroWorld
   love src
   ```

`love` and `lovec` must be on your `PATH`. On Windows `lovec src` also prints errors to the console.

## Usage

| Action                                              | Control                                                           |
| --------------------------------------------------- | ----------------------------------------------------------------- |
| Move the camera                                     | `WASD`, arrow keys, or drag with the right or middle mouse button |
| Zoom                                                | Mouse wheel                                                       |
| Inspect an animal                                   | Click it                                                          |
| Wall, erase wall, food, herbivore, predator, remove | `1` to `6`, then hold the left mouse button                       |
| Pause                                               | `Space`                                                           |
| Speed ×1, ×4, ×16                                   | `Z`, `X`, `C`                                                     |
| Fold or open the graph                              | `G`                                                               |
| Pause menu (save, load, settings)                   | `Esc`                                                             |

## Development

The tests and the balance report need [LuaJIT](https://luajit.org/).

| Command                    | What it does                                                                                        |
| -------------------------- | --------------------------------------------------------------------------------------------------- |
| `luajit tests/run.lua`     | Run the unit tests                                                                                  |
| `lovec src --smoke <name>` | Drive one screen and exit: `boot`, `widgets`, `world`, `tools`, `inspect`, `menus`, `saves`, `perf` |
| `luajit tools/balance.lua` | Run 20 worlds for 10 minutes and report which species survive                                       |

| Folder                                   | Contents                                                                            |
| ---------------------------------------- | ----------------------------------------------------------------------------------- |
| `src/sim/`                               | The simulation in pure Lua, without `love.*`                                        |
| `src/screens/`, `src/ui/`, `src/render/` | Screens, widgets and world drawing                                                  |
| `src/i18n/`                              | Interface texts                                                                     |
| `tests/`, `tools/`                       | Tests and the balance report                                                        |
| `docs/`                                  | [Specification](docs/SPEC.md), [glossary](docs/GLOSSARY.md), [decisions](docs/adr/) |

## License & Community Guidelines

- [License](LICENSE) — project license.
- [Code of Conduct](CODE_OF_CONDUCT.md) — expected behavior for contributors.
- [Contributing Guide](CONTRIBUTING.md) — how to help the project.
- [Security Policy](SECURITY.md) — reporting security issues.
