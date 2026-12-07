function new_sdf_cache(nx,ny,nz,cell,x0,y0,z0,raw_sdf,opt)
 opt=opt or {}

 return {
  nx=nx,ny=ny,nz=nz,
  cell=cell,
  x0=x0,y0=y0,z0=z0,
  raw_sdf=raw_sdf,

  dist={},
  mat=opt.store_materials and {} or nil,
  default_material=opt.material,

  outside=opt.outside or -8,
  outside_sdf=opt.outside_sdf,
  wrap_z=opt.wrap_z or false,

  baked=0,
  ready=false
 }
end

function sdf_cache_bake_slice(sdf_cache)
 if sdf_cache.ready then return true end

 local iz=sdf_cache.baked
 local z=sdf_cache.z0+iz*sdf_cache.cell
 local i=iz*sdf_cache.nx*sdf_cache.ny
 local dist,mat=sdf_cache.dist,sdf_cache.mat

 for iy=0,sdf_cache.ny-1 do
  local y=sdf_cache.y0+iy*sdf_cache.cell

  for ix=0,sdf_cache.nx-1 do
   local x=sdf_cache.x0+ix*sdf_cache.cell
   local d,m=sdf_cache.raw_sdf(x,y,z)

   i=i+1
   dist[i]=d

   if mat then
    mat[i]=m or sdf_cache.default_material
   end
  end
 end

 sdf_cache.baked=iz+1
 sdf_cache.ready=sdf_cache.baked>=sdf_cache.nz

 return sdf_cache.ready
end

function sdf_cache_sample(sdf_cache,x,y,z)
 local nx,ny,nz=sdf_cache.nx,sdf_cache.ny,sdf_cache.nz
 local cell=sdf_cache.cell

 local gx=(x-sdf_cache.x0)/cell
 local gy=(y-sdf_cache.y0)/cell
 local gz=(z-sdf_cache.z0)/cell

 if gx<0 or gx>=nx-1 or
    gy<0 or gy>=ny-1 then
  return sdf_cache.outside_sdf and sdf_cache.outside_sdf(x,y,z) or sdf_cache.outside
 end

 if sdf_cache.wrap_z then
  gz=gz%nz
 elseif gz<0 or gz>=nz-1 then
  return sdf_cache.outside_sdf and sdf_cache.outside_sdf(x,y,z) or sdf_cache.outside
 end

 local ix,iy,iz=math.floor(gx), math.floor(gy), math.floor(gz)

 local tx,ty,tz=gx-ix,gy-iy,gz-iz

 local sy=nx
 local sz=nx*ny
 local o=1+ix+nx*(iy+ny*iz)

 -- Wrap the upper Z neighbour to the first slice.
 if sdf_cache.wrap_z and iz==nz-1 then
  sz=-sz*(nz-1)
 end

 -- Tetrahedral interpolation
 local i1,i2,i3
 local t1,t2,t3

 if tx>=ty then
  if ty>=tz then
   i1,i2,i3=1,1+sy,1+sy+sz
   t1,t2,t3=tx,ty,tz
  elseif tx>=tz then
   i1,i2,i3=1,1+sz,1+sy+sz
   t1,t2,t3=tx,tz,ty
  else
   i1,i2,i3=sz,sz+1,sz+sy+1
   t1,t2,t3=tz,tx,ty
  end
 else
  if tx>=tz then
   i1,i2,i3=sy,sy+1,sy+sz+1
   t1,t2,t3=ty,tx,tz
  elseif ty>=tz then
   i1,i2,i3=sy,sy+sz,sy+sz+1
   t1,t2,t3=ty,tz,tx
  else
   i1,i2,i3=sz,sz+sy,sz+sy+1
   t1,t2,t3=tz,ty,tx
  end
 end

 local a=sdf_cache.dist

 local v0=a[o]
 local v1=a[o+i1]
 local v2=a[o+i2]
 local v3=a[o+i3]

 return v0+t1*(v1-v0)+t2*(v2-v1)+t3*(v3-v2)
end

function sdf_cache_bake_normals(sdf_cache)
 local nx,ny,nz=sdf_cache.nx,sdf_cache.ny,sdf_cache.nz
 local sy,sz=nx,nx*ny
 local d=sdf_cache.dist

 sdf_cache.normal_x={}
 sdf_cache.normal_y={}
 sdf_cache.normal_z={}

 local ax,ay,az=sdf_cache.normal_x,sdf_cache.normal_y,sdf_cache.normal_z

 local i=0

 for iz=0,nz-1 do
  local zm=iz>0 and -sz or 0
  local zp=iz<nz-1 and sz or 0

  if sdf_cache.wrap_z then
   if iz==0 then zm=(nz-1)*sz end
   if iz==nz-1 then zp=-(nz-1)*sz end
  end

  for iy=0,ny-1 do
   local ym=iy>0 and -sy or 0
   local yp=iy<ny-1 and sy or 0

   for ix=0,nx-1 do
    local xm=ix>0 and -1 or 0
    local xp=ix<nx-1 and 1 or 0

    i=i+1

    local dx=d[i+xp]-d[i+xm]
    local dy=d[i+yp]-d[i+ym]
    local dz=d[i+zp]-d[i+zm]

    -- Compensate for one-sided differences at non-periodic grid boundaries.
    if xm==0 or xp==0 then dx=dx*2 end
    if ym==0 or yp==0 then dy=dy*2 end
    if zm==0 or zp==0 then dz=dz*2 end

    local len=math.sqrt(dx*dx+dy*dy+dz*dz)

    if len>0.000001 then
     ax[i]=dx/len
     ay[i]=dy/len
     az[i]=dz/len
    else
     ax[i],ay[i],az[i]=0,1,0
    end
   end
  end
 end

 return true
end

function sdf_cache_nearest(sdf_cache,x,y,z)
 local gx=(x-sdf_cache.x0)/sdf_cache.cell
 local gy=(y-sdf_cache.y0)/sdf_cache.cell
 local gz=(z-sdf_cache.z0)/sdf_cache.cell

 if (gx<0) or (gx>=sdf_cache.nx-1) or (gy<0) or (gy>=sdf_cache.ny-1) then
  return nil
 end

 if sdf_cache.wrap_z then
  gz=gz%sdf_cache.nz
 elseif (gz<0) or (gz>=sdf_cache.nz-1) then
  return nil
 end

 local ix=math.floor(gx+0.5)
 local iy=math.floor(gy+0.5)
 local iz=math.floor(gz+0.5)

 if sdf_cache.wrap_z then 
    iz=iz%sdf_cache.nz 
 end

 return 1+ix+sdf_cache.nx*(iy+sdf_cache.ny*iz)
end

function sdf_cache_material(sdf_cache,x,y,z)
 if sdf_cache.mat then
  local i=sdf_cache_nearest(sdf_cache,x,y,z)
  if i then
   return sdf_cache.mat[i] or sdf_cache.default_material
  end
 end

 return sdf_cache.default_material
end

function sdf_cache_normal(sdf_cache,x,y,z)
 if sdf_cache.normal_x then
  local i=sdf_cache_nearest(sdf_cache,x,y,z)
  if i then
   return sdf_cache.normal_x[i],sdf_cache.normal_y[i],sdf_cache.normal_z[i]
  end
 end

 return 0,1,0
end