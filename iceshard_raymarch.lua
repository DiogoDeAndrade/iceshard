--------------------------------------------------------------------------------------------------
-- Raymarch
function raymarch(scene,options,x,y,calc_normal,out)
 current_x = x
 current_y = y

 -- Transform normalized camera-space direction into world space.
 local rx,ry,rz=camera_ray(x,y)

 -- Broadphase
 local t_near = 0
 local t_far = options.max_dist or 100

 if scene.broadphase ~= nil then
  local intersects,rt_near,rt_far = scene:broadphase(options,cam_x,cam_y,cam_z,rx,ry,rz)

  if not intersects then
   if out then out.hit=false end
   return false
  end
  if rt_near ~= nil then
    t_near = rt_near
  end
  if rt_far ~= nil then
    t_far = rt_far
  end
 end

 -- Raymarch
 local dist=t_near
 local hit=false
 local px,py,pz=0,0,0
 local d,material
 local step_scale=options.step_scale or 1
 local epsilon = options.epsilon

 for i=1,options.max_steps do 
  -- Stop at bounding volume exit
  if dist>t_far then
   break
  end

  -- Current position along ray
  px,py,pz = add_scaled(cam_x, cam_y, cam_z, rx, ry, rz, dist)
 
  -- Distance to nearest surface
  d,material=scene:sdf(px,py,pz)
 
  -- Check intersection
  if d<epsilon then
   hit=true
   break
  end
 
  -- Advance along ray
  dist=dist+math.max(epsilon,d*step_scale)
 end

 if hit and scene.surface_material then
  material=scene:surface_material(px,py,pz,material)
 end

 -- Optimized path: write to preallocated sample
 if out then
  out.hit=hit
  out.depth=dist
  out.material=material

  local p=out.pos
  p[1],p[2],p[3]=px,py,pz

  local r=out.dir
  r[1],r[2],r[3]=rx,ry,rz

  local n=out.normal

  if hit and calc_normal then
   if scene.normal then
    n[1],n[2],n[3]=scene:normal(px,py,pz,material)
   elseif options.fast_normals then
    n[1],n[2],n[3]=compute_normal_fwd(scene,options,d,px,py,pz)
   else
    n[1],n[2],n[3]=compute_normal_ctr(scene,options,px,py,pz)
   end
  else
   n[1],n[2],n[3]=0,0,0
  end

  return
 end

 -- Original path: preserve existing API
 local normal={0,0,0}

 if hit and calc_normal then
  if scene.normal then
   normal={scene:normal(px,py,pz,material)}
  elseif options.fast_normals then
   normal={compute_normal_fwd(scene,options,d,px,py,pz)}
  else
   normal={compute_normal_ctr(scene,options,px,py,pz)}
  end
 end

 return hit,dist,normal,material,{rx,ry,rz},{px,py,pz}
end

local INTERP={
   samples={},
   cached_step=nil,
   x0={},
   x1={},
   w0={},
   w1={},
   nearest={},
   phase=1,
   last_scene=nil
}

-- Third argument is optional; previous raymarch_interpolated calls still work.
function raymarch_interpolated(scene,options)
 local t0=time()

 local clip=RENDER_CONFIGS.rca
 local xmin=clip[1]
 local xmax=clip[2]
 local ymin=clip[3]
 local ymax=clip[4]
 
 step=options.sample_step or 2
 
 local phase=nil

 if options.interleave and
  INTERP.last_scene==scene and
  INTERP.cached_step==step and
  INTERP.xmin==xmin and
  INTERP.xmax==xmax and
  INTERP.ymin==ymin and
  INTERP.ymax==ymax then

  INTERP.phase=1-INTERP.phase
  phase=INTERP.phase
 else
  INTERP.phase=1
 end

 INTERP.xmin=xmin
 INTERP.xmax=xmax
 INTERP.ymin=ymin
 INTERP.ymax=ymax

 INTERP.last_scene=options.interleave and scene or nil
 options=options or {}
 local fog_enabled=options.fog_enabled
 local fog_color=options.fog_color or 1
 local fog_start=options.fog_start or 0
 local fog_end=options.fog_end or options.max_dist
 local fog_inv=1/math.max(0.001,fog_end-fog_start)
 local inv_step = 1 / step

 local sample_w=math.floor(239*inv_step)+1
 local sample_h=math.floor(135*inv_step)+1
 
 local count=sample_w*sample_h

 for i=#INTERP.samples+1,count do
  INTERP.samples[i]={
   hit=false,
   depth=0,
   material=nil,
   normal={0,0,0},
   pos={0,0,0},
   dir={0,0,0}
  }
 end

 -- Rebuild horizontal lookup only when sample step changes
 if INTERP.cached_step~=step then
  for x=0,239 do
   local gx=x*inv_step
   local x0=math.floor(gx)
   local x1=math.min(x0+1,sample_w-1)
   local tx=gx-x0

   INTERP.x0[x]=x0+1
   INTERP.x1[x]=x1+1
   INTERP.w0[x]=1-tx
   INTERP.w1[x]=tx
   INTERP.nearest[x]=(tx<=0.5 and x0 or x1)+1
  end
  INTERP.cached_step=step
 end

 local data=INTERP.samples

 local stride=phase~=nil and 2 or 1
 local calc_normal=options.compute_normals~=false

 local sx0=xmin//step
 local sx1=math.min(xmax//step+1,sample_w-1)

 local sy0=ymin//step
 local sy1=math.min(ymax//step+1,sample_h-1)

 for row=sy0,sy1 do
  local y=row*step
  local offset=row*sample_w+1

  local first=sx0

  if phase~=nil then
   first=first+(row+phase-first)%2
  end

  for ix=first,sx1,stride do
   raymarch(scene,options,ix*step,y,calc_normal,data[offset+ix])
  end
 end

 local world_pos={0,0,0}
 local ray_dir_temp={0,0,0}
 local normal_temp={0,0,0}

 local t1=time()

 -- Pass 2: Interpolate geometry and shade every pixel
 local first_y=ymin

 if phase~=nil then
  first_y=first_y+(phase-first_y)%2
 end

 for y=first_y,ymax,stride do
  local gy=y*inv_step
  local y0=math.floor(gy)
  local y1=math.min(y0+1,sample_h-1)
  local ty=gy-y0

  local wy0=1-ty
  local wy1=ty

  local row0=y0*sample_w
  local row1=y1*sample_w
  local near_row=ty<=0.5 and row0 or row1

  -- Incremental interpolation state
  local previous_cell=-1

  local interp_depth,depth_increment=0,0

  local px,py,pz=0,0,0
  local dx,dy,dz=0,0,0

  local d00,d10,d01,d11
  local smooth_cell=false

  for x=xmin,xmax do
   current_x=x
   current_y=y

   local ix0=INTERP.x0[x]

    -- Recalculate only when entering a new sampling cell
    if ix0~=previous_cell then
        local ix1=INTERP.x1[x]
        local cell_offset=x-(ix0-1)*step

        d00=data[row0+ix0]
        d10=data[row0+ix1]
        d01=data[row1+ix0]
        d11=data[row1+ix1]

        smooth_cell=d00.hit and d10.hit and d01.hit and d11.hit

        if smooth_cell and options.edge_aware then
          local min_depth=math.min(d00.depth,d10.depth,d01.depth,d11.depth)
          local max_depth=math.max(d00.depth,d10.depth,d01.depth,d11.depth)
          
          smooth_cell=max_depth-min_depth<(options.edge_threshold or 0.6)
        end

        previous_cell=ix0

        -- Interpolate depth vertically at both endpoints
        local a=d00.depth*wy0+d01.depth*wy1
        local b=d10.depth*wy0+d11.depth*wy1

        depth_increment=(b-a)*inv_step
        interp_depth=a+depth_increment*cell_offset

        -- Interpolate world position at both endpoints
        if options.ihp then
            local p00=d00.pos
            local p10=d10.pos
            local p01=d01.pos
            local p11=d11.pos

            local ax=p00[1]*wy0+p01[1]*wy1
            local ay=p00[2]*wy0+p01[2]*wy1
            local az=p00[3]*wy0+p01[3]*wy1

            local bx=p10[1]*wy0+p11[1]*wy1
            local by=p10[2]*wy0+p11[2]*wy1
            local bz=p10[3]*wy0+p11[3]*wy1

            dx=(bx-ax)*inv_step
            dy=(by-ay)*inv_step
            dz=(bz-az)*inv_step

            px=ax+dx*cell_offset
            py=ay+dy*cell_offset
            pz=az+dz*cell_offset
        end
    end

   local nearest=data[near_row+INTERP.nearest[x]]

   if smooth_cell or (options.edge_aware and nearest.hit) then

    -- Skip normal interpolation when unnecessary
    local normal=nearest.normal

    if smooth_cell and options.compute_normals~=false and options.interpolate_normals~=false then
      
        local wx0=INTERP.w0[x]
        local wx1=INTERP.w1[x]

        local w00=wx0*wy0
        local w10=wx1*wy0
        local w01=wx0*wy1
        local w11=wx1*wy1

        local nx=d00.normal[1]*w00+d10.normal[1]*w10+d01.normal[1]*w01+d11.normal[1]*w11
        local ny=d00.normal[2]*w00+d10.normal[2]*w10+d01.normal[2]*w01+d11.normal[2]*w11
        local nz=d00.normal[3]*w00+d10.normal[3]*w10+d01.normal[3]*w01+d11.normal[3]*w11

        local len2=nx*nx+ny*ny+nz*nz

        if len2>0.000001 then
            local inv=1/math.sqrt(len2)
            normal_temp[1]=nx*inv
            normal_temp[2]=ny*inv
            normal_temp[3]=nz*inv
            normal=normal_temp
        end
    end

    -- Interpolate ray depth
    local depth=smooth_cell and interp_depth or nearest.depth

    local fog_only=false

    if fog_enabled then
     if depth>=fog_end then
      fog_only=true
     elseif depth>fog_start then
      local amount=(depth-fog_start)*fog_inv
      local threshold=(RENDER_CONFIGS.bayer_matrix4[(y%4)*4+(x%4)+1]+0.5)/16

      fog_only=amount>=threshold
     end
    end
 
    if fog_only then
     pix(x,y,fog_color)
    else
     local ray_dir

     if not smooth_cell then
        world_pos[1]=nearest.pos[1]
        world_pos[2]=nearest.pos[2]
        world_pos[3]=nearest.pos[3]
        ray_dir=nearest.dir
     elseif options.ihp then
        world_pos[1]=px
        world_pos[2]=py
        world_pos[3]=pz

        ray_dir=nearest.dir
     else
      local rx,ry,rz=camera_ray(x,y)

      ray_dir_temp[1]=rx
      ray_dir_temp[2]=ry
      ray_dir_temp[3]=rz
      ray_dir=ray_dir_temp

      world_pos[1]=cam_x+rx*depth
      world_pos[2]=cam_y+ry*depth
      world_pos[3]=cam_z+rz*depth
     end

     -- Material shader
     local color=nearest.material:shader(normal,ray_dir,world_pos)

     if (options.fade ~= nil) and (options.fade < 1) then
        color = bayer8(color, options.faded_color, options.fade)
     end

     if color~=nil and color>=0 then
        pix(x,y,color)
     end
   end
    
   elseif fog_enabled then
    -- No reliable interpolated hit: let the distant cave fade to fog.
    pix(x,y,fog_color)
   end

   -- Advance even if this pixel missed or was fogged
   interp_depth=interp_depth+depth_increment

   if options.ihp then
    px=px+dx
    py=py+dy
    pz=pz+dz
   end
  end
 end

 raymarch_march_ms=t1-t0
 raymarch_shade_ms=time()-t1

end

function raymarch_depth_at(x,y)
 local step=INTERP.cached_step
 local inv_step=1/step

 if not step then return math.huge end

 local w=math.floor(239*inv_step)+1
 local h=math.floor(135*inv_step)+1

 local ix=math.max(0,math.min(
  w-1,math.floor(x*inv_step+0.5)
 ))

 local iy=math.max(0,math.min(
  h-1,math.floor(y*inv_step+0.5)
 ))

 local s=INTERP.samples[1+ix+iy*w]

 if s and s.hit then
  return s.depth
 end

 return math.huge
end

function raymarch_hex_side(scene,options)
 local col_spacing=6
 local row_spacing=4

 local max_col=math.floor(239/col_spacing)

 for col=0,max_col do
  local x=col*col_spacing
  local y_offset=0

  if col % 2 == 1 then
   y_offset=2
  end

  for y=y_offset,135,row_spacing do
   local hit,dist,normal,material,ray_dir,world_pos=raymarch(scene,options,x,y,true)

   if hit then
    local color,diffuse = material:shader(normal,ray_dir,world_pos)
    draw_hexagon_pixel_side(x,y,color,RENDER_CONFIGS.dark_color[color+1])
   end
  end
 end
end
