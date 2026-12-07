--------------------------------------------------------------------------------------------------
-- Scene 04 - Precomputed voxel SDF ice cave
-- Positive = tunnel air, negative = solid ice.
-- Voxel values are signed distances quantized to 1/16 world unit.
local CAVE

function sdf_scene04(scene,x,y,z)
 return sdf_cache_sample(CAVE.grid,x,y,z),scene.material
end

function CAVE_TEXTURE(material,normal,ray_dir,world_pos)
 local x,y,z=world_pos[1],world_pos[2],world_pos[3]

 local a=math.sin(x*1.5+y*0.8+z*1.6)
 local b=math.sin(x*3.4-y*0.6+z*3.0)

 local ab=math.abs(b)

 local n=0.68+0.23*a+0.14*b-0.36*ab+0.10*math.abs(a)*ab

 local colors=material.colors
 local v=n*(#colors-1)
 local iv=v//1

 local threshold=(RENDER_CONFIGS.bayer_matrix2[(current_y&1)*2+(current_x&1)+1]+0.5)*0.25

 local index=iv+1

 if v-iv>=threshold then
  index=index+1
 end

 return colors[index],1
end

CAVE={
  NX=32,
  NY=24,
  NZ=64,
  CELL=0.75,
  X0=-12,
  Y0=-9,
  Z0=0,
  nodes={},
  edges={},
  chambers={},
  main_count=0,
  main_length=0,
  main_segments={},
  GREETS_START=4.0,
  -- Delays are relative to CAVE.GREETS_START, in seconds.
  greets={
    {delay=0, text="GREETINGS GO OUT TO", y=40, size=1.5, speed=85, outline=12},
    {delay=5.5, text="JEENIO - CRY0 - PSENOUGH - TENFOUR - GR9YFOX - ALIEN - PAULOFALCAO - KEVINH - MIRAGE - SARUGA - EDD - M3RLOCKSHOLMES - BADDAD - LFO - GARGAJ - NUSAN - TEADRINKER - IQ", y=70, size=0.7, speed=80, outline=3},
    {delay=6, text="ALTAIR - BRAINSTORM - BYTERAPERS - CAMARADAS - DESIRE - FAIRLIGHT - GASPODE - JUMALAUTA - LIA - MERCURY - NUANCE - OXYGENE - RGBA - SPACE LOGISTICS - SPECTRALS - STARDUST - TBL - TEAM210 - TPOLM - TWITCH ELITE", y=92, size=0.7, speed=85, outline=4},
    {delay=6.5, text="ASD - BUS ERROR COLLECTIVE - CONSPIRACY - EPOQE - FARBRAUSCH - GREY MARCHERS - KONSUMER - LOGICOMA - NAH-KOLOR - OTOMATA LABS - RAZER 1911 - SMFX - SPECTROX - STILL - TELETYPE CORPORATION - TRSI - ZYMOSIS", y=118, size=0.7, speed=90, outline=5},
    {delay=36, text="AND EVERYBODY THAT I MIGHT HAVE FORGOTTEN... SORRY!", y=40, size=0.8, speed=85, outline=4},
  },
  time = 0,
  render_band = 0,
  render_bands = 3,
  scrollers=nil,
  scene=nil,
  options={
    sample_step=4,
    max_steps=72,
    max_dist=13,
    epsilon=0.055,
    step_scale=0.65,
    normal_epsilon=0.35,
    compute_normals=false,
    fast_normals=true,
    ihp=true, -- interpolate_hit_pos
    focal_length=136,

    fog_enabled=true,
    fog_color=8,
    fog_mode="linear",  -- "linear" or "exp"
    fog_start=8,
    fog_end=12,
    fog_density=0.16,   -- Used only for "exp"

    auto_camera=true,
    camera_speed=5,
    look_ahead=2.5,
    -- When auto_camera=false:
    -- cam_x=0, cam_y=0, cam_z=4, yaw=0, pitch=0, roll=0
  }
}
CAVE.scene={
  sdf=sdf_scene04,
  material={
    shader=CAVE_TEXTURE,
    colors={8,9,9,10,9,10,11},
    surface_colors={
      [8]=9,
      [9]=10,
      [10]=11,
      [11]=12,
      [12]=12
    },
    surface_scale=0.025,
    surface_threshold=0.4
  },
  normal_epsilon=0.35,   -- Larger than the global value for coarse voxels
}

function cave_add_node(x,y,z)
 CAVE.nodes[#CAVE.nodes+1]={x=x,y=y,z=z,links={}}
 return #CAVE.nodes
end

function cave_add_edge(ia,ib,r)
 local a,b=CAVE.nodes[ia],CAVE.nodes[ib]
 local dx,dy,dz=b.x-a.x,b.y-a.y,b.z-a.z
 CAVE.edges[#CAVE.edges+1]={
  a=ia,b=ib,r=r,
  x=a.x,y=a.y,z=a.z,
  dx=dx,dy=dy,dz=dz,
  inv=1/(dx*dx+dy*dy+dz*dz)
 }
 local eid=#CAVE.edges
 a.links[#a.links+1]=eid
 b.links[#b.links+1]=eid
end

function cave_make_graph()
 -- Main loop, clockwise when viewed from above
 -- Coordinates: X, Y, Z
 local points={
  { 3.8, 0.0, 9.0},
  { 3.9, 0.4,14.0},
  { 3.6,-0.4,19.0},
  { 3.8, 0.3,24.0},
  { 3.7,-0.2,29.0},
  { 3.9, 0.4,34.0},
  { 3.8, 0.0,38.0},
  { 2.8, 0.1,41.0},
  { 0.0, 0.5,42.5},
  {-2.8, 0.1,41.0},
  {-3.8, 0.0,38.0},
  {-3.9,-0.2,34.0},
  {-3.7, 0.3,29.0},
  {-3.8,-0.2,24.0},
  {-3.6, 0.3,19.0},
  {-3.9, 0.0,14.0},
  {-3.8, 0.0, 9.0},
  {-2.8, 0.2, 6.0},
  { 0.0,-0.2, 4.5},
  { 2.8, 0.1, 6.0}
 }

 for i=1,#points do
  local p=points[i]
  cave_add_node(p[1],p[2],p[3])
 end

 CAVE.main_count=#points

 -- Connect all main nodes, including last -> first
 for i=1,CAVE.main_count do
  local j=i%CAVE.main_count+1
  cave_add_edge(i,j,2.45)

  local a,b=CAVE.nodes[i],CAVE.nodes[j]
  local dx,dy,dz=b.x-a.x,b.y-a.y,b.z-a.z
  local length=math.sqrt(dx*dx+dy*dy+dz*dz)

  CAVE.main_segments[i]=length
  CAVE.main_length=CAVE.main_length+length
 end

 -- Helper: a branch can end freely or reconnect
 function branch(start,points,finish,radius)
  local previous=start

  for i=1,#points do
   local p=points[i]
   local n=cave_add_node(p[1],p[2],p[3])
   cave_add_edge(previous,n,radius)
   previous=n
  end

  if finish then
   cave_add_edge(previous,finish,radius)
  end
 end

 -- Right-side alternative route
 branch(3,{
  {8.2,-0.3,20.5},
  {8.5, 0.4,24.5},
  {8.0, 0.3,27.0}
 },5,1.5)

 -- Left-side alternative route
 branch(15,{
  {-8.0,-0.5,20.0},
  {-8.4, 0.3,24.0},
  {-8.0, 0.1,28.0}
 },13,1.5)

 -- Cross tunnel between the two main passages
 branch(4,{
  {0.0,1.4,24.0}
 },14,1.65)

 -- Another cross tunnel
 branch(2,{
  {0.0,-1.0,14.0}
 },16,1.5)

 -- Right-side dead end
 branch(6,{
  {7.7,0.8,34.5},
  {8.6,1.6,38.0}
 },nil,1.5)

 -- Left-side dead end
 branch(12,{
  {-7.9,-1.0,34.0},
  {-8.5,-1.6,37.0}
 },nil,1.5)

 -- Larger chambers at intersections
 for i=1,#CAVE.nodes do
  if #CAVE.nodes[i].links>=3 then
   CAVE.chambers[#CAVE.chambers+1]=CAVE.nodes[i]
  end
 end
end

cave_make_graph()

function cave_raw_sdf(x,y,z)
 local best=-1e9

 -- Union of capsule tunnels, positive on the navigable side.
 for i=1,#CAVE.edges do
  local e=CAVE.edges[i]
  local px,py,pz=x-e.x,y-e.y,z-e.z
  local t=(px*e.dx+py*e.dy+pz*e.dz)*e.inv
  if t<0 then t=0 elseif t>1 then t=1 end
  local dx=px-t*e.dx
  local dy=py-t*e.dy
  local dz=pz-t*e.dz
  local d=e.r-math.sqrt(dx*dx+dy*dy+dz*dz)
  if d>best then best=d end
 end

 for i=1,#CAVE.chambers do
  local h=CAVE.chambers[i]
  local dx,dy,dz=x-h.x,y-h.y,z-h.z
  local d=3.3-math.sqrt(dx*dx+dy*dy+dz*dz)
  if d>best then best=d end
 end

 -- Geometry perturbation evaluated ONLY during baking.
 local n=0.22*math.sin(x*1.35+z*0.42)*math.sin(y*1.10-z*0.65)
        +0.12*math.sin(x*2.05+y*0.38-z*0.91)
 return best+n
end

CAVE.grid=new_sdf_cache(CAVE.NX,CAVE.NY,CAVE.NZ,CAVE.CELL,CAVE.X0,CAVE.Y0,CAVE.Z0,cave_raw_sdf,
  {
   outside=-8
  })

function cave_catmull(a,b,c,d,t)
 local t2=t*t
 local t3=t2*t

 return 0.5*(
  2*b+
  (c-a)*t+
  (2*a-5*b+4*c-d)*t2+
  (-a+3*b-3*c+d)*t3
 )
end

function cave_main_position(distance)
 local s=distance%CAVE.main_length
 local count=CAVE.main_count

 for i=1,count do
  local len=CAVE.main_segments[i]

  if s<len or i==count then
   local t=math.max(0,math.min(1,s/len))

   -- Wrap node indices around the loop
   local p0=CAVE.nodes[(i-2)%count+1]
   local p1=CAVE.nodes[i]
   local p2=CAVE.nodes[i%count+1]
   local p3=CAVE.nodes[(i+1)%count+1]

   return
    cave_catmull(p0.x,p1.x,p2.x,p3.x,t),
    cave_catmull(p0.y,p1.y,p2.y,p3.y,t),
    cave_catmull(p0.z,p1.z,p2.z,p3.z,t)
  end

  s=s-len
 end
end

function cave_update_camera(elapsed,settings)
 if settings.auto_camera then
  local distance=elapsed*(settings.camera_speed or 1.4)

  cam_x,cam_y,cam_z=cave_main_position(distance)

  local look=settings.look_ahead or 2.5
  local tx,ty,tz=cave_main_position(distance+look)

  camera_look_at(tx,ty,tz,
   0.025*math.sin(elapsed*0.6))
 else
  cam_x=settings.cam_x or CAVE.nodes[1].x
  cam_y=settings.cam_y or CAVE.nodes[1].y
  cam_z=settings.cam_z or CAVE.nodes[1].z

  set_camera_rotation(
   settings.yaw or 0,
   settings.pitch or 0,
   settings.roll or 0)
 end
end

function cave_draw_greets(elapsed, delta_time)
 -- The cave is on bank 0; the refractive scrollers use bank 0 as texture.
 vbank(1)
 poke(0x3FF8,15)
 cls(15)

 if CAVE.grid.ready and elapsed>=CAVE.GREETS_START then
  if not CAVE.scrollers then
   CAVE.scrollers={}
   for i,g in ipairs(CAVE.greets) do
    CAVE.scrollers[i]=new_scroller(g.text,{
     speed=g.speed,
     y=g.y,
     size=g.size,
     strength=4,
     tint_color = g.outline,
     tint_scale = 1,
     outline=g.outline,
     loop=false,
     transform={angle=math.rad(13)}
    })
   end
  end

  for i,g in ipairs(CAVE.greets) do
   local scroller=CAVE.scrollers[i]
   if elapsed>=CAVE.GREETS_START+g.delay and not scroller:is_done() then
    scroller:run(delta_time)
   end
  end
 end

 vbank(0)
end

function bake_cave()
 if CAVE.grid.ready then return true end

 sdf_cache_bake_slice(CAVE.grid)

 cls(0)
 print("DOWNLOADING MORE ICE...",60,53,11)
 rect(40,71,160,6,1)
 rect(40,71,160*CAVE.grid.baked/CAVE.NZ,6,11)

 return CAVE.grid.ready
end

function run_ice_cave(delta_time)
 if CAVE.time==0 then
  dir_light={normalize(-0.4,0.6,-0.7)}
 end

 CAVE.time=CAVE.time+delta_time

 vbank(0)

 CAVE.render_band = (CAVE.render_band + 1) % CAVE.render_bands

 local band=CAVE.render_band
 local bands=CAVE.render_bands
 
 if band == 0 then
   cave_update_camera(CAVE.time,CAVE.options)
 end    

 local ymin=(band*136)//bands
 local ymax=((band+1)*136)//bands-1

 RENDER_CONFIGS.rca={0,239,ymin,ymax}

 rect(RENDER_CONFIGS.rca[1], RENDER_CONFIGS.rca[3], RENDER_CONFIGS.rca[2] - RENDER_CONFIGS.rca[1], RENDER_CONFIGS.rca[4]-RENDER_CONFIGS.rca[3],CAVE.options.fog_enabled and CAVE.options.fog_color or 1)

 raymarch_interpolated(CAVE.scene,CAVE.options)

 cave_draw_greets(CAVE.time,delta_time)

 if iris_fade(CAVE.time,57,1) then
  CAVE.time=0
  CAVE.render_band = 0
  return true
 end

 return false
end
