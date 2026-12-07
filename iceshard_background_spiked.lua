-------------------------------------------------------------------------------------------------
-- Background code - Spiked mountains
background_speed=46

-- This makes an "ice texture" that we use for the mountains (near and far)
function ice_mask(u,a,base)
 local i=u//1
 local f=u-i

 local n=(i~i>>3)&15
 i=i+1
 local j=(i~i>>3)&15

 return a>=base+2+base*(n+(j-n)*f)/15
end

function spiked_mountain(total_time_in_sec)
 local t=total_time_in_sec*background_speed

 local dx=math.cos(t/100)
 local dy=1-dx*dx

 local sqrt=math.sqrt
 local atan=math.atan
 local abs=math.abs
 local pix=pix
 local mask=ice_mask

 local ox=-120+40*dx
 local oy=88-8*dy

 -- Texture animation offsets (including division by 16)
 local near_offset=t
 local far_offset=t/16

 -- Angular bounds
 local low_slope=math.tan(14/22)
 local high_slope=math.tan(math.pi-38/22)

 for y=0,135 do
  local ry=oy-y
  local ry2=ry*ry
  local rydy=ry*dy
  local yp=y&1

  local low_cut=ry*low_slope
  local high_cut=-ry*high_slope

  for x=0,239 do
   local rx=x+ox
   local c=5

   -- Skip region where neither mask can be true
   if abs(rx)>=low_cut then

    local dist=sqrt(rx*rx+ry2)
     +.35*(rx*dx-rydy)

    local v=((x~yp)&1)*2|yp

    if v*2<dist-15 then

     -- Region where near mask is always true
     if abs(rx)<=high_cut then
      c=9
     else
      local u=1200/dist
      local a=22*abs(atan(rx,ry))

      if mask(u+near_offset,a,18) then
       c=9
      elseif v<2 and mask(u+far_offset,a,12) then
       c=8
      end
     end
    end
   end

   pix(x,y,c)
  end
 end
end