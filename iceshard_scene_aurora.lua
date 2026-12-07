--------------------------------------------------------------------------------------------------
-- Scenes
function sdf_heart_scene(scene,x,y,z)
 x,y,z=mult_point(x,y,z,scene.OBJT)
 
 local d,m=sdf_heart(x,y,z, 0,0,0, 2.0, 0.55, 0.9, scene.object_material)

 m.object_transform=scene.OBJT

 return d,m
end

-- Update an existing terrain mesh's heights
function update_terrain_mesh(mesh,travel)
 local opt=mesh.terrain_options
 local spacing=mesh.terrain_spacing

 -- Keep the mesh aligned to a world-space grid
 local origin=math.floor(travel/spacing)*spacing

 -- Only regenerate when we cross a grid boundary
 if mesh._terrain_origin_z==origin then return end
 mesh._terrain_origin_z=origin

 local cols=mesh.terrain_cols
 local rows=mesh.terrain_rows

 local freq=opt.frequency or 0.06
 local height=opt.height or 4
 local base=opt.base_height or 0
 local octaves=opt.octaves or 4
 local lacunarity=opt.lacunarity or 2
 local gain=opt.gain or 0.5
 local seed=opt.seed or 0

 for iz=0,rows do
  local z=origin+iz*spacing

  for ix=0,cols do
   local v=mesh.vertices[iz*(cols+1)+ix+1]

   v[3]=z
   v[2]=base+height*fbm2(
    v[1]*freq,z*freq,
    octaves,lacunarity,gain,seed
   )
  end
 end

 prepare_mesh(mesh)
 -- Bake diffuse lighting into each triangle
 local snow_start=opt.snow_start or 0.65
 local snow_end=opt.snow_end or 1.0
 local snow_inv=1/(snow_end-snow_start)

 for i=1,#mesh.triangles do
  local face=mesh.triangles[i]

  face.diffuse=math.max(0,face[4]*dir_light[1]+face[5]*dir_light[2]+face[6]*dir_light[3])

  face.snow=math.max(0,math.min(1,(face[5]-snow_start)*snow_inv))
 end
end

-- Generate a terrain mesh
-- cols,rows: number of grid cells
-- spacing: world-space distance between vertices
function new_terrain_mesh(cols,rows,spacing,options)
 local mesh={
    vertices={},
    triangles={},
    terrain_options=options or {},
    terrain_cols=cols,
    terrain_rows=rows,
    terrain_spacing=spacing
 }

 local verts=mesh.vertices
 local tris=mesh.triangles

 -- Generate flat grid vertices
 for iz=0,rows do
  for ix=0,cols do
   local x=(ix-cols*0.5)*spacing
   local z=iz*spacing

   verts[#verts+1]={x,0,z}
  end
 end

 -- Generate triangles (upward-facing normals)
 for iz=0,rows-1 do
  for ix=0,cols-1 do
   local a=iz*(cols+1)+ix+1
   local b=a+1
   local c=a+cols+1
   local d=c+1

   tris[#tris+1]={a,c,b}
   tris[#tris+1]={b,c,d}
  end
 end

 update_terrain_mesh(mesh,0)
 return mesh
end

-- Directional lighting with slope-dependent snow
function SNOW_PREBAKE_LIT(material,normal,ray_dir,world_pos,face,scale)
 local bx=current_x
 local by=current_y

 if scale and scale~=1 then
  bx=bx//scale
  by=by//scale
 end

 local threshold=(RENDER_CONFIGS.bayer_matrix8[
  (by&7)*8+(bx&7)+1]+0.5)/64

 local color=face.snow>=threshold
  and material.snow_color or material.color

 local threshold=(RENDER_CONFIGS.bayer_matrix2[
  (by&1)*2+(bx&1)+1]+0.5)/4

 if face.diffuse>=threshold then
  return color,face.diffuse
 end

 return RENDER_CONFIGS.dark_color[color+1],face.diffuse
end

local AURORA={
    terrain=nil,
    terrain_scroll=0,
    MAT_TERRAIN={
        shader=SNOW_PREBAKE_LIT,
        color=14,           -- Exposed ice/rock
        snow_color=12,      -- Snow
        snow_start=0.65,    -- Start accumulating snow
        snow_end=1.0,      -- Fully snow-covered
        per_pixel=true
    },
    scene_heart_refract={
        sdf=sdf_heart_scene,
        broadphase=broadphase_scene05,
        OBJT={1,0,0,0,1,0,0,0,1},
        OBJT_AXIS={normalize(0,1,0)},
        OBJT_SPEED=2.5,
        object_material={
            shader=REFRACT,
            tint_color=DEFAULT_MATERIALS.BLUE.color,
            tint_scale = 0.15,
            strength = 12,
            frosted_color= 11,
            tolerance = 0.95,
            normal_perturb=0,
        },
    },
    sro={
        sample_step=2,
        max_steps=40,
        max_dist=18,
        epsilon=0.055,
        normal_epsilon=0.35,
        compute_normals=true,
        fast_normals=true,
        ihp=true, -- interpolate_hit_pos
        focal_length=136,

        fog_enabled=false,
        fog_color=8,
        fog_mode="linear",  -- "linear" or "exp"
        fog_start=8,
        fog_end=12,
        fog_density=0.16,

        fade = 0,
        faded_color=15
    },
    REFRACT_FADE_SPEED = 0.5,    
    prev_scene = nil,
    sky_color=8,
    top_color=1,    -- purple-ish
    bottom_color=6, -- green/cyan-ish
    bright_color=7, -- highlight
    y0=0,
    y1=60,
    DURATION=18,
    IRIS_TIME=1.0,
    time = 0,
    raymarch_time = 0,
    render_band = 0,
    render_bands = 5
}

-------------------------------------------------------------------------------------------------
-- Aurora background

function aurora_background(t)
 -- Oscillating aurora position
 --local center_x=120+55*math.sin(t*0.25)
 local center_x=120
 local width=100
 
 -- A few big curtains
 for x=math.max(0,math.floor(center_x-width)),math.min(239,math.ceil(center_x+width)) do
  current_x=x

  -- Coordinates relative to the aurora center
  local u=x-center_x

  -- One broad curtain with smooth sides
  local edge=1-math.abs(u)/width
  local curtain=math.max(0,math.min(1,edge/0.3))

  -- Smoothstep
  curtain=curtain*curtain*(3-2*curtain)

  if curtain>0.03 then
    local bottom=AURORA.y1+12*math.sin(u*0.035)+6*math.sin(u*0.11)+12*math.sin(t*0.45+u*0.025)

   if bottom<AURORA.y0 then bottom=AURORA.y0 end
   if bottom>100 then bottom=100 end

   local yEnd=math.min(135,math.floor(bottom))
   local inv_height=1/math.max(1,bottom-AURORA.y0)
   local bx=x%4
   
   for y=AURORA.y0,yEnd,2 do
     -- One aurora sample for two vertical pixels
     local h=math.min(1,(y+0.5-AURORA.y0)*inv_height)
   
     local vertical=1
     if h>0.78 then
       local q=math.min(1,(h-0.78)/0.22)
       vertical=1-q*q*(3-2*q)
     end
   
     local strength=curtain*vertical
   
     if strength>0.02 then
       -- Calculate the gradient only once
       local c1,c2,grad
   
       if h<0.4 then
         c1,c2,grad=7,AURORA.top_color,h/0.4
       else
         c1,c2,grad=AURORA.bottom_color,7,(h-0.4)/0.6
       end
   
       -- Draw both pixels with their own Bayer threshold
       for dy=0,1 do
         local py=y+dy
   
         if py<=yEnd then
           local threshold=(RENDER_CONFIGS.bayer_matrix4[(py%4)*4+bx+1]+0.5)/16
           if strength>=threshold then
             pix(x,py,grad>=threshold and c1 or c2)
           end              
         end
       end
     end
   end
  end
 end
end

function aurora_draw_refract_scene(scene, delta_time)
    local current_scene = prev_scene
    if (scene == nil) then
        if (AURORA.sro.fade > 0) then
            AURORA.sro.fade = math.max(0, AURORA.sro.fade - delta_time * AURORA.REFRACT_FADE_SPEED)
            scene = AURORA.prev_scene
        end
    else        
        if (AURORA.sro.fade < 1) then
            AURORA.sro.fade = math.min(1, AURORA.sro.fade + delta_time * AURORA.REFRACT_FADE_SPEED)
        end
        AURORA.prev_scene = scene
    end

    if (scene ~=nil) then
        local axis = scene.OBJT_AXIS
        scene.OBJT=rotation_matrix(axis[1], axis[2], axis[3],AURORA.raymarch_time*scene.OBJT_SPEED)
        raymarch_interpolated(scene, AURORA.sro)
    end
end

function aurora_get_scene()
    if (AURORA.raymarch_time > 4) and (AURORA.raymarch_time < 16) then
        local material = AURORA.scene_heart_refract.object_material
        if (AURORA.raymarch_time < 6) then
            material.tint_scale = 0.8
        elseif (AURORA.raymarch_time < 8) then
            local t = (AURORA.raymarch_time - 6) / 2
            material.tint_scale = t * 0.0 + (1-t) * 0.8
        else
            material.tint_scale = 0.0
        end
        return AURORA.scene_heart_refract
    end

    return nil
end

function aurora_scene(delta_time)
    if (AURORA.time == 0) then
        dir_light={normalize(-1,0.5,0)}
    
        AURORA.terrain=new_terrain_mesh(12,12,8.0,{
            frequency=0.04,
            height=8,
            base_height=-2,
            octaves=2,
            lacunarity=2,
            gain=0.5,
            seed=123
        })
        RENDER_CONFIGS.rca = { 20, 219, 0, 135}
        AURORA.sro.fade = 0
        UTILS_DATA.fps_lock = 0
    end
    AURORA.time = AURORA.time + delta_time
    AURORA.terrain_scroll=AURORA.terrain_scroll+25*delta_time

    update_terrain_mesh(AURORA.terrain,AURORA.terrain_scroll)

    snow_update(delta_time, nil)

    -- Camera moves continuously through world space
    cam_x=0
    cam_y=8
    cam_z=-6+AURORA.terrain_scroll

    camera_look_at(0,cam_y,8+AURORA.terrain_scroll)

    vbank(0)
    cls(AURORA.sky_color)
    aurora_background(AURORA.time)
    RENDER_CONFIGS.rca = { 20, 219, 0, 135}
    draw_mesh_sort(AURORA.terrain,nil,AURORA.MAT_TERRAIN)
    snow_draw()

    rect(0,0,20,136,0)
    rect(220,0,20,136,0)

    -- Copy bank 0 framebuffer into MAP RAM
    memcpy(0x8000,0x0000,16320)

    vbank(1)
    poke(0x03FF8, 15)
    if (AURORA.time < AURORA.IRIS_TIME) then
        cls(15)
    end

    cam_x = 0
    cam_y = 0.25
    cam_z = -3

    AURORA.render_band = (AURORA.render_band + 1) % AURORA.render_bands

    local band=AURORA.render_band
    local bands=AURORA.render_bands

    if band == 0 then
        AURORA.raymarch_time = AURORA.time
    end
    
    local ymin=25 + (band*100)//bands
    local ymax=26 + ((band+1)*100)//bands-1

    RENDER_CONFIGS.rca={60,180,ymin,ymax}

    rect(RENDER_CONFIGS.rca[1], RENDER_CONFIGS.rca[3], RENDER_CONFIGS.rca[2] - RENDER_CONFIGS.rca[1], RENDER_CONFIGS.rca[4]-RENDER_CONFIGS.rca[3],15)
    aurora_draw_refract_scene(aurora_get_scene(),delta_time)

    -- Iris overlay, on vbank(1), after refraction
    RENDER_CONFIGS.rca = { 0, 239, 0, 135}
    if (iris_fade(AURORA.time-delta_time, AURORA.DURATION, AURORA.IRIS_TIME)) then
        AURORA.time = 0
        AURORA.render_band = 0
        RENDER_CONFIGS.rca = { 0, 239, 0, 135}
        return true
    end
end


function aurora_copper(line)
 local r,g,b=get_gradient_color(line,0,110,12,86,36,41,54,111)
 vbank(0)
 set_palette_color(AURORA.sky_color,r,g,b)
 vbank(1)
 set_palette_color(AURORA.sky_color,r,g,b)
end