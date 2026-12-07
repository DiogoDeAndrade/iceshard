--------------------------------------------------------------------------------------------------
-- SDF functions
function sdf_sphere(x,y,z,cx,cy,cz,r,material)
 local dx,dy,dz = sub(x, y, z, cx, cy, cz)
 
 return math.sqrt(dx*dx+dy*dy+dz*dz)-r, material
end

function sdf_box(x,y,z,cx,cy,cz,hx,hy,hz,material)
    local qx=math.abs(x-cx)-hx
    local qy=math.abs(y-cy)-hy
    local qz=math.abs(z-cz)-hz

    local ox=math.max(qx,0)
    local oy=math.max(qy,0)
    local oz=math.max(qz,0)

    local outside=math.sqrt(ox*ox+oy*oy+oz*oz)
    local inside=math.min(math.max(qx,math.max(qy,qz)),0)

    return outside+inside,material
end

function sdf_round_box(x,y,z,cx,cy,cz,hx,hy,hz,r,material)
    local d,m = sdf_box(x,y,z,cx,cy,cz,hx-r,hy-r,hz-r,material)

    return d-r,m
end

function sdf_ellipsoid(x,y,z,cx,cy,cz,rx,ry,rz,material)
 local px,py,pz = sub(x,y,z,cx,cy,cz)

 local qx=px/rx
 local qy=py/ry
 local qz=pz/rz

 -- Simple ellipsoid approximation, good enough for this use
 local k=math.min(rx,math.min(ry,rz))

 return (math.sqrt(qx*qx+qy*qy+qz*qz)-1)*k, material
end

function sdf_segment2(x,y,ax,ay,bx,by,r)
 local dx,dy=bx-ax,by-ay
 local px,py=x-ax,y-ay

 local t=math.max(0,math.min(1,
  (px*dx+py*dy)/(dx*dx+dy*dy)
 ))

 local qx=px-t*dx
 local qy=py-t*dy

 return math.sqrt(qx*qx+qy*qy)-r
end

-- Rounded 3D heart SDF
-- size: XY scale
-- depth: half-thickness along Z
-- rounding: edge rounding (0 to depth)
function sdf_heart(x,y,z,cx,cy,cz,size,depth,rounding,material)
 local px=math.abs((x-cx)/size)
 local py=(y-cy)/size+0.55

 -- 2D heart signed distance
 local d

 if px+py>1 then
  local dx=px-0.25
  local dy=py-0.75
  d=math.sqrt(dx*dx+dy*dy)-0.35355339
 else
  local ay=py-1
  local k=math.max(px+py,0)*0.5
  local bx=px-k
  local by=py-k

  d=math.sqrt(math.min(px*px+ay*ay, bx*bx+by*by))

  if px<py then d=-d end
 end

 -- Scale distance back to world units
 d=d*size
 
 -- Rounded extrusion along Z
 local a=d+rounding
 local b=math.abs(z-cz)-depth+rounding

 local ox=math.max(a,0)
 local oy=math.max(b,0)

 return math.min(math.max(a,b),0)+math.sqrt(ox*ox+oy*oy)-rounding,material
end

function sdf_cylinder_radial(r,y,radius,height)
 local dx=r-radius
 local dy=math.abs(y-height*0.5)-height*0.5

 local ox=math.max(dx,0)
 local oy=math.max(dy,0)

 return math.sqrt(ox*ox+oy*oy)+math.min(math.max(dx,dy),0)
end

function sdf_cone_radial(r,y,radius,height)
 local t=((radius-r)*radius+y*height)/(radius*radius+height*height)

 t=math.max(0,math.min(1,t))

 local dx=r-radius*(1-t)
 local dy=y-height*t
 local side=dx*dx+dy*dy

 dx=math.max(r-radius,0)
 local base=dx*dx+y*y

 local d=math.sqrt(math.min(side,base))

 if y>=0 and y<=height and
    r<=radius*(1-y/height) then
  return -d
 end

 return d
end

function sdf_cylinder(x,y,z,radius,height)
 return sdf_cylinder_radial(math.sqrt(x*x+z*z),y,radius,height)
end

function sdf_cone(x,y,z,radius,height)
 return sdf_cone_radial(math.sqrt(x*x+z*z),y,radius,height)
end

-- Keeps the current distance, but changes the material if inside another shape
function sdf_paint(d1,material1,d2,material2)
 if d2 < 0 then
  return d1,material2
 end
 return d1,material1
end

function sdf_union(d1, material1, d2, material2)
 if d1 < d2 then
 	return d1,material1
 end
 return d2,material2
end

function sdf_subtract(d1,material1,d2,material2)
 return math.max(d1,-d2),material1
end

function sdf_smooth_add(d1,material1,d2,material2,k)
 local h=math.max(k-math.abs(d1-d2),0)/k
 local d=math.min(d1,d2)-h*h*k*0.25

 -- Fast path: identical materials
 if material1==material2 then
  return d,material1
 end

 -- Select the dominant material
 local v=math.max(0,math.min(1,0.5+(d2-d1)/(2*k)))
 local source=v>=0.5 and material1 or material2
 local material={}

 for key,value in pairs(source) do
  material[key]=value
 end

 material.color=bayer4(material1.color,material2.color,v)

 return d,material
end
