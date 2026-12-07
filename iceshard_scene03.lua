--------------------------------------------------------------------------------------------------
-- Scene 03 - Rotating box
--------------------------------------------------------------------------------------------------

function sdf_scene03(scene,x,y,z)
 x,y,z = mult_point(x,y,z,scene.OBJT)
 
 local d,m = sdf_round_box(x,y,z,0,0,0,scene03.CUBE_HALF_SIZE,scene03.CUBE_HALF_SIZE,scene03.CUBE_HALF_SIZE,scene03.CUBE_BEVEL,scene.object_material or scene03.MAT_CUBE) 

 m.object_transform = scene.OBJT
 return d,m
end

function broadphase_scene03(scene,options,ox,oy,oz,dx,dy,dz)
    -- Transform ray into object space
    local rox,roy,roz = mult_point(ox,oy,oz,scene.OBJT)
    local rdx,rdy,rdz = mult_point(dx,dy,dz,scene.OBJT)

    return ray_aabb(
        rox,roy,roz,
        rdx,rdy,rdz,
        options.max_dist,
        -scene03.CUBE_HALF_SIZE,-scene03.CUBE_HALF_SIZE,-scene03.CUBE_HALF_SIZE,
         scene03.CUBE_HALF_SIZE, scene03.CUBE_HALF_SIZE, scene03.CUBE_HALF_SIZE
    )
end

local scene03 =
{
    sdf = sdf_scene03,
    broadphase = broadphase_scene03,

    OBJT= {1,0,0,0,1,0,0,0,1},
    axis = {normalize(0.66,1,0)},

    CUBE_HALF_SIZE = 0.75,
    CUBE_BEVEL = 0.20,
    MAT_CUBE = {
        shader = REFRACT,
        color = 11,
        frosted_color = 12,
        strength = 8,
        tolerance = 0.6,
        noise_scale = 6,
        normal_perturb = 0.1,
        --tint_color = 6,
        --tint_scale = 0.25
    }
}
