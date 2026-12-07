-------------------------------------------------------------------------------------------------
-- Refracting/tinted triangle renderer

-- Cheap, smooth procedural displacement
function get_refraction_uv(x,y,t,strength)
 strength=strength or 5

 local dx=math.sin(x*0.073+y*0.11+t*1.3)+0.5*math.sin(x*0.21-y*0.09-t*0.7)
 local dy=math.cos(x*0.09-y*0.065+t*0.9)+0.5*math.sin(y*0.18+x*0.04+t*1.1)

 return dx*strength,dy*strength
end

function refract_uv(x1,y1,x2,y2,x3,y3,t,strength,local_space,origin_x,origin_y)
 local ox=local_space and (origin_x or x1) or 0
 local oy=local_space and (origin_y or y1) or 0

 local u1,v1=get_refraction_uv(x1-ox,y1-oy,t,strength)
 local u2,v2=get_refraction_uv(x2-ox,y2-oy,t,strength)
 local u3,v3=get_refraction_uv(x3-ox,y3-oy,t,strength)

 return x1+u1,y1+v1,x2+u2,y2+v2,x3+u3,y3+v3
end

function refract_tri(x1,y1,x2,y2,x3,y3,t,strength,local_space,origin_x,origin_y)
 local u1,v1,u2,v2,u3,v3 = refract_uv(x1,y1,x2,y2,x3,y3,t,strength,local_space,origin_x,origin_y)

 ttri(x1,y1,x2,y2,x3,y3,u1,v1,u2,v2,u3,v3,2,-1)
end

function refract_tri_with_tint(x1,y1,x2,y2,x3,y3,t,strength,local_space,tint_color,tint_scale,origin_x,origin_y)

 local u1,v1,u2,v2,u3,v3=refract_uv(x1,y1,x2,y2,x3,y3,t,strength,local_space,origin_x,origin_y)

 refract_tri_uv(x1,y1,x2,y2,x3,y3,u1,v1,u2,v2,u3,v3,tint_color,tint_scale)
end

function refract_tri_uv(x1,y1,x2,y2,x3,y3,u1,v1,u2,v2,u3,v3,tint_color,tint_scale)

 ttri(x1,y1,x2,y2,x3,y3,u1,v1,u2,v2,u3,v3,2,-1)

 -- Optional tinting pass
 tint_scale=math.max(0,math.min(1,tint_scale or 0))
 if tint_color==nil or tint_scale<=0 then return end

 if tint_scale>=1 then
  tri(x1,y1,x2,y2,x3,y3,tint_color)
  return
 end

 local minx=math.max(0,math.floor(math.min(x1,x2,x3)))
 local maxx=math.min(239,math.ceil(math.max(x1,x2,x3)))
 local miny=math.max(0,math.floor(math.min(y1,y2,y3)))
 local maxy=math.min(135,math.ceil(math.max(y1,y2,y3)))

 local area=(x2-x1)*(y3-y1)-(y2-y1)*(x3-x1)
 if area==0 then return end

 -- Bayer-dithered tint over the triangle
 for y=miny,maxy do
  for x=minx,maxx do
   local threshold=(RENDER_CONFIGS.bayer_matrix4[(y%4)*4+(x%4)+1]+0.5)/16

   if tint_scale>=threshold then
    local px,py=x+0.5,y+0.5

    local e1=(x2-x1)*(py-y1)-(y2-y1)*(px-x1)
    local e2=(x3-x2)*(py-y2)-(y3-y2)*(px-x2)
    local e3=(x1-x3)*(py-y3)-(y1-y3)*(px-x3)

    if e1*area>=0 and e2*area>=0 and e3*area>=0 then
     pix(x,y,tint_color)
    end
   end
  end
 end
end