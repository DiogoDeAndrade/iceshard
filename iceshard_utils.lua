local UTILS_DATA=
{
    fps=0,
    ms=0,
    fps_frames=0,
    fps_start=0,
    fps_lock = 0,
    last_frame_end=nil,
}

--------------------------------------------------------------------------------------------------
-- FPS
function draw_fps(draw_background)
 draw_background = draw_background or false
 rect(0,0,100,16,0)
 UTILS_DATA.fps_frames=UTILS_DATA.fps_frames+1

 local now=time()
 local elapsed=now-UTILS_DATA.fps_start

 if elapsed>=1000 then
  UTILS_DATA.fps=UTILS_DATA.fps_frames*1000/elapsed
  UTILS_DATA.ms=elapsed/UTILS_DATA.fps_frames

  UTILS_DATA.fps_frames=0
  UTILS_DATA.fps_start=now
 end

 print("FPS:"..math.floor(UTILS_DATA.fps+.5),1,1,12)
 print("MS :"..(math.floor(UTILS_DATA.ms*10+.5)/10),1,8,12)
end

function iris_fade(t, duration, iris_time)
 local p=1

 -- Opening
 if t<iris_time then
  p=t/iris_time

 -- Closing
 elseif t>duration-iris_time then
  p=(duration-t)/iris_time
 end

 p=math.max(0,math.min(1,p))

 -- Smoothstep easing
 p=p*p*(3-2*p)

 if p>=1 then
  return false
 end

 -- Rectangle expands from screen center
 local hw=math.ceil(120*p)
 local hh=math.ceil(68*p)

 local x0=120-hw
 local x1=120+hw
 local y0=68-hh
 local y1=68+hh

 -- Four black rectangles surrounding the opening
 rect(0,0,x0,136,0)
 rect(x1,0,240-x1,136,0)
 rect(x0,0,x1-x0,y0,0)
 rect(x0,y1,x1-x0,136-y1,0)

 return t>=duration
end

function wait_fps()
    if UTILS_DATA.fps_lock>0 and UTILS_DATA.last_frame_end then
        local target=UTILS_DATA.last_frame_end+1000/UTILS_DATA.fps_lock

        while time()<target do
        end
    end

    UTILS_DATA.last_frame_end=time()
end

function set_music_volume(vol)
 vol=math.max(0,math.min(15,math.floor(vol * 15)))
 for ch=0,3 do
  poke(0x14000+ch,vol*17)
 end
end
