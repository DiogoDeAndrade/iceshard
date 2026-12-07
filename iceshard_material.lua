--------------------------------------------------------------------------------------------------
-- Material functions
function UNLIT(material, normal, ray_dir, world_pos)
 return material.color,1
end

function LIT(material, normal, ray_dir, world_pos)
 diffuse=math.max(0, dot(normal[1], normal[2], normal[3], dir_light[1], dir_light[2], dir_light[3]))    
 return bayer4(material.color,RENDER_CONFIGS.dark_color[material.color+1],diffuse),diffuse
end

function GRADIENT_LIT(material,normal,ray_dir,world_pos)
 diffuse=math.max(0,normal[1]*dir_light[1]+normal[2]*dir_light[2]+normal[3]*dir_light[3])
 local brightness=(material.ambient or 0)+diffuse*(material.diffuse or 1)

 local colors=material.colors
 local index=math.floor(brightness*#colors)+1
 index=math.max(1,math.min(#colors,index))

 return colors[index],brightness
end

function CAVE_SOLID(material,normal,ray_dir,world_pos)
 return 10,1
end

function REFRACT(material, normal, ray_dir, world_pos)
-- Sample noise in object space
 if material.object_transform~=nil and material.normal_perturb~=0 then
  local lx,ly,lz = mult_point(world_pos[1],world_pos[2],world_pos[3],material.object_transform)

  normal = perturb_normal(normal,lx,ly,lz,material)
 end

 -- Calculate screen-space offset
 local ox = normal[1] * material.strength
 local oy = -normal[2] * material.strength
 
 -- Sample coordinates (clamped to screen)
 local sx = math.floor(current_x + ox + 0.5)
 local sy = math.floor(current_y + oy + 0.5)
 
 sx = math.max(0, math.min(239, sx))
 sy = math.max(0, math.min(135, sy))
 
 -- Read background
 -- Slow version
 --vbank(0)
 --local color = pix(sx,sy)
 --vbank(1)

 -- Fast version
 -- Need to do copy bank 0 framebuffer into MAP RAM using something like "memcpy(0x8000,0x0000,16320)"
 local color=peek4(0x10000+sy*240+sx)
 
 if material.frosted_color ~= nil then
  -- Preserve frosted edges
  local facing = math.abs(dot(normal[1],normal[2],normal[3],ray_dir[1],ray_dir[2],ray_dir[3]))
  
  if facing <= material.tolerance then
   local p = 1 - facing/material.tolerance
   p = p^3
   color = bayer4(material.frosted_color, color, p)
  end
 end

 if material.tint_color ~= nil then
  color = bayer8(material.tint_color, color, material.tint_scale or 0.5)
 end

 if material.remap_strenght ~= nil and material.remap_strenght > 0 then    
    color = bayer8(material.remap_tint[color+1], color, material.remap_strenght)
 end
 
 return color,1
end

function compute_normal_fwd(scene,options,d,x,y,z)
 local e=options.normal_epsilon or 0.01

 local nx=scene:sdf(x+e,y,z)-d
 local ny=scene:sdf(x,y+e,z)-d
 local nz=scene:sdf(x,y,z+e)-d

 return normalize(nx,ny,nz)
end

function compute_normal_ctr(scene,options,x,y,z)
 local e = options.normal_epsilon or 0.01
 local nx1 = scene:sdf(x+e,y,z)
 local nx2 = scene:sdf(x-e,y,z)
 local ny1 = scene:sdf(x,y+e,z)
 local ny2 = scene:sdf(x,y-e,z)
 local nz1 = scene:sdf(x,y,z+e)
 local nz2 = scene:sdf(x,y,z-e)
 
 return normalize(nx1-nx2,ny1-ny2,nz1-nz2)
end

--------------------------------------------------------------------------------------------------
-- Point light shader

point_light={
 x=0,
 y=2,
 z=0,
 radius=8,
 intensity=1.5,
 ambient=0.25
}
-- Light direction
dir_light = {normalize(-0.4, 0.6, -0.7)}

function POINT_LIT(material,normal,ray_dir,world_pos)
 local light=point_light

 local lx=light.x-world_pos[1]
 local ly=light.y-world_pos[2]
 local lz=light.z-world_pos[3]

 local d2=lx*lx+ly*ly+lz*lz
 local radius2=light.radius*light.radius

 local brightness=light.ambient

 if d2<radius2 and d2>0.000001 then
  local inv=1/math.sqrt(d2)

  local diffuse=math.max(0,(normal[1]*lx+normal[2]*ly+normal[3]*lz)*inv)

  local attenuation=1-d2/radius2

  brightness=brightness+diffuse*attenuation*light.intensity
 end

 local dark=material.dark or RENDER_CONFIGS.dark_color[material.color+1]

 return bayer4(material.color,dark,brightness),brightness
end

--------------------------------------------------------------------------------------------------
-- Default materials
DEFAULT_MATERIALS={
    GREEN = { shader = LIT, color = 5 },
    RED = { shader = LIT, color = 2 },
    BLUE = { shader = LIT, color = 9 },
    BASE = { kind = UNLIT, object_transform = nil }
}

