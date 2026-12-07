--------------------------------------------------------------------------------------------------
-- Render functions

function draw_hexagon_pixel_side(x,y,color,border)
 -- Fill
 line(x-1,y-2,x+1,y-2,color)
 line(x-3,y-1,x+3,y-1,color)
 line(x-4,y  ,x+4,y  ,color)
 line(x-3,y+1,x+3,y+1,color)
 line(x-1,y+2,x+1,y+2,color)

 -- Border
 if border >= 0 then
  line(x-1,y-2,x+1,y-2,border)

  pix(x-3,y-1,border)
  pix(x+3,y-1,border)

  pix(x-4,y  ,border)
  pix(x+4,y  ,border)

  pix(x-3,y+1,border)
  pix(x+3,y+1,border)

  line(x-1,y+2,x+1,y+2,border)
 end
end

--------------------------------------------------------------------------------------------------
-- Bayer code
RENDER_CONFIGS={
  dark_color = { 0, 1, 1, 2, 3, 6, 7, 15, 15, 8, 9, 10, 13, 14, 15, 0},
  bayer_matrix2={0,2,3,1},
  bayer_matrix4={ 0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5 },
  bayer_matrix8={ 0,32,8,40,2,34,10,42,48,16,56,24,50,18,58,26,12,44,4,36,14,46,6,38,60,28,52,20,62,30,54,22,3,35,11,43,1,33,9,41,51,19,59,27,49,17,57,25,15,47,7,39,13,45,5,37,63,31,55,23,61,29,53,21 },
  rca = { 0, 239, 0, 135}, -- rasterizer_clip_area
  mesh_projected={},
  mesh_order={},
  default_gradient={8,9,10,11,12},
  mesh_refract_strength=8,
  mesh_refract_ramps={
    {8,8,8,9,10},     -- Very dark
    {8,8,9,10,11},    -- Dark
    {8,9,10,11,12},   -- Neutral
    {9,10,11,12,12},  -- Bright
    {10,11,12,12,12}  -- Very bright
  },
  color_remap_fiery  ={0,1,2,3,4,3,2,1,1,2,3,4,12,3,2,1},
  --color_remap_redish ={0,1,2,3,3,3,2,1,1,1,2,3,4,3,1,1},
  --color_remap_greenish={0,7,6,6,5,5,6,7,7,7,6,5,12,6,7,7},
  --color_remap_blueish ={0,8,9,10,11,11,10,9,8,9,10,11,12,10,9,8},
  --color_remap_greyish ={0,15,14,13,12,12,13,14,15,14,13,12,12,13,14,15},
  mesh_last_shade=-1,
  mesh_palette_addr=0x3FF0*2+8
}
RENDER_CONFIGS.active_gradient = RENDER_CONFIGS.default_gradient
    
-- Bayer shading code
function bayer(light,dark,shade,bayer_matrix,bayer_matrix_size,bayer_matrix_size_squared)
 shade=math.max(0,math.min(1,shade))

 local threshold=(bayer_matrix[(current_y%bayer_matrix_size)*bayer_matrix_size+(current_x%bayer_matrix_size)+1]+0.5)/bayer_matrix_size_squared

 if shade>=threshold then
  return light
 else
  return dark
 end
end

function bayer4(light,dark,shade)
 return bayer(light,dark,shade,RENDER_CONFIGS.bayer_matrix4,4,16)
end

function bayer8(light,dark,shade)
 return bayer(light,dark,shade,RENDER_CONFIGS.bayer_matrix8,8,64)
end

-- Compute and cache face normals and area-weighted vertex normals.
-- Call again after changing mesh.vertices (e.g. animated terrain heights).
function prepare_mesh(mesh)
 local vertices=mesh.vertices
 local normals=mesh.vertex_normals or {}
 mesh.vertex_normals=normals

 for i=1,#vertices do
  local n=normals[i]
  if not n then
   n={0,0,0}
   normals[i]=n
  else
   n[1],n[2],n[3]=0,0,0
  end
 end

 for i=1,#mesh.triangles do
  local f=mesh.triangles[i]
  local a,b,c=vertices[f[1]],vertices[f[2]],vertices[f[3]]
  local ux,uy,uz=b[1]-a[1],b[2]-a[2],b[3]-a[3]
  local vx,vy,vz=c[1]-a[1],c[2]-a[2],c[3]-a[3]
  local nx=uy*vz-uz*vy
  local ny=uz*vx-ux*vz
  local nz=ux*vy-uy*vx
  local len=math.sqrt(nx*nx+ny*ny+nz*nz)

  if len>0.000001 then
   f[4],f[5],f[6]=nx/len,ny/len,nz/len
  else
   f[4],f[5],f[6]=0,1,0
  end

  -- Accumulate unnormalized normals for area-weighted smoothing.
  for j=1,3 do
   local n=normals[f[j]]
   n[1]=n[1]+nx
   n[2]=n[2]+ny
   n[3]=n[3]+nz
  end
 end

 for i=1,#vertices do
  local n=normals[i]
  local len=math.sqrt(n[1]*n[1]+n[2]*n[2]+n[3]*n[3])
  if len>0.000001 then
   n[1],n[2],n[3]=n[1]/len,n[2]/len,n[3]/len
  else
   n[1],n[2],n[3]=0,1,0
  end
 end
end

-- Transform source vertices into world space, then project into screen space.
-- transform(x,y,z,nx,ny,nz) -> world_x,world_y,world_z,world_nx,world_ny,world_nz
-- The callback must transform normals correctly (inverse-transpose for nonuniform scale).
-- Both caches are retained on the mesh and updated in place every call.
function transform_mesh(mesh,transform)
 if not mesh.vertex_normals then prepare_mesh(mesh) end

 local world=mesh.transformed_vertices or {}
 local screen=mesh.projected_vertices or {}
 mesh.transformed_vertices=world
 mesh.projected_vertices=screen

 transform=transform or mesh.transform
 local m=cam_rotation
 local m1,m2,m3=m[1],m[2],m[3]
 local m4,m5,m6=m[4],m[5],m[6]
 local m7,m8,m9=m[7],m[8],m[9]

 for i=1,#mesh.vertices do
  local v=mesh.vertices[i]
  local n=mesh.vertex_normals[i]
  local x,y,z,nx,ny,nz=v[1],v[2],v[3],n[1],n[2],n[3]
  if transform then
   x,y,z,nx,ny,nz=transform(x,y,z,nx,ny,nz)
  end

  local w=world[i]
  if not w then
   w={0,0,0,0,0,0}
   world[i]=w
  end
  w[1],w[2],w[3]=x,y,z
  w[4],w[5],w[6]=nx,ny,nz

  -- cam_rotation is camera-to-world; transpose for world-to-camera.
  local dx,dy,dz=x-cam_x,y-cam_y,z-cam_z
  local cx=m1*dx+m4*dy+m7*dz
  local cy=m2*dx+m5*dy+m8*dz
  local cz=m3*dx+m6*dy+m9*dz

  local p=screen[i]
  if not p then
   p={0,0,0}
   screen[i]=p
  end
  p[3]=cz
  if cz>0.1 then
   local k=cam_focal/cz
   p[1],p[2]=120+cx*k,68-cy*k
  else
   p[1],p[2]=0,0
  end
 end

 return screen
end

function is_frontface(v1,v2,v3)
 return (v2[1]-v1[1])*(v3[2]-v1[2])-
        (v2[2]-v1[2])*(v3[1]-v1[1])>0
end

function edge(ax,ay,bx,by,px,py)
 return (bx-ax)*(py-ay)-(by-ay)*(px-ax)
end

-- Rasterize without any depth operations (use with back-to-front sorting).
function bary_tri_sort(v1,v2,v3,face,render_scale)
 local scale=render_scale or 1
 local offset=(scale-1)*0.5
 local x1,y1=v1[1],v1[2]
 local x2,y2=v2[1],v2[2]
 local x3,y3=v3[1],v3[2]
 local xMin=math.max(RENDER_CONFIGS.rca[1],math.floor(math.min(x1,x2,x3)/scale)*scale)
 local xMax=math.min(RENDER_CONFIGS.rca[2],math.floor(math.max(x1,x2,x3)/scale)*scale)
 local yMin=math.max(RENDER_CONFIGS.rca[3],math.floor(math.min(y1,y2,y3)/scale)*scale)
 local yMax=math.min(RENDER_CONFIGS.rca[4],math.floor(math.max(y1,y2,y3)/scale)*scale)
 if xMin>xMax or yMin>yMax then return end

 local area=edge(x1,y1,x2,y2,x3,y3)
 if area==0 then return end
 local ex1,ey1=x3-x2,y3-y2
 local ex2,ey2=x1-x3,y1-y3
 local ex3,ey3=x2-x1,y2-y1
 local w1row=edge(x2,y2,x3,y3,xMin+offset,yMin+offset)
 local w2row=edge(x3,y3,x1,y1,xMin+offset,yMin+offset)
 local w3row=edge(x1,y1,x2,y2,xMin+offset,yMin+offset)
 local positive=area>0
 local material=face.material
 local normal,ray,pos=face.normal,face.ray,face.world_pos
 local flat_color=face.color

 for y=yMin,yMax,scale do
  local w1,w2,w3=w1row,w2row,w3row
  for x=xMin,xMax,scale do
   local inside
   if positive then
    inside=w1>=0 and w2>=0 and w3>=0
   else
    inside=w1<=0 and w2<=0 and w3<=0
   end

   if inside then
    local color=flat_color
    if color==nil then
     current_x,current_y=x,y
     color=material:shader(normal,ray,pos,face.source_face,scale)
    end
    if color~=nil and color>=0 then 
      if scale==1 then
        pix(x,y,color)
      else
        rect(x,y,scale,scale,color)
      end    
    end
   end
   w1=w1-ey1*scale
   w2=w2-ey2*scale
   w3=w3-ey3*scale
  end
  w1row=w1row+ex1*scale
  w2row=w2row+ex2*scale
  w3row=w3row+ex3*scale
 end
end

-- Build one reusable render record from cached vertices.
-- For smooth shading, vertex normals are averaged over the face;
-- for flat shading, compute the world-space geometric face normal.
function mesh_render_face(mesh,i,override_material)
 local f=mesh.triangles[i]
 local p1=mesh.projected_vertices[f[1]]
 local p2=mesh.projected_vertices[f[2]]
 local p3=mesh.projected_vertices[f[3]]

 -- TODO: clip triangles crossing the near plane rather than discarding.
 if p1[3]<=0.1 or p2[3]<=0.1 or p3[3]<=0.1 then return nil end
 if not is_frontface(p1,p2,p3) then return nil end
 if math.max(p1[1],p2[1],p3[1])<0 or
    math.min(p1[1],p2[1],p3[1])>239 or
    math.max(p1[2],p2[2],p3[2])<0 or
    math.min(p1[2],p2[2],p3[2])>135 then
  return nil
 end

 local w1=mesh.transformed_vertices[f[1]]
 local w2=mesh.transformed_vertices[f[2]]
 local w3=mesh.transformed_vertices[f[3]]
 local cache=mesh._face_cache
 local r=cache[i]
 if not r then
  r={normal={0,0,0},ray={0,0,0},world_pos={0,0,0}}
  cache[i]=r
 end
 r.v1,r.v2,r.v3=p1,p2,p3
 r.depth=(p1[3]+p2[3]+p3[3])/3
 r.material=override_material or f.material or mesh.material or DEFAULT_MATERIALS.BLUE

 local pos=r.world_pos
 pos[1]=(w1[1]+w2[1]+w3[1])/3
 pos[2]=(w1[2]+w2[2]+w3[2])/3
 pos[3]=(w1[3]+w2[3]+w3[3])/3

 local nx,ny,nz
 if mesh.smooth then
  nx=w1[4]+w2[4]+w3[4]
  ny=w1[5]+w2[5]+w3[5]
  nz=w1[6]+w2[6]+w3[6]
 else
  local ux,uy,uz=w2[1]-w1[1],w2[2]-w1[2],w2[3]-w1[3]
  local vx,vy,vz=w3[1]-w1[1],w3[2]-w1[2],w3[3]-w1[3]
  nx,ny,nz=cross(ux,uy,uz,vx,vy,vz)
 end
 local len=math.sqrt(nx*nx+ny*ny+nz*nz)
 if len<0.000001 then return nil end
 r.normal[1],r.normal[2],r.normal[3]=nx/len,ny/len,nz/len

 local rx,ry,rz=pos[1]-cam_x,pos[2]-cam_y,pos[3]-cam_z
 len=math.sqrt(rx*rx+ry*ry+rz*rz)
 if len>0.000001 then
  r.ray[1],r.ray[2],r.ray[3]=rx/len,ry/len,rz/len
 else
  r.ray[1],r.ray[2],r.ray[3]=0,0,1
 end

 -- Optional one-shader-call-per-face fast path for shaders without
 -- screen-space dithering or pixel-dependent effects.
 r.color=nil
 r.source_face=f
 if r.material.per_pixel==false then
  current_x=math.max(0,math.min(239,math.floor((p1[1]+p2[1]+p3[1])/3)))
  current_y=math.max(0,math.min(135,math.floor((p1[2]+p2[2]+p3[2])/3)))
  r.color=r.material:shader(r.normal,r.ray,pos,f,0)
 end
 return r
end

function mesh_sort_far_first(a,b)
 return a.depth>b.depth
end

-- Painter's algorithm: sorted far-to-near, without a Z buffer.
function draw_mesh_sort(mesh,transform,material)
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
 table.sort(visible,mesh_sort_far_first)
 for i=1,count do
  local r=visible[i]
  bary_tri_sort(r.v1,r.v2,r.v3,r,mesh.render_scale or 1)
 end
end

-- Rotation order: Y, X, Z
function mesh_rotate(x,y,z,cx,sx,cy,sy,cz,sz)
 local x1=cy*x+sy*z
 local z1=cy*z-sy*x
 local y2=cx*y-sx*z1
 local z2=sx*y+cx*z1
 return cz*x1-sz*y2,sz*x1+cz*y2,z2
end

function mesh_depth_compare(a,b)
 return a[1]>b[1]
end

function render_mesh_generic(model,px,py,pz,rx,ry,rz,scale,render_function)
 px,py,pz=px or 0,py or 0,pz or 0
 rx,ry,rz=rx or 0,ry or 0,rz or 0
 scale=scale or 1

 local cx,sx=math.cos(rx),math.sin(rx)
 local cy,sy=math.cos(ry),math.sin(ry)
 local cz,sz=math.cos(rz),math.sin(rz)
 local cm=cam_rotation

 -- Transform and project each vertex once
 for i,v in ipairs(model.vertices) do
  -- Model pivot approximately at its center
  local x,y,z=mesh_rotate((v[1]-0.13)*scale,(v[2]-0.3)*scale,v[3]*scale,cx,sx,cy,sy,cz,sz)

  local dx=x+px-cam_x
  local dy=y+py-cam_y
  local dz=z+pz-cam_z

  -- World to camera coordinates
  local vx=cm[1]*dx+cm[4]*dy+cm[7]*dz
  local vy=cm[2]*dx+cm[5]*dy+cm[8]*dz
  local vz=cm[3]*dx+cm[6]*dy+cm[9]*dz

  local p=RENDER_CONFIGS.mesh_projected[i]
  if not p then
   p={}
   RENDER_CONFIGS.mesh_projected[i]=p
  end

  p[3]=vz
  -- Rotate vertex normal into camera space
  local n=model.vertices_normal[i]

  local nx,ny,nz=mesh_rotate(n[1],n[2],n[3],cx,sx,cy,sy,cz,sz)

  p[4]=cm[1]*nx+cm[4]*ny+cm[7]*nz
  p[5]=cm[2]*nx+cm[5]*ny+cm[8]*nz

  if vz>0.2 then
   p[1]=120+cam_focal*vx/vz
   p[2]=68-cam_focal*vy/vz
  end
 end

 -- Collect visible triangles
 local count=0
 for i,t in ipairs(model.triangles) do
  local a=RENDER_CONFIGS.mesh_projected[t[1]]
  local b=RENDER_CONFIGS.mesh_projected[t[2]]
  local c=RENDER_CONFIGS.mesh_projected[t[3]]

  if a[3]>0.2 and b[3]>0.2 and c[3]>0.2 then
   -- Screen-space backface culling
   local area=(b[1]-a[1])*(c[2]-a[2])-(b[2]-a[2])*(c[1]-a[1])

   if area>0 then
    count=count+1
    local f=RENDER_CONFIGS.mesh_order[count]
    if not f then
     f={}
     RENDER_CONFIGS.mesh_order[count]=f
    end
    f[1]=(a[3]+b[3]+c[3])/3
    f[2]=i
   end
  end
 end

 -- Remove unused entries
 for i=#RENDER_CONFIGS.mesh_order,count+1,-1 do
  RENDER_CONFIGS.mesh_order[i]=nil
 end

 -- Furthest triangles first
 table.sort(RENDER_CONFIGS.mesh_order,mesh_depth_compare)

 -- Draw visible faces
 for _,f in ipairs(RENDER_CONFIGS.mesh_order) do
  local i=f[2]
  local t=model.triangles[i]
  local a=RENDER_CONFIGS.mesh_projected[t[1]]
  local b=RENDER_CONFIGS.mesh_projected[t[2]]
  local c=RENDER_CONFIGS.mesh_projected[t[3]]

  -- Rotate face normal for flat shading
  local n=model.triangles_normal[i]
  local nx,ny,nz=mesh_rotate(n[1],n[2],n[3],cx,sx,cy,sy,cz,sz)

  -- Fixed directional light
  local light=math.max(0,nx*(-0.4)+ny*0.7+nz*(-0.6))

  local shade=math.min(5,1+math.floor((0.15+0.85*light)*4))

  render_function(a[1],a[2],b[1],b[2],c[1],c[2],
                  shade,
                  a[4],a[5],b[4],b[5],c[4],c[5])
 end
end

function solid_tri_render(x1,y1,x2,y2,x3,y3,shade)
  tri(x1,y1,x2,y2,x3,y3,RENDER_CONFIGS.active_gradient[shade])
end

function dither_refract_tri_render(x1,y1,x2,y2,x3,y3,shade,nx1,ny1,nx2,ny2,nx3,ny3)
 local s=RENDER_CONFIGS.mesh_refract_strength

 local light=(shade-3)/2
 local tint=light<0 and 0 or 12
 local strength=math.abs(light)

 refract_tri_uv(x1,y1,x2,y2,x3,y3,x1+nx1*s,y1-ny1*s,x2+nx2*s,y2-ny2*s,x3+nx3*s,y3-ny3*s,tint,strength)
end

function render_mesh_refract_dither(model,px,py,pz,rx,ry,rz,scale,strength)
 RENDER_CONFIGS.mesh_refract_strength=strength or 8

 render_mesh_generic(model,px,py,pz,rx,ry,rz,scale,dither_refract_tri_render)
end

function render_mesh(model,px,py,pz,rx,ry,rz,scale,colors)
  RENDER_CONFIGS.active_gradient = colors or RENDER_CONFIGS.default_gradient

  render_mesh_generic(model,px,py,pz,rx,ry,rz,scale,solid_tri_render)
end

function refract_tri_render(x1,y1,x2,y2,x3,y3,shade,nx1,ny1,nx2,ny2,nx3,ny3)
 local s=RENDER_CONFIGS.mesh_refract_strength

 ttri(x1,y1,x2,y2,x3,y3,
      x1+nx1*s,y1-ny1*s,
      x2+nx2*s,y2-ny2*s,
      x3+nx3*s,y3-ny3*s,
      2,-1)
end

function render_mesh_refract(model,px,py,pz,rx,ry,rz,scale,strength)
 RENDER_CONFIGS.mesh_refract_strength=strength or 8

 render_mesh_generic(model,px,py,pz,rx,ry,rz,scale,refract_tri_render)
end

function mesh_set_refract_shade(shade)
 if shade==RENDER_CONFIGS.mesh_last_shade then return end
 RENDER_CONFIGS.mesh_last_shade=shade

 local ramp=RENDER_CONFIGS.mesh_refract_ramps[shade]
 for i=1,5 do
  poke4(RENDER_CONFIGS.mesh_palette_addr+i-1,ramp[i])
 end
end

function palette_refract_tri_render(x1,y1,x2,y2,x3,y3,shade,nx1,ny1,nx2,ny2,nx3,ny3)
 mesh_set_refract_shade(shade)

 refract_tri_render(x1,y1,x2,y2,x3,y3,RENDER_CONFIGS.active_gradient[shade],nx1,ny1,nx2,ny2,nx3,ny3)
end

function render_mesh_refract_palette(model,px,py,pz,rx,ry,rz,scale,strength)
 RENDER_CONFIGS.mesh_refract_strength=strength or 8
 RENDER_CONFIGS.mesh_last_shade=-1

 render_mesh_generic(model,px,py,pz,rx,ry,rz,scale,palette_refract_tri_render)

 -- Restore original palette mapping
 for i=8,12 do
  poke4(0x3FF0*2+i,i)
 end
 RENDER_CONFIGS.mesh_last_shade=-1
end

function save_palette()
 local palette={}
 for i=0,47 do
  palette[i]=peek(0x3FC0+i)
 end
 return palette
end

function restore_palette(palette)
 for i=0,47 do
  poke(0x3FC0+i,palette[i])
 end
end

function set_palette_color(index,r,g,b)
 local addr=0x3FC0+index*3
 poke(addr,r)
 poke(addr+1,g)
 poke(addr+2,b)
end

function get_gradient_color(line,ymin,ymax,r1,g1,b1,r2,g2,b2)
 local y=math.max(0,math.min(1,(line-ymin)/(ymax-ymin)))

 return (1-y)*r1+y*r2, (1-y)*g1+y*g2, (1-y)*b1+y*b2
end

function gradient_color(index,line,ymin,ymax,r1,g1,b1,r2,g2,b2)  
 local r,g,b=get_gradient_color(line, ymin,ymax,r1,g1,b1,r2,g2,b2)

 set_palette_color(index, r,g,b)
end

function get_shine(line,t,period,duration,width)
 local p=(t%period)/duration
 if p>=1 then return 0 end

 local center=-width+p*(135+2*width)
 local s=math.max(0,1-math.abs(line-center)/width)

 return s*s
end

function palette_shine(index,s,r1,g1,b1,r2,g2,b2)
 set_palette_color(index,r1+(r2-r1)*s,g1+(g2-g1)*s,b1+(b2-b1)*s)
end

RENDER_CONFIGS.start_palette = {}
vbank(0)
RENDER_CONFIGS.start_palette[0] = save_palette()
vbank(1)
RENDER_CONFIGS.start_palette[1] = save_palette()

