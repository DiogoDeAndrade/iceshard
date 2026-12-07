-------------------------------------------------------------------------------------------------
-- Title screen

local TITLE={
    FADE_IN_TIME = 1,
    LIGHT_BURST = 13,
    LOGO_APPEAR = 13.1,
    LOGO_FADE_TIME = 0.5,
    FADE_OUT_TIME_START = 16,
    FADE_OUT_TIME = 0.5,
    X=20, 
    Y = 36,
    W=200, 
    H = 64,
    time = 0
}

function init_logo()
    SNOW_DEFS.mask = {}
    SNOW_DEFS.occupied = {}
    SNOW_DEFS.accumulated = {}
    SNOW_DEFS.available = {}
    SNOW_DEFS.available_pos = {}

    cls(0)
    draw_logo(TITLE.X, TITLE.Y)

    for y = TITLE.Y, TITLE.Y + TITLE.H - 1 do
        for x = TITLE.X, TITLE.X + TITLE.W - 1 do
            if pix(x, y) ~= 0 then
                local idx = y * 240 + x

                SNOW_DEFS.mask[idx] = true

                SNOW_DEFS.available[#SNOW_DEFS.available + 1] = idx
                SNOW_DEFS.available_pos[idx] = #SNOW_DEFS.available
            end
        end
    end

    cls(0)
end

init_logo()

function snow_logo_collision(x0, y0, x1, y1, p)
    local ix = math.floor(x1)

    local ya = math.max(TITLE.Y, math.floor(y0))
    local yb = math.min(TITLE.Y + TITLE.H - 1, math.floor(y1))

    for iy = ya, yb do
        if SNOW_DEFS.mask[iy * 240 + ix] then
            for i = 1, SNOW_DEFS.pixels_per_hit do
                snow_land(ix, iy)
            end
            return true
        end
    end

    return false
end

function title(delta_time)
    if (TITLE.time == 0) then
        init_logo()
        dir_light = {normalize(-0.4, 0.6, -0.7)}
        UTILS_DATA.fps_lock = 60
        SNOW_DEFS.snow_pixels_per_hit = 1
        vbank(1)
        cls(0)
        poke(0x03FF8, 0)
        vbank(0)        
    end

    spiked_mountain(TITLE.time)

    TITLE.time = TITLE.time + delta_time
    
    -- Accelerate snow accumulation over the title sequence
    local progress = math.max(0, math.min(1,(TITLE.time - TITLE.FADE_IN_TIME) / (TITLE.LIGHT_BURST - TITLE.FADE_IN_TIME)))

    -- Cubic ease-in
    local eased = math.pow(progress,5)
    SNOW_DEFS.pixels_per_hit = math.floor(1 + (SNOW_DEFS.MAX_PIXELS_PER_HIT - 1) * eased)

    local func = nil
    if (TITLE.time > TITLE.FADE_IN_TIME) and (TITLE.time < TITLE.LOGO_APPEAR) then
        func = snow_logo_collision
    end
    
    snow_update(delta_time, func)
    if (TITLE.time > TITLE.FADE_IN_TIME) and (TITLE.time < TITLE.LOGO_APPEAR) then
        snow_draw_accumulated()
    end
    if (TITLE.time > TITLE.LIGHT_BURST) then
        draw_logo(TITLE.X, TITLE.Y)
    end
    snow_draw()

    if (TITLE.time < TITLE.FADE_IN_TIME) then
        local y = 144 * (TITLE.time / TITLE.FADE_IN_TIME)
        rect(0,y,256,144-y, 0)
    end

    if (TITLE.time > TITLE.FADE_OUT_TIME_START) then
        local p = (TITLE.time - TITLE.FADE_OUT_TIME_START) / TITLE.FADE_OUT_TIME
        local y = 144 * p
        rect(0,0,256,y, 0)

        if (p >= 1) then
            TITLE.time = 0
            return true
        end
    end

    if (TITLE.time > TITLE.LIGHT_BURST) and (TITLE.time <= TITLE.LOGO_APPEAR) then
        rect(0,0,256,144, 12)
    end
    if (TITLE.time > TITLE.LOGO_APPEAR) and (TITLE.time < TITLE.LOGO_APPEAR + TITLE.LOGO_FADE_TIME) then
        local shade = (TITLE.time - TITLE.LOGO_APPEAR)/(TITLE.LOGO_FADE_TIME)
        for y = 0,144 do
            for x = 0,256 do
                local threshold=(RENDER_CONFIGS.bayer_matrix4[(x%4)*4+(x%4)+1]+0.5)/16
                if shade<threshold then
                    pix(x,y,12)
                end
            end
        end        
    end

    return false
end

function title_copper(line)
 vbank(0)
 gradient_color(5,line,0,120,34,20,62,96,44,156)
 gradient_color(9,line,80,135,59,93,201,24,40,78)
end