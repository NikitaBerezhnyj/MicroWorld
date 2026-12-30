# Progress notes

Facts for later sessions that the code does not show.

- `luajit` lives in `%LOCALAPPDATA%\Programs\LuaJIT\bin`; a terminal opened before the installation does not see it in PATH.
- Trial without reproduction (100 herbivores, 10 predators, seeds 1–3): with a founder predator speed of 55 (slower than prey) 0–1 predators were left by 60 s; with 70, all 10 lived 90 s.
- A fed animal does not eat, so energy exceeds `full` by one portion at most; the division threshold must be reachable within that.
- Trial with reproduction, untuned (100 herbivores, 10 predators, seeds 1–3): divisions and gene exchanges happen (65–75 and 9–18 per run), but by 30 s all food is eaten and does not return; at 60 s 14–18 herbivores are left, at 90 s none, at 120 s 0–3 predators.
- Trial with colonies, untuned (100 herbivores, 10 predators, seeds 1–3): at 15 s there are 10–32 animals in colonies, but food is still gone by 30 s and herbivores die out at 75–105 s.
- There is no pathfinding: animals skip targets without a clear straight line, but a colony (checked per cell, moving as one) or a fleeing animal can still push into a wall. The standard empty world is not affected. `world.new` without starting counts creates no animals: the standard ones are in `params.species.*.start`, passed in by the caller.
- Baseline full balance run, untuned: 0 of 20, food eaten by 25–35 s, herbivores die out at about 80 s, predators at about 125 s; it takes 6–9 s because the world empties. Under a steady load (400 animals, about 2100 plants, 600 s) 20 parallel seeds on 8 cores / 16 threads take 185–200 s of the 300 s limit. If it does not fit after tuning, next profile the allocations in `animals.step` (grid and groups on every step) with `luajit -jp=vf`.
- Balance tuning. Without sprout ripening the food was eaten within half a minute; `growth * ripen` needs to be about 3–5. Without predators herbivores are stable (130–180). Predators with `meal` 8 starve as soon as `digest` limits hunting; a large portion with a long pause works. `ripen=10, digest=10` gave 0/20; `ripen=45, growth=0.097, predator meal=21, digest=25, adultAge=46` gives 12/20, colonies about 25%, run time 145 s.
- google/fonts ships no OFL.txt for M PLUS Rounded 1c. `src/assets/fonts/OFL.txt` is the OFL 1.1 text from `ofl/mplus1p` with the copyright line embedded in the Rounded 1c fonts.
- `perf` smoke on the dev laptop (RTX 5060, vsync off, whole world in view, 600–825 animals): ×1 went from 12.9 to 8.5–9.1 ms per frame, ×16 takes 15–18 ms with 4–6 of its 8 steps per frame (the 10 ms step budget drops the rest, so the population at the end, and the time, vary between runs). Frame time is mostly CPU in the body drawing; LÖVE already batches it into a few draw calls.
- Closures created per animal inside the step caused `NYI: FNEW` aborts; removing them gained only 3–5% of the step time, and `luajit -jv` still shows blacklisted traces in the grid loops.
