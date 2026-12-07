-------------------------------------------------------------------------------------------------
-- Ice texture background
local ICE_TEXTURE={
    background_dirty = true,
    seed = 1,
    cell_size = 50,
    warp_step = 16,
    warp_strength = 10,
    outer_factor = 4.0*3.0*3.0*3,
    inner_factor = 4.0*1.45*1.45*3,
    core_factor = 4*0.55*0.55*3,
    ice_scroll_x=0,
    ice_scroll_y=0,
    ice_dark=9,
    ice_blue=10,
    ice_cyan=11,
    ice_white=12
}

-- Deterministic spatial hash (0..1)
function ice_hash(x,y,seed)
 local h=(x*73856093+y*19349663+seed*83492791+12345)%2147483647

 h=(h*48271)%2147483647

 return h/2147483647
end

function reset_background(seed,scroll_x,scroll_y)
 if seed ~= nil then
  ICE_TEXTURE.seed=seed
 end

 if scroll_x ~= nil then
  ICE_TEXTURE.ice_scroll_x=scroll_x
 end

 if scroll_y ~= nil then
  ICE_TEXTURE.ice_scroll_y=scroll_y
 end

 ICE_TEXTURE.background_dirty=true
end


function ice_background(stage)
 local C=ICE_TEXTURE

 if not C.background_dirty then
  return true
 end

 -- Preserve original synchronous behaviour
 if stage==nil then
  for s=1,10 do
   ice_background(s)
  end
  return true
 end

 local floor=math.floor

 -------------------------------------------------------------------------------------------------
 -- Stage 1: Prepare grids
 if stage==1 then
  local seed=C.seed
  local scroll_x=C.ice_scroll_x
  local scroll_y=C.ice_scroll_y
  local cell_size=C.cell_size
  local warp_step=C.warp_step

  local padding=C.warp_strength+cell_size*2

  local world_min_x=scroll_x-padding
  local world_max_x=scroll_x+239+padding
  local world_min_y=scroll_y-padding
  local world_max_y=scroll_y+135+padding

  -- Voronoi seeds

  local cell_min_x=floor(world_min_x/cell_size)-1
  local cell_max_x=floor(world_max_x/cell_size)+1
  local cell_min_y=floor(world_min_y/cell_size)-1
  local cell_max_y=floor(world_max_y/cell_size)+1

  local seed_cols=cell_max_x-cell_min_x+1

  local seed_x={}
  local seed_y={}
  local seed_tone={}

  for cy=cell_min_y,cell_max_y do
   for cx=cell_min_x,cell_max_x do

    local idx=(cy-cell_min_y)*seed_cols
     +(cx-cell_min_x)+1

    local jx=0.18+ice_hash(cx,cy,seed+1)*0.64
    local jy=0.18+ice_hash(cx,cy,seed+2)*0.64

    seed_x[idx]=(cx+jx)*cell_size
    seed_y[idx]=(cy+jy)*cell_size
    seed_tone[idx]=ice_hash(cx,cy,seed+3)
   end
  end

  -- Warp / cloud grid
  local warp_min_x=floor(world_min_x/warp_step)-1
  local warp_max_x=floor(world_max_x/warp_step)+1
  local warp_min_y=floor(world_min_y/warp_step)-1
  local warp_max_y=floor(world_max_y/warp_step)+1

  local warp_cols=warp_max_x-warp_min_x+1

  local warp_x={}
  local warp_y={}
  local cloud={}

  for gy=warp_min_y,warp_max_y do
   for gx=warp_min_x,warp_max_x do

    local idx=(gy-warp_min_y)*warp_cols
     +(gx-warp_min_x)+1

    warp_x[idx]=(ice_hash(gx,gy,seed+11)*2-1)
     *C.warp_strength

    warp_y[idx]=(ice_hash(gx,gy,seed+12)*2-1)
     *C.warp_strength

    cloud[idx]=ice_hash(gx,gy,seed+13)
   end
  end

  -- Persist data between stages
  C.build={
   seed=seed,
   scroll_x=scroll_x,
   scroll_y=scroll_y,

   cell_min_x=cell_min_x,
   cell_min_y=cell_min_y,
   seed_cols=seed_cols,

   seed_x=seed_x,
   seed_y=seed_y,
   seed_tone=seed_tone,

   warp_min_x=warp_min_x,
   warp_min_y=warp_min_y,
   warp_cols=warp_cols,

   warp_x=warp_x,
   warp_y=warp_y,
   cloud=cloud
  }

  return false
 end

 local B=C.build
 local seed=B.seed
 local scroll_x=B.scroll_x
 local scroll_y=B.scroll_y

 -------------------------------------------------------------------------------------------------
 -- Stages 2-9: Generate image in horizontal bands
 if stage>=2 and stage<=9 then
  local y_start=(stage-2)*17
  local y_end=math.min(135,y_start+16)

  local cell_size=C.cell_size
  local warp_step=C.warp_step

  local cell_min_x=B.cell_min_x
  local cell_min_y=B.cell_min_y
  local seed_cols=B.seed_cols

  local seed_x=B.seed_x
  local seed_y=B.seed_y
  local seed_tone=B.seed_tone

  local warp_min_x=B.warp_min_x
  local warp_min_y=B.warp_min_y
  local warp_cols=B.warp_cols

  local warp_x=B.warp_x
  local warp_y=B.warp_y
  local cloud=B.cloud

  local ice_blue=C.ice_blue
  local ice_dark=C.ice_dark
  local ice_cyan=C.ice_cyan
  local ice_white=C.ice_white

  local core_factor=C.core_factor
  local inner_factor=C.inner_factor
  local outer_factor=C.outer_factor

  local pix=pix
  local bayer4=bayer4

  for y=y_start,y_end do

   current_y=y

   local sample_y=y+scroll_y

   local gy=floor(sample_y/warp_step)
   local ty=sample_y/warp_step-gy
   ty=ty*ty*(3-2*ty)

   local warp_row=(gy-warp_min_y)*warp_cols

   for x=0,239 do

    current_x=x

    local sample_x=x+scroll_x

    -- Warp lookup
    local gx=floor(sample_x/warp_step)

    local tx=sample_x/warp_step-gx
    tx=tx*tx*(3-2*tx)

    local lx=gx-warp_min_x

    local i00=warp_row+lx+1
    local i10=i00+1
    local i01=i00+warp_cols
    local i11=i01+1

    local wx0=warp_x[i00]+(warp_x[i10]-warp_x[i00])*tx
    local wx1=warp_x[i01]+(warp_x[i11]-warp_x[i01])*tx
    local wx=wx0+(wx1-wx0)*ty

    local wy0=warp_y[i00]+(warp_y[i10]-warp_y[i00])*tx
    local wy1=warp_y[i01]+(warp_y[i11]-warp_y[i01])*tx
    local wy=wy0+(wy1-wy0)*ty

    local c0=cloud[i00]+(cloud[i10]-cloud[i00])*tx
    local c1=cloud[i01]+(cloud[i11]-cloud[i01])*tx
    local cloud_value=c0+(c1-c0)*ty

    local px=sample_x+wx
    local py=sample_y+wy

    -- Voronoi nearest two seeds
    local cx=floor(px/cell_size)
    local cy=floor(py/cell_size)

    local d1=1e30
    local d2=1e30

    local sx1,sy1=0,0
    local sx2,sy2=0,0
    local best_idx=1

    for sy=cy-1,cy+1 do

     local seed_row=(sy-cell_min_y)*seed_cols-cell_min_x+1

     for sx=cx-1,cx+1 do

      local idx=seed_row+sx

      local vx=seed_x[idx]
      local vy=seed_y[idx]

      local dx=px-vx
      local dy=py-vy
      local ds=dx*dx+dy*dy

      if ds<d1 then

       d2=d1
       sx2,sy2=sx1,sy1

       d1=ds
       sx1,sy1=vx,vy
       best_idx=idx

      elseif ds<d2 then

       d2=ds
       sx2,sy2=vx,vy
      end
     end
    end

    local tone=seed_tone[best_idx]*0.6+cloud_value*0.4

    local color

    if tone<0.35 then
     color=bayer4(ice_blue,ice_dark,tone/0.35)

    elseif tone<0.78 then
     color=bayer4(ice_cyan,ice_blue,
      (tone-0.35)/0.43)

    else
     color=bayer4(ice_white,ice_cyan,
      (tone-0.78)/0.22)
    end

    ------------------------------------------------------------------------------------------------
    -- Crack bands

    local dx=sx2-sx1
    local dy=sy2-sy1
    local pair_sq=dx*dx+dy*dy
    local delta=d2-d1
    local edge_sq=delta*delta

    if edge_sq<pair_sq*core_factor then
     color=ice_white
    elseif edge_sq<pair_sq*inner_factor then
     color=ice_cyan
    elseif edge_sq<pair_sq*outer_factor then
     color=bayer4(ice_cyan,ice_blue,0.35)
    end

    pix(x,y,color)
   end
  end

  return false
 end

 -------------------------------------------------------------------------------------------------
 -- Stage 10: Inclusions and bubbles
 if stage==10 then

  local spacing=16

  local min_cx=floor(scroll_x/spacing)-1
  local max_cx=floor((scroll_x+239)/spacing)+1
  local min_cy=floor(scroll_y/spacing)-1
  local max_cy=floor((scroll_y+135)/spacing)+1

  -- Small inclusions
  for cy=min_cy,max_cy do
   for cx=min_cx,max_cx do

    if ice_hash(cx,cy,seed+201)<0.65 then

     local wx=(cx+0.15+ice_hash(cx,cy,seed+202)*0.7)*spacing

     local wy=(cy+0.15+ice_hash(cx,cy,seed+203)*0.7)*spacing

     local px=floor(wx-scroll_x+0.5)
     local py=floor(wy-scroll_y+0.5)

     local c=ice_hash(cx,cy,seed+204)

     pix(px,py,c>0.72 and C.ice_white or C.ice_cyan)
    end
   end
  end

  -- Trapped air bubbles
  for cy=min_cy,max_cy do
   for cx=min_cx,max_cx do

    if ice_hash(cx,cy,seed+301)<0.42 then

     local wx=(cx+0.15+ice_hash(cx,cy,seed+302)*0.7)*spacing

     local wy=(cy+0.15+ice_hash(cx,cy,seed+303)*0.7)*spacing

     local bx=floor(wx-scroll_x+0.5)
     local by=floor(wy-scroll_y+0.5)

     local r=1+floor(ice_hash(cx,cy,seed+304)*2)

     circb(bx,by,r,C.ice_cyan)
     pix(bx-1,by-1,C.ice_white)
    end
   end
  end

  -- Release temporary data
  C.build=nil
  C.background_dirty=false

  return true
 end

 return false
end
