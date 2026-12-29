# MicroWorld

The language of the simulation. The name in code is in parentheses.

## Language

**World** (world):
A bounded space with walls and everything alive, fully defined by the settings and the seed.
_Avoid_: map, level

**Organism** (organism):
Anything alive: **Food** or an **Animal**.

**Food** (food):
A motionless plant without genes, eaten by **Herbivores**.

**Animal** (animal):
A **Herbivore** or a **Predator**; has **Energy**, age and **Genes**.
_Avoid_: being, creature

**Herbivore** (herbivore):
An animal that eats **Food**.

**Predator** (predator):
An animal that eats **Herbivores**.

**Energy** (energy):
The reserve an animal spends on living and replenishes by eating. Not the same as age.
_Avoid_: lifespan, health

**Gene** (gene):
An inherited numeric trait of an animal.
_Avoid_: stat, drive

**Division** (division):
The birth of a child from one animal.

**Gene exchange** (gene exchange):
The birth of a child from two animals of one species with averaged genes.

**Mutation** (mutation):
A random shift of genes at birth.

**Colony** (colony):
A group of stuck-together animals of one species that moves as one and shares food.
_Avoid_: pack, herd

**Wall** (wall):
A world cell that cannot be passed through.
