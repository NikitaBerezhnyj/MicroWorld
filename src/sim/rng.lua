local rng = {}

-- Park-Miller: every product stays below 2^53, so doubles compute it exactly
local MODULUS, MULTIPLIER = 2147483647, 48271

function rng.float(generator)
    generator.state = generator.state * MULTIPLIER % MODULUS
    return (generator.state - 1) / (MODULUS - 1)
end

function rng.new(seed)
    local generator = { state = math.floor(seed) % (MODULUS - 1) + 1 }
    -- small seeds start with tiny values
    for _ = 1, 10 do rng.float(generator) end
    return generator
end

return rng
