
local frost_tips={}
local frost_crystals={}

local FROST={
  SLOWDOWN=0.1,
  MIN_SPEED=0.08
}

function frost_rand(a)
 return (math.random()*2-1)*a
end

function frost_add(x,y,a,len,depth)
 frost_tips[#frost_tips+1]={
  x=x,y=y,a=a,
  n=0,total=math.max(2,math.floor(len)),
  depth=depth,side=1
 }
end

function frost_reset()
 frost_tips={}
 frost_crystals={}
end

function frost_seed(x,y,angle,size)
 size=size or 40
 frost_tips={}
 frost_crystals[#frost_crystals+1]={
    tips=frost_tips,
    born=time()/1000,
    carry=0
 }
 -- Several overlapping primary stems
 for i=-1,1 do
  frost_add(x,y,angle+i*0.32+frost_rand(0.08),size*(0.8+math.random()*0.4),0)
 end
end

function frost_update_one(budget)
 for i=1,budget do
  local count=#frost_tips
  if count==0 then return end

  -- Pick an active tip
  local idx=math.random(count)
  local t=frost_tips[idx]
  local d=t.depth

  -- Advance with subtle curvature
  t.a=t.a+frost_rand(d==0 and 0.012 or 0.025)
  local step=d==0 and 1.5 or (d==1 and 1.25 or 1)
  local nx=t.x+math.cos(t.a)*step
  local ny=t.y+math.sin(t.a)*step

  local col
  if d==0 then
    col=11      -- primary
  elseif d==1 then
    col=10      -- secondary
  else
    col=9      -- tertiary
  end

  local c = pix(t.x,t.y)
  if (c == 9) then
    col = 10
  elseif (c == 10) then
    col = 11
  elseif (c == 11) then
    col = 12
  end

  local r = d==0 and 1 or (d==1 and 1 or 0)
  circ(t.x,t.y, r, col)
  --line(t.x,t.y,nx,ny,col)

  t.x,t.y=nx,ny
  t.n=t.n+1

  -- Retire finished or offscreen tips
  if (t.n>=t.total) or (nx< -4) or (nx>244) or (ny< -4) or (ny>140) then
   frost_tips[idx]=frost_tips[count]
   frost_tips[count]=nil

  -- Generate secondary and tertiary branches
  elseif d<2 then
   local interval=d==0 and 4 or 3
   if t.n%interval==0 then
    local p=t.n/t.total
    local envelope=math.sin(math.pi*p)

    if d==0 then
     -- Two branches, approximately symmetric
     for sign=-1,1,2 do
      local len=t.total*0.82*envelope*(0.8+math.random()*0.4)
      if len>=3 then
       frost_add(nx,ny,t.a+sign*(0.7+frost_rand(0.12)),len,1)
      end
     end
    else
     -- Tiny alternating needles
     local len=t.total*0.20*envelope
     if len>=2 and math.random()<0.5 then
        frost_add(nx,ny,t.a+t.side*(1+frost_rand(0.15)),len,2)
     end
     t.side=-t.side
    end
   end
  end
 end
end

function frost_update(budget)
 local now=time()/1000

 for _,c in ipairs(frost_crystals) do
  if #c.tips>0 then
   local age=now-c.born

   local speed=FROST.MIN_SPEED+
    (1-FROST.MIN_SPEED)/(1+FROST.SLOWDOWN*age)

   c.carry=c.carry+budget*speed
   local steps=math.floor(c.carry)
   c.carry=c.carry-steps

   frost_tips=c.tips
   frost_update_one(steps)
  end
 end
end