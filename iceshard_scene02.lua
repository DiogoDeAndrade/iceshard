--------------------------------------------------------------------------------------------------
-- Scene 02 - Penguin
-- Materials / palette indices
local PENGUIN_DEFS={
    MAT_BODY  = { shader = LIT, color = 15 },-- dark grey, reads as black with your dithering
    MAT_WHITE = { shader = LIT, color = 12 },
    MAT_BEAK  = { shader = LIT, color = 3 },-- orange
    MAT_EYE   = { shader = LIT, color = 0 }, -- black

    wing_left_c = 1,
    wing_left_s = 0,
    wing_right_c = 1,
    wing_right_s = 0,   
    eye_offset_x = 0,
    eye_offset_y = 0,   
    foot_left_lift = 0,
    foot_left_stride = 0,    
    foot_right_lift = 0,
    foot_right_stride = 0,
}

function update_penguin_wings(left_angle,right_angle)
 -- If only one angle is supplied, use it for both wings
 if right_angle == nil then
     right_angle = left_angle
 end
 
 PENGUIN_DEFS.wing_left_c = math.cos(left_angle)
 PENGUIN_DEFS.wing_left_s = math.sin(left_angle)
 
 PENGUIN_DEFS.wing_right_c = math.cos(right_angle)
 PENGUIN_DEFS.wing_right_s = math.sin(right_angle)
end

function update_penguin_eyes(dir_x,dir_y,dir_z)

    dir_x = dir_x or 0
    dir_y = dir_y or 0
    dir_z = dir_z or 1

    -- Normalize direction
    local len = math.sqrt(
        dir_x*dir_x +
        dir_y*dir_y +
        dir_z*dir_z
    )

    if len < 0.0001 then
        dir_x,dir_y = 0,0
    else
        dir_x = dir_x/len
        dir_y = dir_y/len
    end

    -- Maximum pupil displacement
    local max_offset = 0.07

    PENGUIN_DEFS.eye_offset_x = dir_x*max_offset
    PENGUIN_DEFS.eye_offset_y = dir_y*max_offset
end

function update_penguin_feet(left_lift,left_stride,
                             right_lift,right_stride)

    PENGUIN_DEFS.foot_left_lift = left_lift or 0
    PENGUIN_DEFS.foot_left_stride = left_stride or 0

    PENGUIN_DEFS.foot_right_lift = right_lift or 0
    PENGUIN_DEFS.foot_right_stride = right_stride or 0
end

function sdf_penguin(x,y,z,geometry_only)
 local d,m
 local sd,sm
 
 -- Symmetry: fold negative X onto positive X
 local ax = math.abs(x)
 
 -- Main body
 d,m = sdf_ellipsoid(x,y,z, 0,-0.05,0, 0.95,1.35,0.90, PENGUIN_DEFS.MAT_BODY)
 
 -- Head
 sd,sm = sdf_sphere(x,y,z, 0,1.15,0.05, 0.72, PENGUIN_DEFS.MAT_BODY)
 d,m = sdf_smooth_add(d,m,sd,sm,0.25)
 
 -- Wings (symmetric geometry, independent rotation)

 -- Shoulder pivot
 local px = 0.68
 local py = 0.55
 
 -- Select angle based on original side
 local wc,ws
 
 if x < 0 then
     wc,ws = PENGUIN_DEFS.wing_left_c,PENGUIN_DEFS.wing_left_s
 else
     wc,ws = PENGUIN_DEFS.wing_right_c,PENGUIN_DEFS.wing_right_s
 end
 
 -- Inverse rotation of query coordinates
 local dx = ax-px
 local dy = y-py
 
 local wx = px + wc*dx + ws*dy
 local wy = py - ws*dx + wc*dy
 
 -- Evaluate the rotated wing
 sd,sm = sdf_ellipsoid(wx,wy,z,0.82,0.10,0.05,0.26,0.78,0.42,PENGUIN_DEFS.MAT_BODY)
  d,m = sdf_smooth_add(d,m,sd,sm,0.14)
 
 if geometry_only ~= true then
    -- White belly
    sd = sdf_ellipsoid(x,y,z,0,-0.10,0.70,0.60,0.98,0.42,PENGUIN_DEFS.MAT_WHITE)
    d,m = sdf_paint(d,m,sd,PENGUIN_DEFS.MAT_WHITE)
 
    -- White face patch
    sd = sdf_ellipsoid(x,y,z,0,1.02,0.62,0.43,0.30,0.25,PENGUIN_DEFS.MAT_WHITE)
    d,m = sdf_paint(d,m,sd,PENGUIN_DEFS.MAT_WHITE)
 end
 
 -- Beak
 sd,sm = sdf_ellipsoid(x,y,z, 0,0.86,0.74, 0.20,0.12,0.28, PENGUIN_DEFS.MAT_BEAK)
 d,m = sdf_union(d,m,sd,sm)
 
 sd,sm = sdf_ellipsoid(x,y,z, 0,0.76,0.66, 0.16,0.08,0.18, PENGUIN_DEFS.MAT_BEAK)
 d,m = sdf_union(d,m,sd,sm)
 
-- Feet (symmetric geometry, independent animation)
 local foot_lift,foot_stride
 
 if x < 0 then
     foot_lift = PENGUIN_DEFS.foot_left_lift
     foot_stride = PENGUIN_DEFS.foot_left_stride
 else
     foot_lift = PENGUIN_DEFS.foot_right_lift
     foot_stride = PENGUIN_DEFS.foot_right_stride
 end
 
 sd,sm = sdf_ellipsoid(ax,y,z,0.28,-1.38 + foot_lift,0.24 + foot_stride,0.25,0.10,0.36,PENGUIN_DEFS.MAT_BEAK) 
 d,m = sdf_union(d,m,sd,sm) 

 if geometry_only ~= true then
    -- Eyes (symmetric geometry, animated gaze)
    -- Horizontal movement must be mirrored in folded space
    local eye_side = x < 0 and -1 or 1

    local eye_x = 0.20 + eye_side*PENGUIN_DEFS.eye_offset_x
    local eye_y = 1.16 + PENGUIN_DEFS.eye_offset_y

    sd = sdf_sphere(ax,y,z,eye_x,eye_y,0.68,0.12,PENGUIN_DEFS.MAT_EYE)
    d,m = sdf_paint(d,m,sd,PENGUIN_DEFS.MAT_EYE)
 end
 
 return d,m
end

function broadphase_scene02(scene,options,ox,oy,oz,dx,dy,dz)
 -- Transform ray into object space
 local rox,roy,roz = mult_point(ox,oy,oz,scene.OBJT)
 local rdx,rdy,rdz = mult_point(dx,dy,dz,scene.OBJT)

 return ray_aabb(rox,roy,roz,rdx,rdy,rdz,options.max_dist,-1.9,-1.60,-1.05,1.9,1.98, 1.10)
end
