# Simulation separate from LÖVE

`src/sim/` does not use `love.*`, advances in fixed steps and keeps its own random generator in the world state. Without this, balance cannot be checked without graphics, and seeds and saves do not reproduce the world. Cost: we write physics and randomness ourselves.
