local FOREST
FOREST = 
{
    NX=81,
    NY=31,
    NZ=96,
    CELL=0.25,
    X0=-10,
    Y0=-0.5,
    Z0=0,
    PERIOD=0,
    PATH_WIDTH=4.6,
    TREE_SPACING=3,
    DURATION=25,
    render_bands=8,
    render_band=0,

    MATERIALS={
        TRUNK={shader=POINT_LIT,color=2, dark=1},
        LEAVES1={shader=POINT_LIT,color=7, dark=0},
        LEAVES2={shader=POINT_LIT,color=6, dark=0},
        SNOW={shader=POINT_LIT,color=12, dark=15},
        GROUND={shader=POINT_LIT,color=11, dark=8},
        PATH={shader=POINT_LIT,color=14, dark=0},
        LIGHT={shader=UNLIT,color=4}
    },
    LIGHT_RADIUS=0.5,
    options={
        sample_step=3,
        max_steps=72,
        max_dist=24,
        epsilon=0.055,
        step_scale=0.65,
        compute_normals=true,
        interpolate_normals=false,
        ihp=true, -- interpolate_hit_pos
        focal_length=120,
        interleave=false,
        edge_aware=true,
        edge_threshold=0.6,

        fog_enabled=true,
        fog_color=0,
        fog_mode="linear",
        fog_start=10,
        fog_end=24,

        walk_speed=3.0,
        camera_side_x=10.5,
        camera_height=6.0,
        camera_z_offset=-1.0,
        camera_target_height=1.1,
        camera_target_lead=1.0
    },
    trees={
    },    
    penguin_z=0,
    magic={
        particles={},
        accumulator=0,
        rate=60,
        lifetime=1.7,
        gravity=1,
        color=4,
        max_particles=120
    },
    scroller=new_scroller("THE BEAUTY OF A SNOWFLAKE LIES IN ITS COMPLEXITY... AT LEAST THAT'S MY EXCUSE FOR WRITING A TIC80 RAYMARCHER!",
        {
            speed=45,
            y=68,
            size=0.8,
            strength=3,
            tint_color=4,
            tint_scale=1,
            outline=3,
            loop=false,
            transform={
                x=88,
                y=0,
                angle=math.pi/2
            }
        }),
    time=0
}
FOREST.PERIOD=FOREST.NZ*FOREST.CELL

function forest_tree_sdf(tree,r,y)
 local h=tree.h

 -- Trunk
 local d=sdf_cylinder_radial(r,y,tree.trunk_r,h*0.45)
 local m=FOREST.MATERIALS.TRUNK

 -- Lower foliage cone
 local cy=y-h*0.23
 local ch=h*0.55

 local sd=sdf_cone_radial(r,cy,tree.r,ch)

 if sd<d then
  d=sd

  if cy>ch*(1-tree.snow) then
   m=FOREST.MATERIALS.SNOW
  else
   m=FOREST.MATERIALS.LEAVES1
  end
 end

 -- Upper foliage cone
 cy=y-h*0.52
 ch=h*0.48

 sd=sdf_cone_radial(r,cy,tree.r*0.72,ch)

 if sd<d then
  d=sd

  if cy>ch*(1-tree.snow) then
   m=FOREST.MATERIALS.SNOW
  else
   m=FOREST.MATERIALS.LEAVES2
  end
 end

 return d,m
end

function forest_ground_material(x)
   if math.abs(x)<FOREST.PATH_WIDTH*0.5 then
      return FOREST.MATERIALS.PATH
   end

   return FOREST.MATERIALS.GROUND
end

function forest_raw_sdf(x,y,z)
 local best=y
 local material=forest_ground_material(x)

 local period=FOREST.PERIOD
 local half=period*0.5
 
 for i=1,#FOREST.trees do
  local tree=FOREST.trees[i]

  local dx=x-tree.x

  -- Shortest periodic distance along Z
  local dz=(z-tree.z+half)%period-half

  local r=math.sqrt(dx*dx+dz*dz)

  -- Cheap rejection using the maximum tree radius
  if r-tree.r<best then
   local d,m=forest_tree_sdf(tree,r,y)

   if d<best then
    best=d
    material=m 
   end
  end
 end

 return best,material
end

function forest_scene_sdf(scene,x,y,z)
 return sdf_cache_sample(FOREST.grid,x,y,z)
end

function forest_surface_material(scene,x,y,z,m)
 if m then return m end

 return sdf_cache_material(FOREST.grid,x,y,z) or forest_ground_material(x)
end

function forest_scene_normal(scene,x,y,z,material)
 return sdf_cache_normal(FOREST.grid,x,y,z)
end

FOREST.scene={
    sdf=forest_scene_sdf,
    surface_material=forest_surface_material,
    normal=forest_scene_normal,
}
FOREST.grid=new_sdf_cache(FOREST.NX,FOREST.NY,FOREST.NZ,FOREST.CELL,
                          FOREST.X0,FOREST.Y0,FOREST.Z0,
                          forest_raw_sdf,
                          {
                            store_materials=true,
                            wrap_z=true,
                            outside=0.5,
                            outside_sdf=function(x,y,z)
                                return math.min(y,0.5)
                            end
                          })

function forest_make_trees()
 local seed=12345

 -- Local deterministic RNG, doesn't affect other scenes
 function rnd()
  seed=(seed*1664525+1013904223)%4294967296
  return seed/4294967296
 end

 local nz=math.floor(FOREST.PERIOD/FOREST.TREE_SPACING)

 for side=-1,1,2 do
  for row=0,1 do
   for iz=0,nz-1 do
    local x=side*(4.25+row*3.25)
    x=x+(rnd()-0.5)*0.7

    local z=(iz+0.5)*FOREST.TREE_SPACING
    z=(z+(rnd()-0.5)*2)%FOREST.PERIOD

    local h=4.0+rnd()*1.8
    local r=0.9+rnd()*0.4

    FOREST.trees[#FOREST.trees+1]={
     x=x,
     z=z,
     h=h,
     r=r,
     trunk_r=0.20+rnd()*0.10,
     snow=0.35+rnd()*0.15
    }
   end
  end
 end
end

forest_make_trees()

function forest_update_light(t)
 point_light.x=1.0*math.sin(t*1.5)
 point_light.y=2.2+0.4*math.sin(t*1.7)
 point_light.z=FOREST.penguin_z+1.6*math.cos(t*0.9)

 point_light.radius=8
 point_light.intensity=1.5
 point_light.ambient=0.1
end

function forest_update_camera_side(t)
 FOREST.penguin_z=t*FOREST.options.walk_speed

 -- Small optional motion so it doesn't feel dead static
 local drift=0.15*math.sin(t*0.5)
 local bob=0.12*math.sin(t*0.8)

 cam_x=FOREST.options.camera_side_x+drift
 cam_y=FOREST.options.camera_height+bob
 cam_z=FOREST.penguin_z+FOREST.options.camera_z_offset

 camera_look_at(0,FOREST.options.camera_target_height, FOREST.penguin_z+FOREST.options.camera_target_lead)
end

function forest_update_camera(t)
 FOREST.penguin_z=t*FOREST.options.walk_speed

 local orbit_speed=0.14
 local angle=t*orbit_speed

 local rx=FOREST.options.camera_side_x or 7.0
 local rz=FOREST.options.camera_side_x or 5.0
 local h=FOREST.options.camera_height or 4.5

 cam_x=math.cos(angle)*rx
 cam_y=h+0.35*math.sin(t*0.7)
 cam_z=FOREST.penguin_z+math.sin(angle)*rz

 camera_look_at(0,FOREST.options.camera_target_height,FOREST.penguin_z)
end

function draw_depth_sphere(x,y,z,
 inner_r,outer_r,glow_r,inner_color,outer_color)

 local sx,sy,sz=world_to_screen(x,y,z)
 if not sx or sz<=0.001 then return end

 local k=cam_focal/sz

 local ri=inner_r*k
 local ro=outer_r*k
 local rg=glow_r*k

 local ri2=ri*ri
 local ro2=ro*ro
 local rg2=rg*rg

 local inv_outer=1/(ro2-ri2)
 local inv_glow=1/(rg2-ro2)

 -- Constant radial depth
 local dx=x-cam_x
 local dy=y-cam_y
 local dz=z-cam_z
 local depth=math.sqrt(dx*dx+dy*dy+dz*dz)

 local x0=math.max(0,math.floor(sx-rg))
 local x1=math.min(239,math.ceil(sx+rg))
 local y0=math.max(0,math.floor(sy-rg))
 local y1=math.min(135,math.ceil(sy+rg))

 for py=y0,y1 do
  local oy=py-sy
  local oy2=oy*oy
  local bayer_row=(py%4)*4+1

  for px=x0,x1 do
   local ox=px-sx
   local d2=ox*ox+oy2

   if d2<=rg2 then
    local color=-1

    if d2<=ri2 then
     -- Solid inner core
     color=inner_color
    else
     local threshold=(
      RENDER_CONFIGS.bayer_matrix4[bayer_row+px%4]+0.5
     )/16

     if d2<=ro2 then
      -- Inner to outer color
      local t=(d2-ri2)*inv_outer
      color=t>=threshold and
            outer_color or inner_color
     else
      -- Outer color to transparency
      local t=(d2-ro2)*inv_glow
      if t<threshold then
       color=outer_color
      end
     end
    end

    if color>=0 and
       depth<raymarch_depth_at(px,py) then
     pix(px,py,color)
    end
   end
  end
 end
end

function forest_update_magic(dt)
 local m=FOREST.magic
 local particles=m.particles

 -- Update existing particles
 local i=1

 while i<=#particles do
  local p=particles[i]

  p.age=p.age+dt

  if p.age>=p.life then
   particles[i]=particles[#particles]
   particles[#particles]=nil
  else
   p.vy=p.vy-m.gravity*dt

   p.x=p.x+p.vx*dt
   p.y=p.y+p.vy*dt
   p.z=p.z+p.vz*dt

   i=i+1
  end
 end

 -- Emit new particles
 m.accumulator=m.accumulator+dt*m.rate

 while m.accumulator>=1 do
  m.accumulator=m.accumulator-1

  if #particles<m.max_particles then
   particles[#particles+1]={
    x=point_light.x + math.random() * 0.6,
    y=point_light.y + math.random() * 0.6,
    z=point_light.z + math.random() * 0.6,

    vx=(math.random()-0.5)*0.6,
    vy=(math.random()-0.5)*0.4,
    vz=(math.random()-0.5)*0.6,

    age=0,
    life=m.lifetime*(0.7+math.random()*0.6)
   }
  end
 end
end

function forest_draw_magic()
 local m=FOREST.magic

 for i=1,#m.particles do
  local p=m.particles[i]

  local sx,sy,sz=world_to_screen(p.x,p.y,p.z)

  if sx and sz>0.001 then
   sx=math.floor(sx+0.5)
   sy=math.floor(sy+0.5)

   local dx=p.x-cam_x
   local dy=p.y-cam_y
   local dz=p.z-cam_z

   local depth=math.sqrt(dx*dx+dy*dy+dz*dz)

   local t=p.age/p.life

   local r=t<0.5 and 1 or 0
   local color=t<0.25 and 12 or t<0.5 and 4 or t<0.75 and 3 or 2

   for oy=-r,r do
    local py=sy+oy
    local w=r-math.abs(oy)

    if py>=0 and py<136 then
     for ox=-w,w do
      local px=sx+ox

      if px>=0 and px<240 and depth<raymarch_depth_at(px,py) then
       pix(px,py,color)
      end
     end
    end
   end
  end
 end
end

function bake_forest()
 if FOREST.grid.ready then return true end

 if sdf_cache_bake_slice(FOREST.grid) then
  sdf_cache_bake_normals(FOREST.grid)
 end

 cls(0)
 print("WAITING FOR TREES TO GROW...",45,53,6)
 rect(40,71,160,6,1)
 rect(40,71,160*FOREST.grid.baked/FOREST.NZ,6,6)

 return FOREST.grid.ready
end


function run_forest(delta_time)
 if (FOREST.time == 0) then
    vbank(0)
    cls(0)
 end
 UTILS_DATA.fps_lock=0
 vbank(0)

 FOREST.time=FOREST.time+delta_time

 local band=FOREST.render_band
 local bands=FOREST.render_bands

 -- Keep camera and light consistent across bands
 --if band==0 then
  forest_update_camera(FOREST.time)
  forest_update_light(FOREST.time)
 --end

 forest_update_magic(delta_time)

 -------------------------------------------------------------------------------------------------
 -- Partial raymarching

 local ymin=(band*136)//bands
 local ymax=((band+1)*136)//bands-1

 RENDER_CONFIGS.rca={0,239,ymin,ymax}

 raymarch_interpolated(FOREST.scene,FOREST.options)

 RENDER_CONFIGS.rca={0,239,0,135}

 FOREST.render_band=(band+1)%bands

 -------------------------------------------------------------------------------------------------
 -- Full-rate overlays

 vbank(1)
 poke(0x3FF8,7)
 cls(7)

 draw_depth_sphere(point_light.x,point_light.y,point_light.z,0.3,0.45,0.75,12,4)

 forest_draw_magic()

 snow_update(delta_time,nil)
 snow_draw()

 FOREST.scroller:run(delta_time * 1.5)

 if iris_fade(FOREST.time,30,1) then
  FOREST.time=0
  FOREST.render_band=0
  return true
 end
end
