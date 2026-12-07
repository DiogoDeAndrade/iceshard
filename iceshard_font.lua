-------------------------------------------------------------------------------------------------
-- Polygon font rendering
-- Hershey Simplex baked meshes; fixed stroke width 3.2, optional 1px line outline
local C="ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.,!?':;-+() /"
-- Encoding: for each character in C:
-- [Advance][Vertex count][Strip Count][X1,Y1][X2,Y2]...[Xn,Yn][Count][I1][I2]...[In]
-- Vertex position X = X * 2 + 2, Y = Y * 2 + 56 (encoded as a byte = value + 33 '!'), ranges x = [-1 to 45.5], y = [-28.0, 18.5], precision 0.5
local S=[====[3,#![']-N1-/H58=NC]I[7+;H,(')+*&$%!#"%#%'+65&A4J6E..2>,(,.F(\A>.@<V>\EZBIJJFCBS.VD8JR-$*&'(2,+-14/*%#!"30).'%&%$!%0/.1$)'*68&62>,4,07*3&>/Z3T*U4\?T>\HUKNFKB7F=K:<2H3,H&J,@*%#!"34021(*'()56&(*(,+-/.&%$&75$!$%61%.V.2(\=T:\AZDHFUJJB:J>F3=4A.:,(,*/.-,*+']====]..
[====[)(*(&$%!#"0/$/-"$$'(4-$.VH\HV.F>F>@.2H2H,(\.@(,)#"!*$,+'%%$&+%('),3+$.2H,(,.F(\.\>F>@H2.@("!#*$('%&%$#$")!6;&62>,4,*3.:,H&>(P6V/Z4\?T>\CZDLJPJF:F:L?4F=K:C.DN/.0Q.-+)*:(&'%$!9#*21/08.,-)&"7465%#"!4$/327-%D@J,D,.@.,(,.F(\.\DFD\J\("*!'$&%%)('&%+*,"$!#")]====]..
[====[%"(,(\.\.,%"!#$1.#$P*H$H,S)Z5T4\<W8N>P>,8,0V-#"!$%-'&()*+$+),6-%.L(\.\5FF]KZ9AL/G*.C.,(,(#"!*$'&%(')*%+*,"$$&%2'#.VF\FV.,(,(\&#"!&%$!%$9.%;P9]?[H@H\N\N,H,.@.,'-(\.\'#"!)*+&('$&%%-,)+%($!#7+$(\.\.:DND\J\J,D,.,(,'&%$#)*%"!#*%('$&77'.:/.(8,H&J*U3T<V4\>\]====]..
[====[CZF@JPL>?4H3C.62>,4,/ZDN*&%$#!"243*0.,-6+(*)&()'5&&23/10$'&$$,/06/$.B(,(\.2.\.HA@>HEFD8J>H1>,A4.&#!"$-.,*+')(%&!('$#&%7:&34*3,@;V;L6Q&>(P4\@[FWGbL]FHLJJ8<2>,4,AR.N6V/ZC.D:./+4*$)675(#'"*321890./4&#"!31%&%$4%-,+*63&.F(,(\.@.2.\?FF]KZA>J<D8A4J6E.>,7FED]====]..
[====[*0/-.,+*2'(#"!$1*'&$"%0-%)('1$#!&5:'/42,+.,8&4&:/<?JFG/T)N$S<\:VBRCZHTBNC.E:J5:2+ZHL+B*81/0.-*7,*(9'&$%!#"'5436"!&()28/$')($*,+1)$62D,","2020\6\D2&"!#%$%&%'!$"(!71$0Q*U/Z:V6\CZBQJNDLJ,D,(N.,(,HU3T,(/'&$%0#!",&+*)('%.-,!3($5P9[I-C+'+!-3]&#"!'&$#!$$!&%]====]..
[====[9.&1K5[;=EKA[I[S-M+=+7-)+#--['&%$#)*&#"!-,%('$&$!,+$*#!5-$7JIZ;D7>I.D+*+%.%Z*]D]3D)&%$#,!)*%#"!+%'$(,3*#8D2\8\5>I/E+%+!/1C(#"!)$('%&%$!5,$H2H,D+?2&,&2/V&V&\H\HV()('$!#"%&%$#%+*')56%14(6.8,G&G(R1T-Z:\=TFR@PBAHAF6=4A.4,-.8VAZ,)('&$%#"!32,210/-.,+*5)%'4]====]..
[====[)*$20!5'#586\<\+6.;<(&%$!&#$!#"53%1VH\HV@:DAF6>5<,:2422,*1.8(<.<"\;CD1+"0!1%$&'2((/.-,*+(%')(*$!#"55%.S*M%P4V+Z:\@QAZFU?DFA=<=2*,*2BJI,=T1BHN,4)'(2&$%!#"(3,*+04'&/.-1,$,3-5.%:N:\@\@NJNJH:9A.<+#N/H@H:H+)(',-!+*')&#!$,&$!#"$$&%58&/;'H/B/T*M%P+Z2\@QAZFU]====]..
[====[BLFA@E8@A<::02D2D,*,8VHN,!1/0.-,7)+*(#"!5243()*6($'&$$&%$!/#5<&(J*U.K0Q8V/Z:\=TFUBL@GHJFC3D6</??4B9G6C.<,34/.*68BA>AZ0);('%&$"#!08675*#0./9:+-,&54132&+,*)($6515)#H2H,C+@2&,&2-[3]'"!#$%&%'$(!5:&7D-A.I(:/4+.&J.S(W?T2\CZBPHRHJ?4F:C.<,/;7=@IAA4V?;0&%$4"5]====]..
[====[!76/-.*,+(+)('#"!(3201975%&3%0%(8+*5<';4D3?.628,-.,<(3&>(E1D6F8L?I/T,O'R+Z2\;T?ZDR@=.7-J>AF;,*)'(8&$%!#"*!"7;:.,-9(6543/21&,9+*'%4.6;$/10+%"4W&W-^-P%#"!$+(#+\-P&W0a&a+f4W'&%$!'"$!#"+)#&W-^4W-P*N0N0,*,%"!#$%&%'(36&8G2C2N8N>8BAD682?.:,.50,(1&<,<;>22.W5]====]..
[====[^<W5P,.-+,1*()%'&'#"!0&%%3245$#!$$+/.+(#+6&;+@2620-*&1&%$!#"%'&!%+)#&W-^4W-P-8-F4?&?%"!#$%'&%(+,$-8-F4?&?-P&W+\0a&a+f4W'*)('+%%#"!$$%'&;%"(JRJRD(D%"!#$;-%:\@\@JRJRD@D@2:2:D(D(J:J("!#,&)(%$#%&%*)+,$&('/,".C*8(K>g._9l0T3)>'9"43,*)(+"!#'%$&/,#.[$g)l4K4_]====]..
[====[:K2:88/))"$'*)('&$%!#"%*)+'1!!7%"J##h(kO&%"!#$]====]
local F={}
do
 -- Each call gets one byte from stream (0..93)
 local p=1
 local function n()
  local r=S:byte(p)-33 
  p=p+1 
  return r 
 end
 -- For each character
 for i=1,#C do
  local w,nv,ns=n(),n(),n()
  local v,tr,e={},{},{}
  -- Decode positions
  for j=1,nv do v[j]={(n()-2)*.5,(n()-56)*.5} end
  -- Setup edge array - indexes with the packed key of the edge (e1+128+e2), since we always have less than 128 vertices on our letters
  local function E(a,b)
   if a>b then a,b=b,a end
   local k=a*128+b
   e[k]=not e[k]
  end
  -- Decode strips
  for j=1,ns do
   local count=n()
   local a,b=n()+1,n()+1
   for k=3,count do
    local c=n()+1
    if k%2==1 then
     tr[#tr+1]=a tr[#tr+1]=b tr[#tr+1]=c
    else
     tr[#tr+1]=b tr[#tr+1]=a tr[#tr+1]=c
    end
    E(a,b) E(b,c) E(c,a)
    a,b=b,c
   end
  end
  -- Decode outline - e has all edges
  local border={}
  for k,yes in pairs(e) do
   if yes then
    border[#border+1]=k//128
    border[#border+1]=k%128
   end
  end
  F[C:sub(i,i)]={w,v,tr,border}
 end
end

function hershey_width(s,scale)
 local w=0
 for i=1,#s do w=w+(F[s:sub(i,i)] or F["?"])[1] end
 return w*scale
end

function refract_text(s,x,y,scale,t,strength,tint_color,tint_scale,outline)
 local tinted=tint_color~=nil and (tint_scale or 0)>0
 for i=1,#s do
  local f=F[s:sub(i,i)] or F["?"]
  local w=f[1]*scale
  if x+w+4*scale>=0 and x-4*scale<240 then
   local v,tr,border=f[2],f[3],f[4]
   for j=1,#tr,3 do
    local a,b,c=v[tr[j]],v[tr[j+1]],v[tr[j+2]]
    local ax,ay=x+a[1]*scale,y+a[2]*scale
    local bx,by=x+b[1]*scale,y+b[2]*scale
    local cx,cy=x+c[1]*scale,y+c[2]*scale
    if tinted then
     refract_tri_with_tint(ax,ay,bx,by,cx,cy,t,strength,true,tint_color,tint_scale,x,y)
    else
     refract_tri(ax,ay,bx,by,cx,cy,t,strength,true,x,y)
    end
   end
   if outline~=nil then
    for j=1,#border,2 do
     local a,b=v[border[j]],v[border[j+1]]
     line(x+a[1]*scale,y+a[2]*scale,x+b[1]*scale,y+b[2]*scale,outline)
    end
   end
  end
  x=x+w
  if x>244 then break end
 end
end

-------------------------------------------------------------------------------------------------
-- Scrollers
function draw_scroller(s, time)
 local tr=s.transform
 local o=s.options

 local c=math.cos(tr.angle or 0)
 local sn=math.sin(tr.angle or 0)
 local kx=(tr.scale or 1)*(tr.sx or 1)
 local ky=(tr.scale or 1)*(tr.sy or 1)

 local tx,ty=tr.x or 0,tr.y or 0
 local size=s.size
 local strength=o.strength or 5
 local ns=o.noise_scale or 1
 local tint=o.tint_color
 local amount=o.tint_scale
 local outline=o.outline
 local opaque=tint~=nil and amount~=nil and amount>=1

 local vx,vy,ux,uy={},{},{},{}
 local pen=0

 -- Conservative glyph culling radius
 local radius=30*size*math.max(math.abs(kx),math.abs(ky))+5

 for i=1,#s.display_text do
  local f=F[s.display_text:sub(i,i)] or F["?"]
  local adv,v,tris,border=f[1],f[2],f[3],f[4]

  -- Approximate glyph center, after affine transform
  local gx=240+(pen+adv*0.5)*size-s.scroll
  local gy=s.y-10*size
  local dx=(gx-120)*kx
  local dy=(gy-68)*ky

  local mx=120+tx+c*dx-sn*dy
  local my=68+ty+sn*dx+c*dy

  if mx>=-radius and mx<=240+radius
   and my>=-radius and my<=136+radius then

   -- Transform each unique glyph vertex
   for j=1,#v do
    local px=240+(pen+v[j][1])*size-s.scroll
    local py=s.y+v[j][2]*size

    -- Affine transform around screen center (120,68)
    local dx=(px-120)*kx
    local dy=(py-68)*ky

    local wx=120+tx+c*dx-sn*dy
    local wy=68+ty+sn*dx+c*dy

    vx[j],vy[j]=wx,wy

    if not opaque then
     local du,dv=get_refraction_uv((pen+v[j][1])*ns,v[j][2]*ns,time*(o.noise_speed or 1),strength)

     ux[j]=wx+c*du-sn*dv
     uy[j]=wy+sn*du+c*dv
    end
   end

   -- Refracted fill, optionally tinted
   for j=1,#tris,3 do
     local a,b,d=tris[j],tris[j+1],tris[j+2]

     if opaque then
       tri(vx[a],vy[a],vx[b],vy[b],vx[d],vy[d],tint)
     else
       refract_tri_uv(vx[a],vy[a],vx[b],vy[b],vx[d],vy[d],ux[a],uy[a],ux[b],uy[b],ux[d],uy[d],tint,amount)
     end
   end

   -- One-pixel outline
   local outline=s.outlines[i] or s.options.outline
   if outline~=nil then
    for j=1,#border,2 do
     local a,b=border[j],border[j+1]
     line(vx[a],vy[a],vx[b],vy[b],outline)
    end
   end
  end

  pen=pen+adv
 end
end

local function parse_scroller_text(text)
 local chars,colors={},{}
 local color=nil
 local i=1

 while i<=#text do
  local a,b,n=text:find("<outline=(%d+)>",i)

  if a==i then
   color=tonumber(n)
   i=b+1
  else
   chars[#chars+1]=text:sub(i,i)
   colors[#chars]=color
   i=i+1
  end
 end

 return table.concat(chars),colors
end

local Scroller={}
Scroller.__index=Scroller

function new_scroller(text,opt)
 opt=opt or {}

 local s=setmetatable({
  text=text,
  speed=opt.speed or 40,
  y=opt.y or 100,
  size=opt.size or 3,
  loop=opt.loop~=false,
  options=opt,
  transform=opt.transform or {x=0,y=0,scale=1,sx=1,sy=1,angle=0},
  scroll=0,
  width=hershey_width(text,1)
 },Scroller)

 s:restart()
 return s
end

function Scroller:restart()
 self.display_text,self.outlines=parse_scroller_text(self.text)
 self.width=hershey_width(self.display_text,1)
 self._text=self.text
 local limit=240+self.width*self.size
 self.scroll=self.speed<0 and limit or 0
 self.last=nil
end

function Scroller:run(delta_time)
 if self.text~=self._text then self:restart() end

 self.scroll=self.scroll+self.speed*delta_time

 local limit=240+self.width*self.size
 if self.loop then
  if self.speed>=0 and self.scroll>limit then
   self.scroll=0
  elseif self.speed<0 and self.scroll<0 then
   self.scroll=limit
  end
 else
  self.scroll=math.max(0,math.min(limit,self.scroll))
 end

 draw_scroller(self, self.scroll/1000)
end

function Scroller:is_done()
 if self.loop then return false end

 local limit=240+self.width*self.size
 if self.speed>=0 then
  return self.scroll>=limit
 else
  return self.scroll<=0
 end
end

function hershey_text(s,x,y,size,fill,outline)
 local pen=0

 for i=1,#s do
  local f=F[s:sub(i,i)] or F["?"]
  local adv,v,tris,border=f[1],f[2],f[3],f[4]

  -- Solid polygon fill
  for j=1,#tris,3 do
   local a,b,c=v[tris[j]],v[tris[j+1]],v[tris[j+2]]
   tri(x+(pen+a[1])*size,y+a[2]*size,
       x+(pen+b[1])*size,y+b[2]*size,
       x+(pen+c[1])*size,y+c[2]*size,
       fill)
  end

  -- Outline
  if outline~=nil then
   for j=1,#border,2 do
    local a,b=v[border[j]],v[border[j+1]]
    line(x+(pen+a[1])*size,y+a[2]*size,
         x+(pen+b[1])*size,y+b[2]*size,
         outline)
   end
  end

  pen=pen+adv
 end
end
