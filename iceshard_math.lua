--------------------------------------------------------------------------------------------------
-- Math stuff
function add(ax,ay,az,bx,by,bz)
    return ax+bx,ay+by,az+bz
end

function add_scaled(ax,ay,az,bx,by,bz,s)
    return ax+bx*s,ay+by*s,az+bz*s
end

function sub(ax,ay,az,bx,by,bz)
    return ax-bx,ay-by,az-bz
end

function dot(ax,ay,az,bx,by,bz)
    return ax*bx+ay*by+az*bz
end

function cross(ax,ay,az,bx,by,bz)
    return ay*bz-az*by, az*bx-ax*bz, ax*by-ay*bx
end

function normalize(x, y, z)
 local d=math.sqrt(x*x+y*y+z*z)

 return x/d,y/d,z/d
end

-- Rotate point x,y,z around px,py,pz. The rotation takes place on axis ax,ay,az, and the angle is specified by a
function rotate_point(x,y,z,px,py,pz,ax,ay,az,a)
 -- Translate to pivot
 x,y,z=sub(x,y,z,px,py,pz)

 local c=math.cos(a)
 local s=math.sin(a)

 -- Dot product
 local d=dot(ax,ay,az,x,y,z)

 -- Cross product (axis x position)
 local cx,cy,cz= cross(ax,ay,az, x, y, z)
 
 -- Rodrigues' rotation formula
 local rx=x*c+cx*s+ax*d*(1-c)
 local ry=y*c+cy*s+ay*d*(1-c)
 local rz=z*c+cz*s+az*d*(1-c)

 -- Translate back
 return add(rx,ry,rz,px,py,pz)
end

function rotation_matrix(ax,ay,az,a)
 ax,ay,az=normalize(ax,ay,az)

 local c=math.cos(a)
 local s=math.sin(a)
 local t=1-c

 return {
  c+ax*ax*t,    ax*ay*t-az*s, ax*az*t+ay*s,
  ay*ax*t+az*s, c+ay*ay*t,    ay*az*t-ax*s,
  az*ax*t-ay*s, az*ay*t+ax*s, c+az*az*t
 }
end

function mult_point(x,y,z,m)
 return
  m[1]*x+m[2]*y+m[3]*z,
  m[4]*x+m[5]*y+m[6]*z,
  m[7]*x+m[8]*y+m[9]*z
end

function ray_sphere(ox,oy,oz,dx,dy,dz,max_dist,cx,cy,cz,r)
 -- Vector from sphere center to ray origin
 local x,y,z=ox-cx,oy-cy,oz-cz

 local a=dx*dx+dy*dy+dz*dz
 if a<0.000001 then return false end

 local b=x*dx+y*dy+z*dz
 local c=x*x+y*y+z*z-r*r

 -- Discriminant
 local h=b*b-a*c
 if h<0 then return false end

 h=math.sqrt(h)

 -- Intersection distances (ray parameters)
 local t1=(-b-h)/a
 local t2=(-b+h)/a

 -- Both intersections behind the ray
 if t2<0 then return false end

 -- Convert to actual distances and clip interval
 local len=math.sqrt(a)

 local t_near=math.max(0,t1)*len
 local t_far=math.min(t2,max_dist/len)*len

 if t_near>t_far then return false end

 return true,t_near,t_far
end

function ray_aabb(ox,oy,oz,dx,dy,dz,max_dist,
                  min_x,min_y,min_z,max_x,max_y,max_z)

 local tmin=0
 local tmax=max_dist

 -- X axis
 if math.abs(dx)<0.000001 then
  if ox<min_x or ox>max_x then return false end
 else
  local t1=(min_x-ox)/dx
  local t2=(max_x-ox)/dx

  if t1>t2 then t1,t2=t2,t1 end

  tmin=math.max(tmin,t1)
  tmax=math.min(tmax,t2)

  if tmin>tmax then return false end
 end

 -- Y axis
 if math.abs(dy)<0.000001 then
  if oy<min_y or oy>max_y then return false end
 else
  local t1=(min_y-oy)/dy
  local t2=(max_y-oy)/dy

  if t1>t2 then t1,t2=t2,t1 end

  tmin=math.max(tmin,t1)
  tmax=math.min(tmax,t2)

  if tmin>tmax then return false end
 end

 -- Z axis
 if math.abs(dz)<0.000001 then
  if oz<min_z or oz>max_z then return false end
 else
  local t1=(min_z-oz)/dz
  local t2=(max_z-oz)/dz

  if t1>t2 then t1,t2=t2,t1 end

  tmin=math.max(tmin,t1)
  tmax=math.min(tmax,t2)

  if tmin>tmax then return false end
 end

 return true,tmin,tmax
end

function hash3(x,y,z,seed)
 local h=(x*73856093+y*19349663+z*83492791+seed*12345+54321)%2147483647

 h=(h*48271)%2147483647

 return h/2147483647
end

function perturb_normal(normal, lx, ly, lz, material)
 local scale = material.noise_scale or 6
 local strength = material.normal_perturb or 0.2

 -- Object-space cell coordinates
 local ix = math.floor(lx*scale)
 local iy = math.floor(ly*scale)
 local iz = math.floor(lz*scale)

 -- Noise vector in object space
 local nx = hash3(ix,iy,iz,11)*2-1
 local ny = hash3(ix,iy,iz,29)*2-1
 local nz = hash3(ix,iy,iz,47)*2-1

 -- Convert noise vector to world space.
 -- object_transform is world-to-object,
 -- so use its transpose (rotation only).
 local m = material.object_transform

 local wx = m[1]*nx + m[4]*ny + m[7]*nz
 local wy = m[2]*nx + m[5]*ny + m[8]*nz
 local wz = m[3]*nx + m[6]*ny + m[9]*nz

 -- Project onto tangent plane
 local d = dot(wx,wy,wz,normal[1],normal[2],normal[3])

 wx = wx-normal[1]*d
 wy = wy-normal[2]*d
 wz = wz-normal[3]*d

 -- Perturb the world-space normal
 return {normalize(normal[1]+wx*strength,normal[2]+wy*strength,normal[3]+wz*strength)}
end

-- 2D simplex noise
-- Deterministic, approximately [-1,1]
local SIMPLEX_F2=0.3660254037844386
local SIMPLEX_G2=0.21132486540518713

-- Contribution of one simplex corner
function simplex_corner(i,j,x,y,seed)
 local t=0.5-x*x-y*y
 if t<=0 then return 0 end

 -- 12 gradient choices, derived from hash3
 local h=math.floor(hash3(i,j,0,seed)*12)

 local g
 if h<4 then
  g=(h%2==0 and x or -x)
   +(h<2 and y or -y)
 elseif h<8 then
  g=h%2==0 and x or -x
 else
  g=h%2==0 and y or -y
 end

 t=t*t
 return t*t*g
end

function simplex2(x,y,seed)
 seed=seed or 0

 -- Skew into simplex lattice coordinates
 local s=(x+y)*SIMPLEX_F2
 local i=math.floor(x+s)
 local j=math.floor(y+s)

 -- Unskew to find the first corner
 local t=(i+j)*SIMPLEX_G2
 local x0=x-(i-t)
 local y0=y-(j-t)

 -- Select which triangle of the cell we're in
 local i1,j1
 if x0>y0 then
  i1,j1=1,0
 else
  i1,j1=0,1
 end

 -- Offsets for the other two corners
 local x1=x0-i1+SIMPLEX_G2
 local y1=y0-j1+SIMPLEX_G2
 local x2=x0-1+2*SIMPLEX_G2
 local y2=y0-1+2*SIMPLEX_G2

 -- Accumulate the three contributions
 local n0=simplex_corner(i,j,x0,y0,seed)
 local n1=simplex_corner(i+i1,j+j1,x1,y1,seed)
 local n2=simplex_corner(i+1,j+1,x2,y2,seed)

 return 70*(n0+n1+n2)
end

-- Fractal Brownian motion using 2D simplex
-- Approximately [-1,1], normalized by amplitude
function fbm2(x,y,octaves,lacunarity,gain,seed)
 octaves=octaves or 4
 lacunarity=lacunarity or 2
 gain=gain or 0.5
 seed=seed or 0

 local sum=0
 local amplitude=1
 local total=0

 for i=1,octaves do
  sum=sum+simplex2(x,y,seed)*amplitude
  total=total+amplitude

  x=x*lacunarity
  y=y*lacunarity
  amplitude=amplitude*gain
 end

 return total>0 and sum/total or 0
end

local SIN_SIZE=512
local SIN_SCALE=SIN_SIZE/(2*math.pi)
local SIN_LUT={}

for i=0,SIN_SIZE-1 do
 SIN_LUT[i]=math.sin(i/SIN_SCALE)
end

function fast_sin(x)
 return SIN_LUT[math.floor(x*SIN_SCALE+0.5)%SIN_SIZE]
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- Camera code
cam_x=0
cam_y=0
cam_z=-6
cam_focal=136 -- Projection focal length in screen pixels
cam_rotation={1,0,0,0,1,0,0,0,1} -- Camera-to-world, row-major
function world_to_screen(x,y,z)
 local dx=x-cam_x
 local dy=y-cam_y
 local dz=z-cam_z

 local m=cam_rotation

 local cx=m[1]*dx+m[4]*dy+m[7]*dz
 local cy=m[2]*dx+m[5]*dy+m[8]*dz
 local cz=m[3]*dx+m[6]*dy+m[9]*dz

 if cz<=0.001 then return nil end

 local k=cam_focal/cz

 return 120+cx*k,68-cy*k,cz
end

-- Set camera yaw/pitch/roll in radians.
-- +yaw looks right, +pitch looks up, roll rotates the screen.
-- Rotation order is world-Y yaw, local-X pitch, local-Z roll.
function set_camera_rotation(yaw,pitch,roll)
 yaw=yaw or 0
 pitch=pitch or 0
 roll=roll or 0
 local cy,sy=math.cos(yaw),math.sin(yaw)
 local cp,sp=math.cos(pitch),math.sin(pitch)
 local cr,sr=math.cos(roll),math.sin(roll)

 cam_rotation={
   cy*cr-sy*sp*sr, -cy*sr-sy*sp*cr, sy*cp,
   cp*sr,           cp*cr,           sp,
  -sy*cr-cy*sp*sr,  sy*sr-cy*sp*cr, cy*cp
 }
end

function camera_look_at(x,y,z,roll)
 local dx=x-cam_x
 local dy=y-cam_y
 local dz=z-cam_z
 local horizontal=math.sqrt(dx*dx+dz*dz)
 if horizontal<0.000001 and math.abs(dy)<0.000001 then return end
 set_camera_rotation(math.atan(dx,dz),math.atan(dy,horizontal),roll or 0)
end

-- Used BOTH by raymarch and the interpolated shading pass.
function camera_ray(x,y)
 local rx,ry,rz=normalize((x-120)/cam_focal,(68-y)/cam_focal,1)
 return mult_point(rx,ry,rz,cam_rotation)
end