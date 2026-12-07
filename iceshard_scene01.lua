--------------------------------------------------------------------------------------------------
-- Scene 01 - two spheres, smooth union

function sdf_scene01(scene,x,y,z)
 x,y,z=mult_point(x,y,z,scene.OBJT)
 
 local d1, m1 = sdf_sphere(x,y,z,0,0,0,1.5,DEFAULT_MATERIALS.GREEN)
 local d2, m2 = sdf_sphere(x,y,z,1.75,0,0,1,DEFAULT_MATERIALS.RED)
 
 local d3, m3 = sdf_smooth_add(d1, m1, d2, m2, 0.5)

 m3.object_transform = scene.OBJT

 return d3,m3
end

function broadphase_scene01(scene, options,ox, oy, oz, dx, dy, dz)
 -- Transform ray into object space
 local rox,roy,roz = mult_point(ox,oy,oz,scene.OBJT)
 local rdx,rdy,rdz = mult_point(dx,dy,dz,scene.OBJT)

 -- Single enclosing sphere
 return ray_sphere(rox,roy,roz,rdx,rdy,rdz,options.max_dist,0.625,0,0,2.25)
end

local scene01 = 
{
    sdf = sdf_scene01,
    broadphase = broadphase_scene01,
    -- Variables
    OBJT= {1,0,0,0,1,0,0,0,1},
    axis={normalize(0.66, 1, 0)}
}