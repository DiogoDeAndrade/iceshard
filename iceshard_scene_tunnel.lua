local TUNNEL=
{
    time=0,
    current_gradient=0,
    penguin_sequence={
        {time=0, active = false},
        {time=2,  refract=true},
        {time=4, gradient={1,2}},
        {time=6,  refract=false},
        {time=8, gradient={8}},
        {time=10, gradient={15,14,13,12}},
        {time=12, refract=true},
        {time=14, refract=false},
        {time=16, gradient={8}}
    },
    gradients={
        {time=0,  colors={12,11,10,9,8}},
        {time=2,  colors={12,4,3,2,1}},
        {time=5,  colors={7,6,5,12}},
        {time=8, colors={12,13,14,15,0}},
        {time=12, colors={8,9,10,11,12}}
    },
    gradient_radius=120,
    gradient_dither=true,

    -- Foreground
    black_color=0,
    transparent_color=8,

    -- Texture: bottom-right 32x32 of sprites
    texture_u=96,
    texture_v=224,
    texture_size=32,

    -- Tunnel geometry
    radius=3,
    length=40,
    rings=12,
    flakes_per_ring=6,

    -- Rectangle dimensions in world space
    flake_width=2.0,
    flake_length=2.5,

    -- Camera
    focal_length=110,
    near_plane=0.5,

    -- Animation
    speed=8,
    rotation_speed=-0.25,
    twist=0.08,

    -- Refractive penguin
    penguin_enabled=true,
    penguin_camera_z=-12,
    penguin_scale=0.65,
    penguin_refract_strength=16,
    
    penguin_rotation_x=0.8,
    penguin_rotation_y=1.2,
    penguin_rotation_z=-0.6,
    
    -- Bouncing
    penguin_bounce_radius=4.0,
    penguin_bounce_duration=2.65,
    penguin_bounce_angle=2.4,
    
    -- Depth movement
    penguin_depth_base = -2,
    penguin_depth_amplitude=2.0,
    penguin_depth_speed=1.0,
}

function tunnel_generate_gradient(colors)
 local o=TUNNEL
 local count=#colors-1

 vbank(0)

 for y=0,135 do
  local dy=y-68
  current_y = y

  for x=0,239 do
   local dx=x-120
   current_x = x

   local d=math.sqrt(dx*dx+dy*dy)
   local v=math.min(1,d/o.gradient_radius)*count

   local index=math.floor(v)
   local frac=v-index

   local c=colors[index+1]

   if index<count then
    if o.gradient_dither then
     c=bayer8(colors[index+2], colors[index+1],frac)
    end
   end

   pix(x,y,c)
  end
 end

 memcpy(0x8000,0x0000,16320)
end

function tunnel_draw_flake(angle,z)
 local o=TUNNEL

 local c=math.cos(angle)
 local s=math.sin(angle)

 -- Center on cylindrical wall
 local x=c*o.radius
 local y=s*o.radius

 -- Tangent to the cylinder
 local tx=-s*o.flake_width*0.5
 local ty= c*o.flake_width*0.5

 -- Front and back edges
 local z1=z-o.flake_length*0.5
 local z2=z+o.flake_length*0.5

 if z1<=o.near_plane then
  return
 end

 local f1=o.focal_length/z1
 local f2=o.focal_length/z2

 -- Project the four vertices
 local ax=120+(x-tx)*f1
 local ay=68+(y-ty)*f1

 local bx=120+(x+tx)*f1
 local by=68+(y+ty)*f1

 local cx=120+(x+tx)*f2
 local cy=68+(y+ty)*f2

 local dx=120+(x-tx)*f2
 local dy=68+(y-ty)*f2

 -- Texture coordinates
 local u=o.texture_u
 local v=o.texture_v
 local u2=u+o.texture_size
 local v2=v+o.texture_size

 ttri(ax,ay,bx,by,cx,cy,u,v,u2,v,u2,v2,0,o.black_color,z1,z1,z2)
 ttri(ax,ay,cx,cy,dx,dy,u,v,u2,v2,u,v2,0,o.black_color,z1,z2,z2)
end

function tunnel_draw(t)
 local o=TUNNEL

 local spacing=o.length/o.rings
 local angle_step=math.pi*2/o.flakes_per_ring

 for ring=0,o.rings-1 do

  -- Infinite forward movement
  local z=(ring*spacing-t*o.speed)%o.length

  -- Stagger consecutive rings
  local offset=(ring%2)*angle_step*0.5

  -- Global rotation and tunnel twist
  offset=offset+t*o.rotation_speed+z*o.twist

  for i=0,o.flakes_per_ring-1 do
   local angle=i*angle_step+offset

   tunnel_draw_flake(angle,z)
  end
 end
end

function tunnel_update_gradient(t)
 local gradients=TUNNEL.gradients
 local index=1

 for i=#gradients,1,-1 do
  if t>=gradients[i].time then
   index=i
   break
  end
 end

 if index~=TUNNEL.current_gradient then
  tunnel_generate_gradient(gradients[index].colors)
  TUNNEL.current_gradient=index
 end
end

function tunnel_draw_penguin(t,refract,gradient)
 local o=TUNNEL

 cam_x=0
 cam_y=0
 cam_z=o.penguin_camera_z
 cam_focal=o.focal_length

 set_camera_rotation(0,0,0)

 -- Independent rotation
 local rx=t*o.penguin_rotation_x
 local ry=math.pi+t*o.penguin_rotation_y
 local rz=t*o.penguin_rotation_z

 -- Bounce between points on the tunnel wall
 local bt=t/o.penguin_bounce_duration
 local index=math.floor(bt)
 local frac=bt-index

 local a1=index*o.penguin_bounce_angle
 local a2=a1+o.penguin_bounce_angle

 local r=o.penguin_bounce_radius

 local x1=math.cos(a1)*r
 local y1=math.sin(a1)*r
 local x2=math.cos(a2)*r
 local y2=math.sin(a2)*r

 local x=x1+(x2-x1)*frac
 local y=y1+(y2-y1)*frac

 -- Travel backwards and forwards in depth
 local z=o.penguin_depth_base+math.sin(t*o.penguin_depth_speed)*o.penguin_depth_amplitude

 if refract then
   render_mesh_refract_dither(penguin_model,x,y,z,rx,ry,rz,o.penguin_scale,o.penguin_refract_strength)
 else
   render_mesh(penguin_model,x,y,z,rx,ry,rz,o.penguin_scale,gradient)
 end
end

function tunnel_penguin_state(t)
 local o=TUNNEL
 local sequence=o.penguin_sequence
 local state=sequence[1]

 for i=#sequence,1,-1 do
  if t>=sequence[i].time then
   state=sequence[i]
   break
  end
 end

 local gradient=state.gradient or
  o.gradients[TUNNEL.current_gradient].colors

 return state.active~=false,state.refract,gradient
end

function run_tunnel(delta_time)
 local o=TUNNEL

 if (TUNNEL.time == 0) then
    UTILS_DATA.fps_lock=0
    dir_light = {normalize(-0.4, 0.6, -0.7)}
 end

 TUNNEL.time=TUNNEL.time+delta_time

 -- Generate the background once
 tunnel_update_gradient(TUNNEL.time)
 
 -- Hide the gradient 
 vbank(1)
 poke(0x3FF8,o.transparent_color)
 cls(o.black_color)

 -- Punch holes through the foreground
 tunnel_draw(TUNNEL.time)

 if o.penguin_enabled then
   local active,refract,gradient=tunnel_penguin_state(TUNNEL.time)
   if active then
    tunnel_draw_penguin(TUNNEL.time,refract,gradient)
   end
 end

 if (iris_fade(TUNNEL.time,18,1)) then
    TUNNEL.time = 0
    return true
 end
end
