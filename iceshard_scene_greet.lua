--------------------------------------------------------------------------------------------------
-- Scenes
function sdf_greet_scene(scene,x,y,z)
 x,y,z=mult_point(x,y,z,scene.OBJT)
 
 local d,m=sdf_heart(x,y,z, 0,0,0, 2.0, 0.55, 0.9, scene.object_material)

 m.object_transform=scene.OBJT

 return d,m
end

function sdf_iceshard_scene(scene,x,y,z)
 x,y,z=mult_point(x,y,z,scene.OBJT)

 -- Tilt the crystal slightly
 x=x-y*0.20
 z=z+y*0.10

 -- Octagonal cross section
 local ax=math.abs(x)
 local az=math.abs(z)*1.25
 local r=math.max(ax,az,(ax+az)*0.7071)

 -- Crystal shape
 local radius=0.55
 local h=y-(-0.20)
 local top=r+h*0.40-radius
 local bottom=r-h*1.05-radius

 local d=math.max(top,bottom)*0.6

 local m=scene.object_material
 m.object_transform=scene.OBJT

 return d,m
end

function broadphase_scene05(scene,options,ox,oy,oz,dx,dy,dz)
 local rox,roy,roz=mult_point(ox,oy,oz,scene.OBJT)
 local rdx,rdy,rdz=mult_point(dx,dy,dz,scene.OBJT)

 return ray_aabb(rox,roy,roz,rdx,rdy,rdz,options.max_dist, -1.35,-1.25,-0.60, 1.35, 1.25, 0.60)
end

--------------------------------------------------------------------------------------------------
-- Materials
function compute_light_and_snow(material, normal, ray_dir, world_pos)
 local diffuse=math.max(0,dot(normal[1],normal[2],normal[3],dir_light[1],dir_light[2],dir_light[3]))

 -- Transform to object space
 local lx,ly,lz=mult_point(world_pos[1],world_pos[2],world_pos[3],material.object_transform)

-- Snow coverage
 local snow_height=0.4
 local snow_amplitude=0.18
 local snow_frequency=2
 local snow_transition=0.08

 local snow_line=snow_height+simplex2(lx*snow_frequency,lz*snow_frequency)*snow_amplitude

 local coverage=math.max(0,math.min(1,(ly-snow_line)/snow_transition))

 return diffuse, coverage
end

function LIT_WITH_SNOW(material, normal, ray_dir, world_pos)
 local diffuse, coverage = compute_light_and_snow(material, normal, ray_dir, world_pos)

 -- Mix materials
 local c=bayer4(material.color2,material.color1,material.snow)

  -- Snow material with irregular boundary (mix snow in)
 c=bayer8(12,c,coverage)

 -- Light materials
 c=bayer4(c,RENDER_CONFIGS.dark_color[c+1],diffuse)

 return c,diffuse
end

function REFRACT_WITH_SNOW(material,normal,ray_dir,world_pos)
 local diffuse, coverage = compute_light_and_snow(material, normal, ray_dir, world_pos)

 -- Refract and tint
 local c=REFRACT(material,normal,ray_dir,world_pos)

 -- Mix in snow
 c=bayer8(12,c,coverage)

 -- Light the material
 c=bayer4(c,RENDER_CONFIGS.dark_color[c+1],0.4+diffuse*0.6)

 return c,diffuse
end

local INTRO={
    FADE_IN_TIME = 0.5,
    LIGHT_BURST = 8.8,
    LOGO_APPEAR = 9.0,
    LOGO_FADE_TIME = 0.5,
    FADE_OUT_TIME_START = 60,
    FADE_OUT_TIME = 1,
    FADE_OUT_TIME_DELAY = 2,
    ICESHARD_TIME = 5,
    ICESHARD_TIME_END = 10,
    HEART_TIME = 11,
    HEART_BLUE = 13,
    HEART_FADE_SPEED = 4,
    ICE_BUFFER=0x8000,
    MAT_HEART={
        shader=LIT_WITH_SNOW,
        color1=DEFAULT_MATERIALS.RED.color,
        color2=9,
        snow=0
    },
    MAT_ICESHARD={
        shader=LIT_WITH_SNOW,
        color1=9,
        color2=9,
        snow=0
    },
    time = 0,
    init_stage = 0,
    scroll1 = nil,
    scroll2 = nil,
    options={
        sample_step=2,
        max_steps=72,
        max_dist=18,
        epsilon=0.055,
        step_scale=0.65,
        normal_epsilon=0.05,
        compute_normals=true,
        ihp=true, -- interpolate_hit_pos
        focal_length=136,

        fog_enabled=false,
        fog_color=8,
        fog_mode="linear",  -- "linear" or "exp"
        fog_start=8,
        fog_end=12,
        fog_density=0.16,

        fade = 0.5,
        faded_color=-1
    },
    render_band = 0,
    render_bands = 3
}

INTRO.heart_scene={
 sdf=sdf_greet_scene,
 broadphase=broadphase_scene05,
 OBJT={1,0,0,0,1,0,0,0,1},
 axis={normalize(0,1,0)},
 object_material=INTRO.MAT_HEART
}

INTRO.iceshard_scene={
 sdf=sdf_iceshard_scene,
 broadphase=broadphase_scene05,
 OBJT={1,0,0,0,1,0,0,0,1},
 axis={normalize(0,1,0)},
 object_material=INTRO.MAT_ICESHARD
}

function setup_fade(delta_time)
    if ((INTRO.time > INTRO.ICESHARD_TIME) and (INTRO.time < INTRO.ICESHARD_TIME_END)) or
       (INTRO.time > INTRO.HEART_TIME) then
        INTRO.options.fade = math.min(1,INTRO.options.fade + delta_time * 4)
    else
        INTRO.options.fade = math.max(0,INTRO.options.fade - delta_time * 4)
    end
end


function intro(delta_time)

    if (INTRO.time == 0) then
        vbank(1)
        poke(0x03FF8, 15)
        cls(0) 

        if INTRO.init_stage == 0 then
            INTRO.init_stage = 1
            reset_background(123, 0, 0)

            ICE_TEXTURE.cell_size = 200
        end
        vbank(0)
        if ice_background(INTRO.init_stage) then
          memcpy(INTRO.ICE_BUFFER,0,16320)
                    
          INTRO.scroll1=new_scroller("GREETINGS ALL!      GREETINGS ALL!      ",{ 
              speed=100,
              y=80,
              size=2,
              strength=5,
              tint_color=nil,
              tint_scale=0.3,
              outline=11,
              loop = false
          })
          INTRO.scroll2=new_scroller("COVENANT PRESENTS <outline=12>ICESHARD<outline=11> - VISIONS FROM THE <outline=2>HEART<outline=11> OF <outline=12>WINTER<outline=11>...",{
              speed=80,
              y=120,
              size=1,
              strength=5,
              tint_color=nil,
              tint_scale=0.3,
              outline=11,
              loop=false
          })

          INTRO.options.fade = 0
          dir_light = {normalize(-0.4, 0.6, -0.7)}
          UTILS_DATA.fps_lock = 0
          RENDER_CONFIGS.rca = { 80, 160, 30, 100}
        else
          INTRO.init_stage = INTRO.init_stage + 1
          return
        end
    end

    vbank(0)

    if INTRO.time > INTRO.ICESHARD_TIME then
        cam_z = -4

        local scene = INTRO.heart_scene
        if (INTRO.time > INTRO.ICESHARD_TIME) and (INTRO.time < INTRO.HEART_TIME) then
            scene = INTRO.iceshard_scene
        end        

        local band = INTRO.render_band
        local bands = INTRO.render_bands

        -- Keep transformation and material consistent across bands
        if band == 0 then
            scene.OBJT = rotation_matrix(0,1,0,INTRO.time*2.5)
            setup_fade(delta_time)
            INTRO.MAT_HEART.snow = math.max(0,math.min(1,(INTRO.time-INTRO.HEART_BLUE)*2))
        end

        -- Split rendering area into horizontal bands
        local ymin = 30 + (band*71)//bands
        local ymax = 30 + ((band+1)*71)//bands-1

        -- Restore only the background of the current band
        local offset = ymin*120
        local size = (ymax-ymin+1)*120

        memcpy(offset,INTRO.ICE_BUFFER+offset,size)

        -- Render current band
        RENDER_CONFIGS.rca = {80,160,ymin,ymax}

        raymarch_interpolated(scene,INTRO.options)

        -- Advance band
        INTRO.render_band = (band+1)%bands

        RENDER_CONFIGS.rca = {0,239,0,135}
    else
        memcpy(0,INTRO.ICE_BUFFER,16320)
    end

    vbank(1)
    poke(0x03FF8, 15)
    cls(15) 

    INTRO.time = INTRO.time + delta_time    

    snow_update(delta_time, nil)
    snow_draw()

    INTRO.scroll1:run(delta_time)
    if INTRO.scroll2 ~= nil then
        INTRO.scroll2:run(delta_time) 
    end

    if (INTRO.time < INTRO.FADE_IN_TIME) then
        local x = 256 * math.max(0,(INTRO.time / INTRO.FADE_IN_TIME))
        rect(0,0,256-x,144, 0)
    end

    if (INTRO.scroll2 == nil) or (INTRO.scroll2:is_done()) then
        if (INTRO.scroll2 ~= nil) then
            INTRO.FADE_OUT_TIME_START = INTRO.time + INTRO.FADE_OUT_TIME_DELAY  
            INTRO.scroll2 = nil
        end
    end

    if (INTRO.time > INTRO.FADE_OUT_TIME_START) then
        local p = (INTRO.time - INTRO.FADE_OUT_TIME_START) / INTRO.FADE_OUT_TIME
        local x = 256 * p
        rect(0,0,x,144, 0)

        if p >= 1 then
            INTRO.time = 0
            INTRO.init_stage = 0
            return true
        end
    end    

    return false
end