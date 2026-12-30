# MicroWorld

## Goal
A sandbox game about a small world with three species: food, herbivores, predators. The player does not control the creatures but changes the environment and watches selection at work. The first version is complete from the start, colonies included. The old code is rewritten entirely, UI included.

**Done when:**
- in the standard world at ×1, all three species are alive after 10 minutes of simulation in at least 16 runs out of 20;
- 500 organisms run at 60 FPS.

Balance is achieved through rules and parameters. Passing the check by adding animals from outside, setting hard population limits, or turning off genes, mutations, costs or colonies is not allowed.

## Features

### Food
- Motionless plants without genes. A new one grows next to an existing one, so pastures appear.
- Space limits density. Nothing appears on its own: if all food is eaten, it returns only through the player's brush.

### Animals
- Age and energy are separate. Lifespan is constant per species with a small spread.
- Movement, sight and size cost energy. An animal without energy dies. A fed one neither eats nor hunts.
- Genes: speed, size, sight, stickiness; herbivores also have caution (the distance at which they flee).
- Speed and sight cost energy. A large one is slower but harder to eat. A predator swallows only prey smaller than itself.

### Reproduction
- Division: having stored enough energy, an animal splits and the energy is divided between the two.
- Gene exchange: two adults of one species that meet occasionally produce a child with averaged genes; both pay energy.
- Mutation at every birth: a small gene shift (about ±5%), rarely a jump (about ±30%). Genes stay within set bounds, the same for founders and descendants.

### Colonies
- Sticky cells of one species cling to each other. After division the child may stay in the colony, depending on stickiness.
- A colony is slow and shares food between its cells, so an oversized one starves and falls apart.
- Herbivores: a predator cannot eat a cell of a large enough colony, but a large predator tears a cell off the edge.
- Predators: the sizes of colony cells add up, so together they swallow larger prey and break large colonies.
- Colonies arise on their own; the player does not build them.

### Walls and new world
- Walls lie on a grid and block movement. An animal goes only after food or prey it can reach in a straight line; a fleeing one turns to the open direction closest to straight away, holds that course and keeps running for a moment after the threat is out of range. A narrow passage lets only small ones through.
- Generation: empty world, random walls, chambers with narrow passages.
- Settings: type, size (three options), starting count of each species, seed. The same seed and settings give the same world.
- Standard world (for balance and the "New world" default): empty, medium size, about three times larger than a 1280×720 window.

### Tools and time
- Draw and erase walls; brush in food, herbivores, predators and remove them.
- Pause, ×1, ×4, ×16. If the machine cannot keep up, there are fewer steps per frame: game speed drops, not responsiveness. A slider for food growth rate.
- Camera: panning and zoom.

### Observation
- Population graph of the three species over the whole life of the world.
- Click on an animal: species, age, energy, genes, colony size, genes of the last few ancestors. The camera can follow the selected one.

### Screens
- Main menu, new world, game, pause, load/save, settings (full screen).
- Resizable window and full screen.
- 3 save slots. A loaded world continues exactly as it would without saving. Old saves are not supported.
- When no animals are left: a summary (world lifetime, graph) and the buttons "New world" and "Same world again". Food keeps growing.

### Language
- The interface is in English, Ukrainian, Spanish and French, chosen in the settings; English by default. All texts are in `src/i18n/`; a new language is added as one file and its code in the list.
- The chosen language and full screen are remembered between launches.

### Look
- Everything is drawn by code, no sprites. Flat soft shapes on a pale solid background, like a stained slide under a microscope. Panels and buttons are built like the creatures (a membrane around a body); the main action of a screen is the only bright button.
- The body shows the genes: speed — flagellum length, sight — eye size, size — body size, caution — spikes, stickiness — rim thickness. A colony looks like bodies stuck together. A starving body pales, a body near the end of its life turns grey.
- Background pale aqua `#cdeef2`, walls and panel membranes dark teal `#1d5863`, food `#17a673`, herbivores violet `#7b4ee6`, predators raspberry `#f0386b`, white panels with dark teal text, large rounded corners.
- Font M PLUS Rounded 1c (OFL), Regular and Bold, files in the repository together with the license.

## Out of scope
- Sound and music.
- Goals, levels, scenarios.
- Mobile platforms, web, release builds and CI.

## Technical decisions
- LÖVE 11.5. Simulation in `src/sim/` without `love.*`, with a fixed step and its own random generator (docs/adr/0001).
- Time acceleration means more steps per frame, not a longer step.
- Neighbour search through a spatial grid, otherwise 500 organisms are out of reach.
- Tests and the balance run use LuaJIT without third-party libraries. A full balance run must fit in 5 minutes.

## Current state
The old version has a menu, pause, 3 slots and a simple simulation that does not hold: in 20 runs the herbivores always died out. Reasons: descendants were clamped to different gene bounds than founders; `lifespan` was age, energy and a gene at once; hunger did not change; food appeared only after disappearing completely. None of its code needs to be carried over.
