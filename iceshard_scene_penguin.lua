
local PENGUIN
PENGUIN={
 time=0,
 render_band = 0,
 render_bands = 8,
 duration=44,
 fade_time=1,
 clear_color=7,

 -- Sequence
 show_middle_time=2,
 show_sides_time=9,
 refract_sides_time=14,
 normal_middle_time=19,
 refract_middle_time=27,
 heart_morph_time=32,
 heart_hold_duration=3,
 heart_morph_duration=4,

 flash_duration=0.4,
 flash_color=12,
 fade_time=1,

 -- Central SDF penguin
 sdf_camera_z=-5.0,
 sdf_rotation_speed=1.8,
 wing_speed=3,
 wing_amplitude=1.2,
 raymarch_options={
    sample_step=2,
    max_steps=72,
    max_dist=18,
    epsilon=0.055,
    step_scale=1,
    normal_epsilon=0.35,
    compute_normals=true,
    fast_normals=true,
    ihp=true, -- interpolate_hit_pos
    focal_length=136,
    edge_aware=true,
    edge_threshold=0.6
 },
 -- Polygonal penguins
 mesh_camera_z=-15,
 mesh_separation=9.5,
 mesh_scale=1.0,
 mesh_rotation_speed=1.5,
 mesh_bob_speed=2,
 mesh_bob_amplitude=0.15,

 -- Refraction
 refract_strength=16,

 -- Background
 wave_speed=2,
 wave_frequency=0.08,

 -- Other
 MAT_PENGUIN_REFRACT={
    shader=REFRACT,
    strength=32,
    frosted_color=12,
    tolerance=0.7,
    noise_scale=2,
    normal_perturb=0.0,
    remap_tint = RENDER_CONFIGS.color_remap_fiery,
    remap_strenght = 0
 },
 penguin_gradient_left={8,9,10,11,12},
 penguin_gradient_right={8,9,10,11,12},
 -- Refractive rotation speeds
 mesh_refract_left_x=0.8,
 mesh_refract_left_z=-0.6,
 mesh_refract_right_x=-1.1,
 mesh_refract_right_z=0.9,
 scene = 
 {
     sdf = function(scene,x,y,z)
         x,y,z = mult_point(x,y,z,scene.OBJT)
 
        local pd = 1000
        local pm
        local hd = 1000
        local hm

         local t = scene.morph_t or 0
        if t < 1 then
          pd,pm = sdf_penguin(x,y,z,PENGUIN.scene.override_material ~= nil)
        end
        if t > 0 then
          hd,hm = sdf_heart(x,y,z, 0,0,0, 2.0, 0.55, 0.9, PENGUIN_DEFS.MAT_BODY)
        end
 
         t = math.max(0, math.min(1, t))
 
         -- Smoothstep for nicer transition
         t = t*t*(3-2*t)
 
         local d = pd*(1-t) + hd*t
 
         -- Since the final material is usually overridden anyway,
         -- just pick one side of the morph for the base material.
         local m = (t < 0.5) and pm or hm
 
         m = PENGUIN.scene.override_material or m

         if not m then
    error(
        "Penguin material missing! pm="..tostring(pm)..
        " hm="..tostring(hm)..
        " MAT_BODY="..tostring(MAT_BODY)
    )
end

         m.object_transform = PENGUIN.scene.OBJT
 
         return d,m
     end,
     broadphase = broadphase_scene02,
 
     OBJT= {1,0,0,0,1,0,0,0,1},
     axis = {normalize(0.66, 1, 0)},
     morph_t = 0
 }
}

function penguin_background(t)
 local o=PENGUIN

 cls(8)

 for col=0,39 do
  local x=col*6
  local offset=(col%2)*2

  for y=offset,135,4 do

   local wave=math.sin(
    x*o.wave_frequency+
    y*0.04-
    t*o.wave_speed
   )

   wave=wave+0.5*math.sin(
    y*0.12+t*1.5
   )

   local color=8

   if wave>0.9 then
    color=10
   elseif wave>0 then
    color=9
   end

   draw_hexagon_pixel_side(x,y,color,8)
  end
 end
end

function penguin_draw_sdf(t,hex)
 local o=PENGUIN

 cam_x=0
 cam_y=0.15
 cam_z=o.sdf_camera_z
 cam_focal=136

 PENGUIN.render_band = (PENGUIN.render_band + 1) % PENGUIN.render_bands

 local band=PENGUIN.render_band
 local bands=PENGUIN.render_bands

 local ymin=(band*136)//bands
 local ymax=((band+1)*136)//bands-1

 local xmin=65
 local xmax=175

 RENDER_CONFIGS.rca={xmin,xmax,ymin,ymax}

 rect(xmin,ymin,xmax-xmin+1,ymax-ymin+1,PENGUIN.clear_color)

 set_camera_rotation(0,0,0)

 dir_light = {normalize(-0.4,0.6,-0.7)}

 local rotation_time=math.max(0,t-o.show_middle_time)

 --[[
 if t>o.heart_morph_time then
   local pre=o.heart_morph_time-o.show_middle_time
   local extra=(t-o.heart_morph_time)*0.25
   rotation_time=pre+extra
 end]]

 local angle=math.pi+rotation_time*o.sdf_rotation_speed
 PENGUIN.scene.OBJT=rotation_matrix(0,1,0,angle)

 -- Flapping wings
 local wings=(0.5+0.5*math.sin(t*o.wing_speed))*o.wing_amplitude

 update_penguin_wings(wings)

 -- Looking around
 update_penguin_eyes(math.sin(t*2),math.cos(t*1.5)*0.5,1)

 -- Reset feet
 update_penguin_feet(0,0,0,0)

 if hex then 
    raymarch_hex_side(PENGUIN.scene,PENGUIN.raymarch_options)
 else 
    raymarch_interpolated(PENGUIN.scene,PENGUIN.raymarch_options)
 end
end

function penguin_draw_meshes(t,refract)
 local o=PENGUIN

 cam_x=0
 cam_y=0
 cam_z=o.mesh_camera_z
 cam_focal=136

 set_camera_rotation(0,0,0)

 local separation=o.mesh_separation
 local angle=t*o.mesh_rotation_speed
 local scale=o.mesh_scale

 local bob=math.sin(t*o.mesh_bob_speed)*o.mesh_bob_amplitude

 local tilt=math.sin(t*1.5)*0.12

 local rotation_time=math.max(0,t-o.show_sides_time)
 local angle=rotation_time*o.mesh_rotation_speed

 if refract then
   local rt=math.max(0,t-o.refract_sides_time)
  
   local lx=rt*o.mesh_refract_left_x
   local ly=math.pi+angle
   local lz=tilt+rt*o.mesh_refract_left_z
  
   local rx=rt*o.mesh_refract_right_x
   local ry=math.pi-angle
   local rz=-tilt+rt*o.mesh_refract_right_z
  
   render_mesh_refract_palette(penguin_model,-separation,bob - 2.5,0,lx,ly,lz,scale,o.refract_strength)
   render_mesh_refract_palette(penguin_model,separation,-bob - 2.5,0,rx,ry,rz,scale,o.refract_strength)
 else
   render_mesh(penguin_model,-separation,bob - 2.5,0,0,math.pi+angle,tilt,scale,PENGUIN.penguin_gradient_left)
   render_mesh(penguin_model,separation,-bob - 2.5,0,0,math.pi-angle,-tilt,scale,PENGUIN.penguin_gradient_right)
 end
end

function penguin_flash(t)
 local o=PENGUIN

 local age=t-o.show_middle_time

 if t>=o.show_sides_time then
  age=t-o.show_sides_time
 end

 if t>=o.refract_sides_time then
  age=t-o.refract_sides_time
 end

 if t>=o.normal_middle_time then
  age=t-o.normal_middle_time
 end

 if t>=o.refract_middle_time then
  age=t-o.refract_middle_time
 end

 if age<0 or age>=o.flash_duration then
  return
 end

 local level=math.ceil(4*(1-age/o.flash_duration))
 local color=o.flash_color

 if level==4 then
  cls(color)
  return
 end

 for y=0,135,2 do
  for x=0,239,2 do
   pix(x,y,color)

   if level>=2 then
    pix(x+1,y+1,color)
   end

   if level>=3 then
    pix(x+1,y,color)
   end
  end
 end
end

function run_penguin(delta_time)
 local o=PENGUIN

  if (PENGUIN.time == 0) then
    dir_light = {normalize(-0.4, 0.6, -0.7)}
    UTILS_DATA.fps_lock=0
 end

 PENGUIN.time=PENGUIN.time+delta_time
 if PENGUIN.time < o.fade_time then
    vbank(1)
    cls(PENGUIN.clear_color)
 end

 local t=PENGUIN.time

 local show_middle=t>=o.show_middle_time
 local show_sides=t>=o.show_sides_time

 local hex_middle=t<o.normal_middle_time
 local refract_middle=t>=o.refract_middle_time
 local refract_sides=t>=o.refract_sides_time

 -- Background
 vbank(0)

 penguin_background(t)

 if refract_middle then
  memcpy(0x8000,0x0000,16320)
 end

 -- Foreground
 vbank(1)
 poke(0x3FF8,PENGUIN.clear_color) 

 -- Central SDF penguin
 if show_middle then
   PENGUIN.scene.override_material= refract_middle and o.MAT_PENGUIN_REFRACT or nil

   local morph_t=0
   if t>=o.heart_morph_time then
     morph_t=(t-o.heart_morph_time)/o.heart_morph_duration
     if morph_t>1 then morph_t=1 end
   end

   PENGUIN.scene.morph_t=morph_t
   o.MAT_PENGUIN_REFRACT.strength = (1 - morph_t) * 32 + morph_t * 8

   if morph_t > 0.25 then
    o.MAT_PENGUIN_REFRACT.remap_strenght = morph_t*morph_t
   else
    o.MAT_PENGUIN_REFRACT.remap_strenght = 0
   end

   penguin_draw_sdf(t,hex_middle)
 end

 -- Polygonal penguins
 rect(0,0,65,136,PENGUIN.clear_color)
 rect(175,0,65,136,PENGUIN.clear_color)

 if show_sides then
  penguin_draw_meshes(t,refract_sides)
 end

 -- Flash overlay
 penguin_flash(t)

 -- Scene transition
 if (iris_fade(PENGUIN.time,o.duration,o.fade_time)) then
    PENGUIN.time  = 0
    PENGUIN.render_band = 0
    return true
 end
end

function penguin_copper(line)
 local s=get_shine(line,PENGUIN.time,3,0.8,16)

 vbank(0)
 palette_shine(9,s,59,93,201,140,200,255)
 palette_shine(10,s,65,166,246,200,245,255)
 vbank(1)
 palette_shine(9,s,59,93,201,140,200,255)
 palette_shine(10,s,65,166,246,200,245,255)
 palette_shine(2,s,177,62,83,255,150,90)
 palette_shine(3,s,239,125,87,255,230,150)

 --gradient_color(10, line, 0, 136, 255, 255, 0, 255, 0, 0)

end