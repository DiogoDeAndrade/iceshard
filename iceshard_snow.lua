------------------------------------------------------------------------------------------------------------------------------------------------------
-- Snow particle system

local SNOW_DEFS={
    MAX_COUNT = 250,
    data = {},

    -- Adjustable parameters
    wind = 5,           -- Base horizontal wind (px/s)
    gust = 12,          -- Strength of wind gusts
    turbulence = 8,     -- Individual snowflake wobble
    fall_speed = 50,    -- Average falling speed (px/s)

    mask = {},
    occupied = {},
    accumulated = {},

    available = {},
    available_pos = {},

    SPREAD = 10,
    LOCAL_TRIES = 6,
    MAX_PIXELS_PER_HIT=8,
    pixels_per_hit = 1,
}

function reset_snowflake(p, initial)
    p.x = math.random() * 240
    p.y = initial and math.random() * 136 or -math.random(1, 16)

    -- Depth controls speed and appearance
    p.depth = 0.4 + math.random() * 0.9
    p.phase = math.random() * 6.28318
    p.freq = 1 + math.random() * 2

    p.size = p.depth > 1.1 and 2 or 1
    p.color = p.depth < 0.65 and 13 or 12
end

function snow_init()
    local snow = {}
    snow.elapsed = 0

    for i = 1, SNOW_DEFS.MAX_COUNT do
        local p = {}
        reset_snowflake(p, true)
        snow[i] = p
    end

    SNOW_DEFS.data = snow
end

function snow_update(delta_time, collision_callback)
    -- Slowly varying global wind
    local snow = SNOW_DEFS.data
    snow.elapsed = snow.elapsed + delta_time

    local wind = SNOW_DEFS.wind + SNOW_DEFS.gust * math.sin(snow.elapsed * 0.6) + SNOW_DEFS.gust * 0.4 * math.sin(snow.elapsed * 1.7)

    for i = 1, #snow do
        local p = snow[i]

        -- Per-particle turbulence
        local wobble = SNOW_DEFS.turbulence * math.sin(snow.elapsed * p.freq + p.phase)

        local nx = p.x + (wind + wobble) * p.depth * delta_time
        local ny = p.y + SNOW_DEFS.fall_speed * p.depth * delta_time

        -- Horizontal wrapping
        if nx < -2 then
         nx = 241
        elseif nx > 241 then
         nx = -2
        end

        -- Optional collision processing
        local hit = false

        if collision_callback then
            hit = collision_callback(p.x, p.y, nx, ny, p)
        end

        if hit then
            reset_snowflake(p, false)
        else
            p.x = nx
            p.y = ny

            if p.y > 136 then
                reset_snowflake(p, false)
            end
        end
    end
end

function snow_draw()
    local snow = SNOW_DEFS.data
    for i = 1, #snow do
        local p = snow[i]

        if p.size == 1 then
            pix(p.x, p.y, p.color)
        else
            rect(p.x, p.y, 2, 2, p.color)
        end
    end
end

function draw_logo(x,y)
    -- First part: 128x64
    spr(256,x,y,0,1,0,0,16,8)

    -- Second part: 72x64
    spr(384,x+128,y,0,1,0,0,9,8)
end

snow_init()

------------------------------------------------------------------------------------------------------------------------------------------------------
-- Snow accumulation on logo
function add_snow_pixel(x, y)
    local idx = y * 240 + x

    if not SNOW_DEFS.mask[idx] or SNOW_DEFS.occupied[idx] then
        return false
    end

    SNOW_DEFS.occupied[idx] = true
    SNOW_DEFS.accumulated[#SNOW_DEFS.accumulated + 1] = idx

    -- Remove from available pixels in O(1)
    local pos = SNOW_DEFS.available_pos[idx]
    local last = SNOW_DEFS.available[#SNOW_DEFS.available]

    SNOW_DEFS.available[pos] = last
    SNOW_DEFS.available_pos[last] = pos

    SNOW_DEFS.available[#SNOW_DEFS.available] = nil
    SNOW_DEFS.available_pos[idx] = nil

    return true
end

function snow_land(x, y)
    if #SNOW_DEFS.available == 0 then return end

    -- Try exact impact position
    if add_snow_pixel(x, y) then return end

    -- Try nearby pixels, with a fixed cost
    for i = 1, SNOW_DEFS.LOCAL_TRIES do
        local r = math.random(1, SNOW_DEFS.SPREAD)
        local dx = math.random(-r, r)
        local dy = math.random(-r, r)

        if add_snow_pixel(x + dx, y + dy) then
            return
        end
    end

    -- Fallback: choose any remaining free pixel
    local idx = SNOW_DEFS.available[math.random(#SNOW_DEFS.available)]
    add_snow_pixel(idx % 240, math.floor(idx / 240))
end

function snow_draw_accumulated()
    for i = 1, #SNOW_DEFS.accumulated do
        local idx = SNOW_DEFS.accumulated[i]
        local x = idx % 240
        local y = math.floor(idx / 240)

        local color = i % 5 == 0 and 13 or 12
        pix(x, y, color)
    end
end
