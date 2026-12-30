-- about three times the area of a 1280×720 window
local medium = { width = 2220, height = 1240 }

return {
    step = 1 / 30,

    world = medium,
    sizes = {
        small = { width = 1280, height = 720 },
        medium = medium,
        large = { width = 3140, height = 1760 },
    },

    gridCell = 64,

    -- population samples: steps between the first ones and how many are kept
    history = { interval = 30, samples = 240 },

    -- a one-cell gap lets through bodies of radius up to half of this
    wall = {
        cell = 20,
        -- rough side of a chamber
        chamber = 300,
        -- part of a world with random walls that they cover
        randomShare = 0.08,
        -- length of one random wall, in cells
        strip = { min = 3, max = 10 },
    },

    food = {
        start = 900,
        spacing = 30,
        spread = 70,
        -- sprout attempts per plant per second
        growth = 0.097,
        radius = 4,
        -- seconds before a sprout can be eaten; it spreads all the while, so grazing
        -- cannot outrun regrowth
        ripen = 45,
    },

    -- the player's brush: its radius and the placements tried per stamp
    brush = { radius = 40, attempts = 8 },

    -- the same limits for founders and every later generation
    genes = {
        speed = { min = 15, max = 110 },
        size = { min = 4, max = 14 },
        sight = { min = 20, max = 200 },
        stickiness = { min = 0, max = 1 },
        caution = { min = 0, max = 200 },
    },

    -- energy per second
    cost = {
        base = 0.3,
        size = 0.08,
        sight = 0.006,
        -- times speed squared, scaled by size / referenceSize
        speed = 0.0002,
    },

    -- a body of this size moves at exactly its speed gene, a bigger one is slower
    referenceSize = 8,

    -- radians per second of random drift when there is nothing to do
    wanderTurn = 3,

    -- how far ahead a fleeing animal wants its way clear of walls
    fleeLookahead = 40,
    -- seconds it keeps running after the threat is out of range
    fleeMemory = 0.6,

    mutation = {
        -- largest relative change of a gene at birth
        shift = 0.05,
        jump = 0.3,
        -- per gene
        jumpChance = 0.05,
    },

    -- births per second while two adults touch
    exchangeChance = 0.2,

    -- how many ancestor gene sets an animal remembers
    ancestors = 3,

    colony = {
        -- bonds per second between two touching cells of stickiness 1
        stickChance = 3,
        -- each extra cell slows the colony: speed / (1 + drag * (cells - 1))
        drag = 0.25,
        -- a herbivore colony of this many cells cannot be swallowed from
        shield = 3,
        -- times the size of an edge cell: the strength needed to tear it off
        tear = 1.8,
    },

    species = {
        herbivore = {
            start = 80,
            lifespan = 90,
            lifespanSpread = 0.1,
            energy = 60,
            -- at this energy an animal is sated
            full = 100,
            -- energy per plant
            meal = 26,
            -- below this a cell lets go of its colony
            starving = 25,
            adultAge = 10,
            -- full <= divideAt < full + meal, or a sated animal never gets there
            divideAt = 110,
            -- energy each parent gives in a gene exchange
            exchangeCost = 20,
            genes = { "speed", "size", "sight", "stickiness", "caution" },
            founder = { speed = 50, size = 6, sight = 90, stickiness = 0.6, caution = 72 },
        },
        predator = {
            start = 10,
            lifespan = 250,
            lifespanSpread = 0.1,
            energy = 90,
            full = 150,
            -- energy per unit of prey size
            meal = 21,
            -- seconds after a swallow without hunting; keeps a boom of predators from
            -- wiping out the prey
            digest = 25,
            starving = 40,
            adultAge = 70,
            divideAt = 170,
            exchangeCost = 30,
            genes = { "speed", "size", "sight", "stickiness" },
            founder = { speed = 66, size = 9, sight = 145, stickiness = 0.2 },
        },
    },
}
