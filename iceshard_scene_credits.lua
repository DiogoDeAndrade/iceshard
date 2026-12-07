CREDITS={
    time = 0,
    frost_budget=0,
    frost_speed=1500, -- Segments per second
    time_to_next_spawn=0,
    time_of_next_fade = 1,
    fade_phase = 0,
    entries={
        {"CODE/GFX","COVENANT"},
        {"MUSIC","JEENIO"}
    },
    START=8,
    DURATION=5,
    DELAY=0.7,
    FLY_TIME=4.1
}

function draw_credit_line(text,y,size,color,outline)
 local width=hershey_width(text,1)
 local x=180-width*size/2

 -- Keep the vertical center fixed while scaling
 if (size < 0.5) then
    hershey_text(text,x,y+10*size,size,outline,nil)
 else
    hershey_text(text,x,y+10*size,size,color,outline)
 end
end
 
-- Perspective zoom: constant speed toward camera
function credit_zoom(age)
 if age<0 or age>=CREDITS.FLY_TIME then
  return nil
 end

 local depth=1-age/CREDITS.FLY_TIME
 return 0.20/depth
end
 
function draw_credits_text(t)
 t=t-CREDITS.START
 if t<0 then return end

 -- Rest of the function remains unchanged
 local index=math.floor(t/CREDITS.DURATION)+1
 local entry=CREDITS.entries[index]
 if not entry then return end

 local phase=t%CREDITS.DURATION

 local name_size=math.min(2,100/hershey_width(entry[2],1))
 local title_size=name_size*0.55

 -- Name follows 0.7 seconds later
 local ns=credit_zoom(phase-CREDITS.DELAY)
 if ns then
  draw_credit_line(entry[2],87,name_size*ns,4,0)
 end

 -- Header flies toward camera first
 local hs=credit_zoom(phase)
 if hs then
  draw_credit_line(entry[1],62,title_size*hs,12,0)
 end
end

function credits(delta_time)
    if CREDITS.time == 0 then
        vbank(0)
        cls(8)
        frost_reset()
        frost_seed(0,135,-0.8,80)
        frost_seed(245,0,2.4,70)

        CREDITS.time_to_next_spawn = 2 + math.random() * 2   
        
        -- Initial camera setup (once)
        cam_x,cam_y,cam_z=0,0,-10
        set_camera_rotation(0,0,0)
        UTILS_DATA.fps_lock = 0
        dir_light = {normalize(-0.4, 0.6, -0.7)}
    end

    CREDITS.time = CREDITS.time + delta_time
    CREDITS.time_to_next_spawn = CREDITS.time_to_next_spawn - delta_time
    if CREDITS.time_to_next_spawn <= 0 then
        local x, y
        local edge = math.random(4)

        if edge == 1 then      -- Top
            x, y = math.random(0,239), 0
        elseif edge == 2 then  -- Bottom
            x, y = math.random(0,239), 135
        elseif edge == 3 then  -- Left
            x, y = 0, math.random(0,135)
        else                   -- Right
            x, y = 239, math.random(0,135)
        end

        -- Aim toward a randomized point near the center
        local tx = 120 + (math.random()-0.5)*100
        local ty = 68 + (math.random()-0.5)*60

        local angle = math.atan(ty-y, tx-x)

        frost_seed(x, y, angle, 50+math.random()*60)
        CREDITS.time_to_next_spawn = 2 + math.random()*2
    end

    vbank(0)
    CREDITS.frost_budget=CREDITS.frost_budget+delta_time*CREDITS.frost_speed
    local steps=math.floor(CREDITS.frost_budget)
    CREDITS.frost_budget=CREDITS.frost_budget-steps
    frost_update(steps)

    CREDITS.time_of_next_fade = CREDITS.time_of_next_fade - delta_time
    if CREDITS.time_of_next_fade <= 0 then
        local ox = CREDITS.fade_phase // 2
        local oy = CREDITS.fade_phase % 2

        for y=oy,135,2 do
            for x=ox,239,2 do
                local c = pix(x,y)
                if c>8 then
                    pix(x,y,c-1)
                end
            end
        end

        CREDITS.fade_phase = (CREDITS.fade_phase+1)%4
        CREDITS.time_of_next_fade = 0.25
    end

    vbank(1)
    poke(0x3FF8,15)
    cls(15)

    local s = 12 + math.sin(time()/700)*4.0
    render_mesh_refract_palette(penguin_model, -3,0,0, 0,math.pi+time()/500,0, 1.4, s)

    draw_credits_text(CREDITS.time)

    if (iris_fade(CREDITS.time, 24, 0.5)) then
        CREDITS.time = 0
        return true
    end
end
 