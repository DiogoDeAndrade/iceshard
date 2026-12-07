local END_TITLE={
    DURATION=10,
    SCROLL_SPEED_X=3,
    SCROLL_SPEED_Y=2,
    time=0,
    init_stage=0
}

function end_title_draw_background(t)
 local cx=120+12*math.sin(t*0.35)
 local cy=68+8*math.cos(t*0.28)

 local zoom=1.5+1.2*(0.5+0.5*math.sin(t*1.1))
 local angle=0.10*math.sin(t*0.45)

 local c=math.cos(angle)
 local s=math.sin(angle)

 local function uv(dx,dy)
  local u=cx+( dx*c+dy*s)/zoom
  local v=cy+(-dx*s+dy*c)/zoom
  return u,v
 end

 local u1,v1=uv(-120,-68)
 local u2,v2=uv( 120,-68)
 local u3,v3=uv(-120, 68)
 local u4,v4=uv( 120, 68)

 vbank(1)

 -- full screen textured quad from vbank(0)
 ttri(0,0, 240,0, 0,136,u1,v1, u2,v2, u3,v3,2)

 ttri(240,0, 240,136, 0,136,u2,v2, u4,v4, u3,v3,2)
end

function end_title(delta_time)
 if END_TITLE.time==0 then
  vbank(1)
  poke(0x03FF8, 15)
  cls(0) 
  
  if END_TITLE.init_stage == 0 then
    END_TITLE.init_stage = 1
    reset_background(123, 0, 0)
    vbank(0)
    ICE_TEXTURE.cell_size = 50
  end
  vbank(0)
  if ice_background(END_TITLE.init_stage) then
    UTILS_DATA.fps_lock=0
  else
    END_TITLE.init_stage = END_TITLE.init_stage + 1
    return
  end

  set_music_volume(1)
 end

 END_TITLE.time=END_TITLE.time+delta_time

 vbank(1)
 poke(0x03FF8, 15)

 -- Background
 end_title_draw_background(END_TITLE.time)

 -- Text
 local text="THE END"
 local size=1.5
 local w=hershey_width(text,1)*size
 local x=(240-w)/2
 local y=-20+90*math.max(0,math.min(1,(END_TITLE.time - 1)/1))

 hershey_text(text,x,y,size,4,3)

 local text="THANKS FOR WATCHING"
 local size=0.65
 local w=hershey_width(text,1)*size
 local x=(240-w)/2
 local y=160-60*math.max(0,math.min(1,((END_TITLE.time - 3)/1)))
 hershey_text(text,x,y,size,5,7)

 local v = math.max(0, ((END_TITLE.time + 0.5)/ END_TITLE.DURATION))
 set_music_volume(1 - v)
 
 if (iris_fade(END_TITLE.time,END_TITLE.DURATION,1)) then
    END_TITLE.time = 0
    END_TITLE.init_stage = 0
    return true
 end
end

function end_title_copper(line)
 local s=get_shine(line,END_TITLE.time,4,1.4,24)

 vbank(1)

 palette_shine(10,s,65,166,246,180,230,255)
 palette_shine(11,s,115,239,247,240,255,255)
 palette_shine(12,s,244,244,244,255,255,255)

 local y=-20+90*math.max(0,math.min(1,END_TITLE.time-1))

 if line<y-15 then
  gradient_color(4,line,y-20,y-15,255,240,184,255,176,82)
 else
  gradient_color(4,line,y-15,y,255,176,82,223,84,46)
 end
end
