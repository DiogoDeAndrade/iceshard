--#include "iceshard_math.lua"
--#include "iceshard_render.lua"
--#include "iceshard_material.lua"
--#include "iceshard_sdf.lua"
--#include "iceshard_sdf_cache.lua"
--#include "iceshard_raymarch.lua"
--#include "iceshard_refraction.lua"
--#include "iceshard_font.lua"
--#include "iceshard_snow.lua"
--#include "iceshard_utils.lua"
--#include "iceshard_model_pinguin.lua"
--#include "iceshard_background_icetexture.lua"
--#include "iceshard_background_spiked.lua"
--#include "iceshard_background_frost_crystals.lua"
--#include "iceshard_scene_cave.lua"
--#include "iceshard_scene_greet.lua"
--#include "iceshard_scene_logo.lua"
--#include "iceshard_scene_credits.lua"
--#include "iceshard_scene02.lua"
--#include "iceshard_scene_aurora.lua"
--#include "iceshard_scene_forest.lua"
--#include "iceshard_scene_penguin.lua"
--#include "iceshard_scene_tunnel.lua"
--#include "iceshard_scene_end_title.lua"
    
--------------------------------------------------------------------------------------------------
-- Parameters and state
-- Current pixel tracking, needed for bayer and others
current_x = 0
current_y = 0

-------------------------------------------------------------------------------------------------
-- Main loop
local DEMO

function start_music()
    music(0, -1, -1, false)
    return true
end

local DEMO = 
{
    SEQUENCE={
        { title, title_copper },
        { intro, nil },
        { run_tunnel, nil },
        { aurora_scene, aurora_copper },
        { run_forest, nil },
        { credits, nil },
        { run_penguin, penguin_copper },
        { run_ice_cave, nil },
        { end_title, end_title_copper }
    },
    BDR_FUNCTION = nil,
    last_time = 0,
    current_scene = 1,
    loop = false,
    DEBUG_MODE = false,
    startup_stage=1,
    startup_tasks={
        --mute_audio,        
        bake_cave,
        bake_forest,
        start_music
    }
}

function startup()
 vbank(0)

 if DEMO.startup_tasks[DEMO.startup_stage]() then
  DEMO.startup_stage=DEMO.startup_stage+1
 end
end

prev_drift = 0

function TIC()
 ----[[
 if DEMO.startup_tasks ~= nil then
    if DEMO.startup_stage<=#DEMO.startup_tasks then
        startup()
        DEMO.last_time=time()/1000
        return
    end
else
    vbank(0)
    mute_audio()
end
 --[[ --]]

 local app_time = time()/1000
 local delta_time = app_time - DEMO.last_time
 DEMO.last_time = app_time
 ----[[
 if DEMO.SEQUENCE ~= nil then
    local is_next = DEMO.SEQUENCE[DEMO.current_scene][1](delta_time)

    if is_next or (DEMO.DEBUG_MODE and keyp(61)) then
        DEMO.current_scene = DEMO.current_scene + 1
        UTILS_DATA.fps_lock = 0
        RENDER_CONFIGS.rca = { 0, 239, 0, 135}
        for i=0,1 do
            vbank(i)
            restore_palette(RENDER_CONFIGS.start_palette[i])
        end
        vbank(0)

        if DEMO.current_scene > #DEMO.SEQUENCE then
            if (DEMO.loop) then
                DEMO.current_scene = 1
            else
                exit()
            end
        end 
    end
 else
 --[[ --]]

 -- 16 secs
 --[[
 title(delta_time)
 DEMO.BDR_FUNCTION = title_copper
 --[[ --]]

 -- 20 secs
 --intro(delta_time)

 -- 25 secs
 ----[[
 --aurora_scene(delta_time)
 --DEMO.BDR_FUNCTION = aurora_copper
 --[[ --]]

 -- 30 secs
 credits(delta_time)
 --[[ --]]

 -- 57 secs
 --run_forest(delta_time)

  -- 60 secs
 --run_ice_cave(delta_time)

 -- 38 secs
 --[[
 run_penguin(delta_time)
 DEMO.BDR_FUNCTION = penguin_copper
 --[[ --]]

 -- 30 secs
 --run_tunnel(delta_time)

 -- 6 secs
 --[[
 end_title(delta_time)
 DEMO.BDR_FUNCTION = end_title_copper
 --[[ --]]

 --[[ --]]

end

 if DEMO.DEBUG_MODE then
    draw_fps(true)
 end
 
 wait_fps()

 if DEMO.DEBUG_MODE then
    --[[if (music_state.ticTimingErrorMillis > 0) then
        print(string.format("DRIFT: %.0fms",music_state.ticTimingErrorMillis),2,16,12)
    end
    local delta_drift = music_state.ticTimingErrorMillis - prev_drift
    if (delta_drift < -1) or (delta_drift > 1) then
        print(string.format(" DELTA: %.0fms",delta_drift),2,24,12)
        prev_drift = music_state.ticTimingErrorMillis     
    end--]]
 end

end

function BDR(line)
    if DEMO.BDR_FUNCTION ~= nil then
        DEMO.BDR_FUNCTION(line)
    elseif DEMO.SEQUENCE ~= nil then
        if (DEMO.current_scene <= #DEMO.SEQUENCE) then        
            brd_function = DEMO.SEQUENCE[DEMO.current_scene][2]
            if (brd_function ~= nil) then
                brd_function(line, delta_time)
            end
        end
    end
end 
