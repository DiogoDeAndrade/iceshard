-- Unused stuff that I ended up not using in the demo, to keep code size down

z_buffer={},
  mesh_fresnel_threshold=0.35,
  mesh_fresnel_color=12,

  local raymarch_default_options={
 sample_step=2,
 max_steps=64,
 max_dist=12,
 epsilon=0.035,
 step_scale=1,
 normal_epsilon=0.02,
 compute_normals=true,
 fast_normals=false,
 ihp=true, -- interpolate_hit_pos
 focal_length=136,

 fog_enabled=false,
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


function draw_hexagon2(x,y,color,border)
 -- Vertices (radius approximately 2.3)
 local x1,y1=x,  y-2
 local x2,y2=x+2,y-1
 local x3,y3=x+2,y+1
 local x4,y4=x,  y+2
 local x5,y5=x-2,y+1
 local x6,y6=x-2,y-1

 -- Fill (six triangles)
 tri(x,y,x1,y1,x2,y2,color)
 tri(x,y,x2,y2,x3,y3,color)
 tri(x,y,x3,y3,x4,y4,color)
 tri(x,y,x4,y4,x5,y5,color)
 tri(x,y,x5,y5,x6,y6,color)
 tri(x,y,x6,y6,x1,y1,color)

 if border >= 0 then
  -- Border
  line(x1,y1,x2,y2,border)
  line(x2,y2,x3,y3,border)
  line(x3,y3,x4,y4,border)
  line(x4,y4,x5,y5,border)
  line(x5,y5,x6,y6,border)
  line(x6,y6,x1,y1,border)
 end
end

function draw_hexagon3(x,y,color,border)
 local dx=2.598
 local dy=1.5

 local x1,y1=x,    y-3
 local x2,y2=x+dx, y-dy
 local x3,y3=x+dx, y+dy
 local x4,y4=x,    y+3
 local x5,y5=x-dx, y+dy
 local x6,y6=x-dx, y-dy

 -- Fill
 tri(x,y,x1,y1,x2,y2,color)
 tri(x,y,x2,y2,x3,y3,color)
 tri(x,y,x3,y3,x4,y4,color)
 tri(x,y,x4,y4,x5,y5,color)
 tri(x,y,x5,y5,x6,y6,color)
 tri(x,y,x6,y6,x1,y1,color)

 -- Border
 if border >= 0 then
  line(x1,y1,x2,y2,border)
  line(x2,y2,x3,y3,border)
  line(x3,y3,x4,y4,border)
  line(x4,y4,x5,y5,border)
  line(x5,y5,x6,y6,border)
  line(x6,y6,x1,y1,border)
 end
end

function draw_hexagon_pixel(x,y,color,border)
 -- Fill spans
 line(x,   y-3, x,   y-3, color)

 line(x-1, y-2, x+1, y-2, color)

 line(x-2, y-1, x+2, y-1, color)
 line(x-2, y,   x+2, y,   color)
 line(x-2, y+1, x+2, y+1, color)

 line(x-1, y+2, x+1, y+2, color)

 line(x,   y+3, x,   y+3, color)

 -- Optional border
 if border >= 0 then
  pix(x,   y-3, border)

  pix(x-1, y-2, border)
  pix(x+1, y-2, border)

  pix(x-2, y-1, border)
  pix(x+2, y-1, border)

  pix(x-2, y,   border)
  pix(x+2, y,   border)

  pix(x-2, y+1, border)
  pix(x+2, y+1, border)

  pix(x-1, y+2, border)
  pix(x+1, y+2, border)

  pix(x,   y+3, border)
 end
end

function FROSTED_EDGE(material, normal, ray_dir, world_pos)
 local dp = math.max(math.abs(dot(normal[1],normal[2],normal[3],ray_dir[1],ray_dir[2],ray_dir[3]))-material.tolerance, 0)
 
 if dp <= 0 then
    return material.frosted_color,1
 end
 
 return material.color,1
end

grey_gradient = { 0, 15, 14, 13, 12 }

function VIEW_PERP(material, normal, ray_dir, world_pos)
 local dp = math.max(math.abs(dot(normal[1],normal[2],normal[3],ray_dir[1],ray_dir[2],ray_dir[3]))-material.tolerance, 0)
 local edge = 1-dp
 
 local index = 1 + math.floor(edge * (#grey_gradient-1) + 0.5)
 
 return grey_gradient[index],1
end

function raymarch_hex(scene)
 local row_spacing=4.5
 local col_spacing=5.196

 local max_row=math.floor(135/row_spacing+0.5)

 for row=0,max_row do
  local y=math.floor(row*row_spacing+0.5)
  local offset=(row%2)*2.598

  local max_col=math.floor((239-offset)/col_spacing)

  for col=0,max_col do
   local x=math.floor(offset+col*col_spacing+0.5)

   local hit, dist, normal, material, ray_dir, world_pos = raymarch(scene,x,y,true)

   if hit then
    local color,diffuse = material:shader(normal,ray_dir,world_pos)
    draw_hexagon_pixel(x,y,color,RENDER_CONFIGS.dark_color[color+1])
   end
  end
 end
end


stochastic_cell_size=4
stochastic_seed=0

function stochastic_offset(cx,cy)
 -- Spatial hash
 local h=(
  cx*73856093+
  cy*19349663+
  stochastic_seed*83492791+
  12345
 )%2147483647

 -- Generate X offset
 h=(h*48271)%2147483647
 local ox=h%stochastic_cell_size

 -- Generate Y offset
 h=(h*48271)%2147483647
 local oy=h%stochastic_cell_size

 return ox,oy
end

function raymarch_stochastic(scene)
 local step=stochastic_cell_size

 for cy=0,math.floor(135/step) do
  for cx=0,math.floor(239/step) do

   local ox,oy=stochastic_offset(cx,cy)

   local x=cx*step+ox
   local y=cy*step+oy

   local hit, dist, normal, material, ray_dir, world_pos = raymarch(scene,x,y,true)

   if hit then
    local color,diffuse = material:shader(normal,ray_dir,world_pos)
    if color >= 0 then
     circ(x,y,3,color)
    end
   end
  end
 end
end

-- Sixfold-symmetric snowflake
-- size: overall XY scale
-- depth: half-thickness along Z
-- rounding: rounded extrusion radius
function sdf_snowflake(x,y,z,cx,cy,cz,size,depth,rounding,material)
 x=(x-cx)/size
 y=(y-cy)/size
 z=(z-cz)/size

 -- Fold the plane into a 30-degree wedge.
 -- This produces sixfold rotational symmetry,
 -- plus reflection across each arm.
 x=math.abs(x)
 y=math.abs(y)

 if y>x*0.577350269 then
  x,y=0.5*x+0.866025404*y,math.abs(0.866025404*x-0.5*y)
 end

 -- Main radial arm
 local d=sdf_segment2(x,y,0,0,1.75,0,0.20)

 -- Three side branches
 d=math.min(d,sdf_segment2(x,y,0.45,0,0.83,0.30,0.14))
 d=math.min(d,sdf_segment2(x,y,0.92,0,1.28,0.37,0.13))
 d=math.min(d,sdf_segment2(x,y,1.32,0,1.62,0.25,0.11))

 -- Central hub
 local r=math.sqrt(x*x+y*y)
 d=math.min(d,r-0.30)
 d=math.max(d,0.10-r)

 -- Rounded extrusion into 3D
 local a=d+rounding
 local b=math.abs(z)-depth+rounding

 local ox=math.max(a,0)
 local oy=math.max(b,0)

 local result=math.min(math.max(a,b),0)+math.sqrt(ox*ox+oy*oy)-rounding

 return result*size,material
end

-- Rasterize with reciprocal-camera-Z depth testing.
function bary_tri_zbuffer(v1,v2,v3,face,render_scale)
 local scale=render_scale or 1
 local offset=(scale-1)*0.5
 local x1,y1,z1=v1[1],v1[2],v1[3]
 local x2,y2,z2=v2[1],v2[2],v2[3]
 local x3,y3,z3=v3[1],v3[2],v3[3]
 local xMin=math.max(RENDER_CONFIGS.rca[1],math.floor(math.min(x1,x2,x3)/scale)*scale)
 local xMax=math.min(RENDER_CONFIGS.rca[2],math.floor(math.max(x1,x2,x3)/scale)*scale)
 local yMin=math.max(RENDER_CONFIGS.rca[3],math.floor(math.min(y1,y2,y3)/scale)*scale)
 local yMax=math.min(RENDER_CONFIGS.rca[4],math.floor(math.max(y1,y2,y3)/scale)*scale)
 if xMin>xMax or yMin>yMax then return end

 local area=edge(x1,y1,x2,y2,x3,y3)
 if area==0 then return end
 local inv_area=1/area
 local iz1,iz2,iz3=1/z1,1/z2,1/z3
 local ex1,ey1=x3-x2,y3-y2
 local ex2,ey2=x1-x3,y1-y3
 local ex3,ey3=x2-x1,y2-y1
 local w1row=edge(x2,y2,x3,y3,xMin+offset,yMin+offset)
 local w2row=edge(x3,y3,x1,y1,xMin+offset,yMin+offset)
 local w3row=edge(x1,y1,x2,y2,xMin+offset,yMin+offset)
 local izrow=(w1row*iz1+w2row*iz2+w3row*iz3)*inv_area
 local dizdx=(-ey1*iz1-ey2*iz2-ey3*iz3)*inv_area*scale
 local dizdy=(ex1*iz1+ex2*iz2+ex3*iz3)*inv_area*scale
 local positive=area>0
 local material=face.material
 local normal,ray,pos=face.normal,face.ray,face.world_pos
 local flat_color=face.color

 for y=yMin,yMax,scale do
  local w1,w2,w3=w1row,w2row,w3row
  local iz=izrow
  for x=xMin,xMax,scale do
   local inside
   if positive then
    inside=w1>=0 and w2>=0 and w3>=0
   else
    inside=w1<=0 and w2<=0 and w3<=0
   end
   if inside then
    local idx=y*240+x+1
    if iz>z_buffer[idx] then
     local color=flat_color
     if color==nil then
      current_x,current_y=x,y
      color=material:shader(normal,ray,pos,face.source_face,scale)
     end
     if color~=nil and color>=0 then
      z_buffer[idx]=iz
      if scale==1 then
        pix(x,y,color)
      else
        rect(x,y,scale,scale,color)
      end    
     end
    end
   end
   w1row=w1row+ex1*scale
   w2row=w2row+ex2*scale
   w3row=w3row+ex3*scale
   iz=iz+dizdx
  end
  w1row,w2row,w3row=w1row+ex1,w2row+ex2,w3row+ex3
  izrow=izrow+dizdy
 end
end


-- Z-buffer path: triangles may arrive in any order.
-- Call clear_zbuffer() at the start of a Z-buffer render pass.
function draw_mesh_zbuffer(mesh,transform,material)
 transform_mesh(mesh,transform)
 mesh._face_cache=mesh._face_cache or {}
 for i=1,#mesh.triangles do
  local r=mesh_render_face(mesh,i,material)
  if r then
   bary_tri_zbuffer(r.v1,r.v2,r.v3,r,mesh.render_scale or 1)
  end
 end
end


-- Painter's algorithm: sorted far-to-near, without a Z buffer.
function draw_mesh_zbuffer_sorted(mesh,transform,material)
 transform_mesh(mesh,transform)
 mesh._face_cache=mesh._face_cache or {}
 local visible=mesh._visible_faces or {}
 mesh._visible_faces=visible
 local count=0

 for i=1,#mesh.triangles do
  local r=mesh_render_face(mesh,i,material)
  if r then
   count=count+1
   visible[count]=r
  end
 end
 for i=count+1,#visible do visible[i]=nil end
 table.sort(visible,mesh_sort_near_first)
 for i=1,count do
  local r=visible[i]
  bary_tri_zbuffer(r.v1,r.v2,r.v3,r,mesh.render_scale or 1)
 end
end


function render_mesh_refract_fresnel(model,px,py,pz,rx,ry,rz,scale,strength,threshold,color)
 RENDER_CONFIGS.mesh_refract_strength=strength or 8
 RENDER_CONFIGS.mesh_fresnel_threshold=threshold or 0.35
 RENDER_CONFIGS.mesh_fresnel_color=color or 12

 render_mesh_generic(model,px,py,pz,rx,ry,rz,scale,fresnel_tri_render)
end


function fresnel_tri_render(x1,y1,x2,y2,x3,y3,shade,nx1,ny1,nx2,ny2,nx3,ny3)
 local edge=(nx1*nx1+ny1*ny1+nx2*nx2+ny2*ny2+nx3*nx3+ny3*ny3)/3

 if edge>1-RENDER_CONFIGS.mesh_fresnel_threshold^2 then
  tri(x1,y1,x2,y2,x3,y3,mesh_fresnel_color)
 else
  refract_tri_render(x1,y1,x2,y2,x3,y3,shade,nx1,ny1,nx2,ny2,nx3,ny3)
 end
end


function bayer2(light,dark,shade)
 shade=math.max(0,math.min(1,shade))

 local threshold=(RENDER_CONFIGS.bayer_matrix2[(current_y%2)*2+(current_x%2)+1]+0.5)/4

 if shade>=threshold then
  return light
 else
  return dark
 end
end


function render_mesh_refract(model,px,py,pz,rx,ry,rz,scale,strength)
 RENDER_CONFIGS.mesh_refract_strength=strength or 8

 render_mesh_generic(model,px,py,pz,rx,ry,rz,scale,refract_tri_render)
end

function set_palette_color_hex(index,color)
 local addr=0x3FC0+index*3
 poke(addr,(color>>16)&255)
 poke(addr+1,(color>>8)&255)
 poke(addr+2,color&255)
end


--------------------------------------------------------------------------------------------------
-- Software rendering triangles
function clear_zbuffer()
 for i=1,240*136 do
  RENDER_CONFIGS.z_buffer[i]=0
 end
end

function mesh_sort_near_first(a,b)
 return a.depth<b.depth
end

-- Fog is a palette-color blend (ordered dithering): no RGB buffer needed.
-- "linear" fog is cheaper; "exp" fog is useful for stronger atmosphere.
function apply_distance_fog(color,depth,options)
 if not options or not options.fog_enabled then return color end
 local start=options.fog_start or 0
 local finish=options.fog_end or options.max_dist
 local fog_color=options.fog_color or 1
 if depth<=start then return color end
 if depth>=finish then return fog_color end

 local amount
 if options.fog_mode=="exp" then
  amount=1-math.exp(-(depth-start)*(options.fog_density or 0.16))
 else
  amount=(depth-start)/math.max(0.001,finish-start)
 end
 return bayer4(fog_color,color,amount)
end

function raymarch_circle1(scene,options)
 for y=0,135,3 do
  for x=0,239,3 do

   if y % 6 == 0 then
    x = x + 1
   end

   local hit, dist, normal, material, ray_dir, world_pos = raymarch(scene,options,x,y,true)

   -- Shade intersection
   if hit then
    local color=material:shader(normal,ray_dir,world_pos)
    if color~=nil and color>=0 then
        circ(current_x + 1,current_y + 1,1,color)
    end
   end
  end
 end
end

function raymarch_circle_scale1(scene,options)
 for y=0,135,3 do
  for x=0,239,3 do

   if y % 6 == 0 then
    x = x + 1
   end

   local hit, dist, normal, material, ray_dir, world_pos = raymarch(scene,options,x,y,true)

   -- Shade intersection
   if hit then
    local color,diffuse = material:shader(normal,ray_dir,world_pos)
    if color~=nil and color>=0 then
     circ(current_x + 1,current_y + 1,2 * diffuse, color)
    end
   end
  end
 end
end

function raymarch_circle_scale2(scene,options)
 for y=0,135,3 do
  for x=0,239,3 do

   if y % 6 == 0 then
    x = x + 1
   end

   local hit, dist, normal, material, ray_dir, world_pos = raymarch(scene,options,x,y,true)

   -- Shade intersection
   if hit then
    local color,diffuse = material:shader(normal,ray_dir,world_pos)
    if color~=nil and color>=0 then
     local r = math.floor(1 + 2 * diffuse)
     circ(current_x + 1,current_y + 1,r,color)
     if r >= 1 then
       circb(current_x + 1,current_y + 1,r,RENDER_CONFIGS.dark_color[color+1])
     end
    end
   end
  end
 end
end

function raymarch_normal(scene,options)
 for y=0,135 do
  for x=0,239 do

   hit, dist, normal, material, ray_dir, world_pos = raymarch(scene,options,x,y,true)

   -- Shade intersection
   if hit then
    color = material:shader(normal, ray_dir, world_pos)
    if color >= 0 then
        pix(current_x,current_y,color)    
    end
   end
  end
 end
end
