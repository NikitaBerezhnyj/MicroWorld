return {
    step = 1 / 30,

    -- about three times the area of a 1280×720 window
    world = { width = 2220, height = 1248 },

    gridCell = 64,

    food = {
        start = 300,
        spacing = 30,
        spread = 70,
        -- sprout attempts per plant per second
        growth = 0.05,
    },
}
