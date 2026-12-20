-- Shared geometry for the build, simulation, camera and world map.
-- Waterlines intersect the terrain triangles at y = 0.
local A={X=384,Z=320,step=16,objects={},cells={},cover={},items={},beasts={},lookouts={}}
local min,max,abs,sqrt,cos,sin,floor=math.min,math.max,math.abs,math.sqrt,math.cos,math.sin,math.floor
local function clamp(x,a,b) return math.clamp(x,a,b) end
local function distance(x,z,u,w) return sqrt((x-u)^2+(z-w)^2) end
A.distance=distance
local seed=13903
function A.rng()
    seed=seed*16807%2147483647
    return seed/2147483647
end
local function random(a,b) return a+(b-a)*A.rng() end
A.starts={{-146,155},{125,73},{-24,145},{53,220}}
A.lakes={{-24,94,86},{216,-86,78},{-234,-162,60}}
A.rivers={
    {{190,-302},{190,-217},{220,-132},{216,-86},{155,-15},{78,-15},{10,64},{-24,94}},
    {{-254,-282},{-234,-162},{-138,-92},{-138,-19},{-43,54},{-24,94}},
    {{-24,94},{-46,195},{-154,238},{-257,238},{-345,281}},
    {{216,-86},{270,1},{272,114},{237,224},{250,305}},
}
local function lineDistance(x,z,p,q)
    local a,b=q[1]-p[1],q[2]-p[2]
    local s=clamp(((x-p[1])*a+(z-p[2])*b)/(a*a+b*b),0,1)
    return distance(x,z,p[1]+s*a,p[2]+s*b)
end
local function shape(x,z)
    local shore=1000
    for _,circle in A.lakes do shore=min(shore,distance(x,z,circle[1],circle[2])-circle[3]) end
    for i,r in A.rivers do
        for j=2,#r do shore=min(shore,lineDistance(x,z,r[j-1],r[j])-(i==3 and 20 or 23)) end
    end
    local noise=1.5*sin(x*.034+sin(z*.027))+1.27*cos(z*.033)+.73*sin(x*.053+z*.042)
    local y=clamp(shore*.48,-13,5.8)+noise*clamp((shore-10)/24,0,1)
    if distance(x,z,-276,61)<82 or distance(x,z,33,-207)<85 then y=6 end
    local ridge=math.max(0,max(abs(x)-346,abs(z)-284))
    if shore>14 then y+=ridge*.87*clamp((shore-14)/28,0,1) end
    return y
end
local grid={}
for x=-A.X,A.X,A.step do
    grid[x]={}
    for z=-A.Z,A.Z,A.step do grid[x][z]=shape(x,z) end
end
A.grid=grid
function A.ground(x,z)
    x,z=clamp(x,-A.X,A.X-.001),clamp(z,-A.Z,A.Z-.001)
    local s=A.step
    local i,j=floor(x/s)*s,floor(z/s)*s
    local dx,dz=(x-i)/s,(z-j)/s
    local a,b,c,d=grid[i][j],grid[i+s][j],grid[i][j+s],grid[i+s][j+s]
    if dx+dz<=1 then return a+(b-a)*dx+(c-a)*dz end
    return d+(c-d)*(1-dx)+(b-d)*(1-dz)
end
function A.zone(x,z)
    if distance(x,z,-276,62)<65 then return "Ember Cave" end
    if distance(x,z,33,-207)<105 then return "Frost Peak" end
    if distance(x,z,216,-86)<85 then return "Sunken Temple" end
    if distance(x,z,-234,-162)<68 then return "Quiet Cove" end
    if A.ground(x,z)<0 then return distance(x,z,-24,94)<90 and "Moonlake" or "Riverbend" end
    if x<-180 then return "Amber Woods" end
    if z>180 then return "Wind Meadows" end
    if x>150 then return "Fern Grove" end
    return "Dawn Valley"
end

A.guardians={
    {name="Cindermaw",site="Ember Cave",color="FF8549",x=-276,z=58,y=6,trigger=38,range=51,life=1900,scale=1.5,move="Earthbreaker"},
    {name="Frostwing",site="Frost Peak",color="99E8FF",x=33,z=-207,y=60,trigger=32,range=47,life=2200,scale=1.75,move="Frost Ring"},
    {name="Riftfang",site="Sunken Temple",color="BAA2FF",x=216,z=-86,y=-3,trigger=39,range=58,life=1920,scale=1.55,move="Dark Vortex"},
}
A.marks={
    {name="Dawntree",x=-183,z=78,hue="FFAD69"},
    {name="Wind Wings",x=148,z=167,hue="FFD767"},
    {name="Stone Arch",x=-275,z=114,hue="FA9056"},
    {name="Frost Steps",x=33,z=-136,hue="99E8FF"},
    {name="Sun Reef",x=-21,z=65,hue="58F8FF",wet=true},
    {name="Cove Pearl",x=-237,z=-161,hue="88FFE7",wet=true},
    {name="Deep Gate",x=169,z=-70,hue="D6A1FF",wet=true},
    {name="Blue Falls",x=272,z=108,hue="89BDFF",wet=true},
    {name="Scout Bridge",x=-138,z=-53,hue="E7DFAB",wet=true,bridge=true},
}
A.bridges={{-138,-53,0},{114,-15,1},{-197,238,1},{272,48,0},{190,-241,0}}
-- Each route begins at the end of the starter trail. The third coordinate
-- is the height of the hoop. Land routes use the local surface by default.
A.trails={
    {name="Ember Trail",spirit="Ember",color="FFA16A",gates={
        {-146,102},{-171,79},{-198,92},{-199,129},{-249,129},{-276,119}}},
    {name="Fern Trail",spirit="Fern",color="A2FF7C",gates={
        {119,32},{114,-15,10.3},{114,-64},{80,-83},{58,-105},{33,-122,14.5}}},
    {name="Reef Trail",spirit="Ripple",color="60F7FF",gates={
        {-24,89,-3},{-21,65,-8},{36,35,-2},{77,-14,-3},{114,-15,-3},{160,-19,-4},{180,-52,-8}}},
    {name="Sky Trail",spirit="Sunny",color="FFDE67",gates={
        {53,167,14},{93,145,33},{148,167,38},{192,146,49},{241,121,65},{277,111,79}}},
}
local function bin(x,z) return floor(x/24)*100+floor(z/24) end
local empty={}
function A.near(x,z) return A.cells[bin(x,z)] or empty end
local function box(kind,x,y,z,w,h,d,angle,color,group)
    local c,s=cos(angle or 0),sin(angle or 0)
    local r={kind=kind,x=x,y=y,z=z,w=w,h=h,d=d,low=y-h*.5,top=y+h*.5,c=c,s=s,
        angle=angle or 0,color=color,group=group}
    table.insert(A.objects,r)
    local ex,ez=(abs(c)*w+abs(s)*d)*.5+3,(abs(s)*w+abs(c)*d)*.5+3
    for i=floor((x-ex)/24),floor((x+ex)/24) do
        for j=floor((z-ez)/24),floor((z+ez)/24) do
            local b=i*100+j
            A.cells[b]=A.cells[b] or {}
            table.insert(A.cells[b],r)
        end
    end
    return r
end
function A.localPoint(o,x,z)
    local u,v=x-o.x,z-o.z
    return o.c*u-o.s*v,o.s*u+o.c*v
end
function A.inside(o,x,z,pad)
    local u,v=A.localPoint(o,x,z)
    return abs(u)<o.w*.5+pad and abs(v)<o.d*.5+pad
end
function A.support(x,z,limit,radius)
    local y=A.ground(x,z)
    local obj=nil
    for _,o in A.near(x,z) do
        if o.top<=limit and o.top>y and A.inside(o,x,z,radius or 0) then y=o.top obj=o end
    end
    return y,obj
end
-- Obstacles on the attack segment also block line of sight for predators.
function A.clear(x,y,z,u,v,w)
    local dx,dy,dz=u-x,v-y,w-z
    local count=math.ceil(max(abs(dx),abs(dy),abs(dz))/.95)
    for i=1,count-1 do
        local t=i/count
        local a,b,c=x+dx*t,y+dy*t,z+dz*t
        if A.ground(a,c)>b+.18 then return false end
        for _,o in A.near(a,c) do
            if b>o.low and b<o.top and A.inside(o,a,c,0) then return false end
        end
    end
    return true
end

-- Planks sit well above the current. Fish stay under them.
for _,bridge in A.bridges do
    local x,z,axis=table.unpack(bridge)
    local function beam(kind,u,y,w,len,h,depth,color)
        local a,b=x+u,z+w
        if axis==1 then a,b=x+w,z+u len,depth=depth,len end
        return box(kind,a,y,b,len,h,depth,0,color,"Bridges")
    end
    for j=-14,14 do
        local top=7.8-math.max(0,abs(j)-8)*.36
        beam("plank",j*3,top-.6,0,3.01,1.2,15,j%2==0 and "AD7044" or "BF8655")
        if j%2==0 and abs(j)<=10 then
            for _,side in {-1,1} do
                local base=math.abs(j)<4 and top-1.7 or -13
                beam("post",j*3,(top+2.1+base)*.5,side*6.7,1,top+2.1-base,1,"654336")
                beam("rail",j*3,top+1.33,side*6.7,6,.67,.68,"895333")
            end
        end
    end
end
-- The cave has a real ceiling, open mouth, walls and an arena inside.
for _,s in {-1,1} do
    box("wall",-276+s*46,19,58,12,33,97,0,"45405C","Cavern")
    box("arch",-276+s*28,19,105,31,31,13,0,"59516C","Cavern")
    box("arch",-276+s*16,16,109,7,24,13,0,"71627B","Cavern")
    for j=1,4 do
        box("rock",-276+s*(52+j*2),12,24+20*j,19,24+6*sin(j),19,.26*s,"695675","Cavern")
    end
end
box("wall",-276,20,10,104,38,12,0,"473B56","Cavern")
box("roof",-276,36,61,105,10,104,0,"4B435A","Cavern")
box("lintel",-276,29,105,42,8,14,0,"776076","Cavern")
box("roof",-276,45,59,87,12,80,.08,"655477","Cavern")
-- Nine reachable ledges (6 studs per rise) with a broad summit.
for k=1,9 do
    local r=94-6.5*k
    box("tier",33,6+k*6-3.5,-207,2*r,7,2*r,0,k>6 and "738DAA" or "596883","Mountain")
end
for j=1,3 do
    local x,z=216+cos(j*2.094)*34,-86+sin(j*2.094)*34
    for _,s in {-1,1} do box("pillar",x+7*s,-6,z,4,14,4,0,"436985","Temple") end
    box("lintel",x,2.5,z,19,3,4,0,"557895","Temple")
end
-- Climbable canyon stepping stones and the great pink tree.
for i=1,9 do
    local x,z=120+i*5,231-i*5
    local top=8+i*2.7
    box("step",x,top*.5,z,7.3,top,7.3,0,"617E7C","Steps")
end
box("trunk",-183,17,78,9,27,9,.31,"724150","Grove")
for i=1,7 do
    local a=i*2.4
    box("blossom",-183+cos(a)*11,33+5*sin(i),78+sin(a)*11,21,12,19,a,i%2==0 and "ED7797" or "FF9D98","Grove")
end
box("blossom",-183,42,78,26,11,22,.78,"FFB49D","Grove")

local function free(x,z,r)
    for _,s in A.starts do
        if abs(x-s[1])<r+6 and z<s[2]+10+r and z>s[2]-52-r then return false end
    end
    for _,m in A.marks do if distance(x,z,m.x,m.z)<r+7 then return false end end
    for _,m in A.guardians do if distance(x,z,m.x,m.z)<m.range+r+4 then return false end end
    if abs(x-33)<96+r and abs(z+207)<96+r then return false end
    if abs(x+276)<70+r and abs(z-58)<63+r then return false end
    if distance(x,z,-24,181)<r+17 or distance(x,z,216,-5)<r+15 then return false end
    for _,o in A.near(x,z) do if A.inside(o,x,z,r) then return false end end
    return true
end
-- Sunken timber leaves channels under the branches and a pocket of cover on each side.
local function log(x,z,y,a,wet,len)
    local h=wet and 2.6 or 3.2
    box("log",x,y,z,len,h,h,a,wet and "405567" or "76513E",wet and "SunkenLogs" or "Grove")
    for i=-1,1,2 do
        local u=i*len*.29
        local px,pz=x+cos(a)*u,z-sin(a)*u
        box("snag",px,y+1.89,pz,1.66,4,1.74,a,"624B43",wet and "SunkenLogs" or "Grove")
    end
    table.insert(A.cover,{x=x,z=z,y=y,wet=wet,r=math.min(len*.57,11)})
end
log(-40,169,-4.2,.25,true,21)
log(-5,162,-3.8,-.3,true,17)
log(198,-18,-4,0,true,19)
log(230,-21,-4.2,.36,true,22)
for i=1,44 do
    local x,z=random(-335,335),random(-273,273)
    local y=A.ground(x,z)
    if free(x,z,10) and (y>4.5 or y< -7.4) then log(x,z,y+(y<0 and 3.5 or 1.3),random(0,3),y<0,random(12,20)) end
end
for _,l in A.lakes do
    for j=1,14 do
        local a=j*.449+random(-.09,.09)
        local x,z=l[1]+cos(a)*(l[3]-20),l[2]+sin(a)*(l[3]-20)
        local y=A.ground(x,z)
        if y< -7 and free(x,z,7) and j%2==0 then log(x,z,y+3,a+1.57,true,16) end
    end
end
for i=1,475 do
    local x,z=random(-341,341),random(-276,276)
    local y=A.ground(x,z)
    if y<3.35 or not free(x,z,7) then continue end
    local k=A.rng()
    local angle=random(0,math.pi)
    if k<.31 then
        local size=random(3.5,10)
        box("rock",x,y+size*.21-1,z,size,size*.83+2,size*.86,angle,"687883","Rocks")
    elseif k<.43 then
        box("bush",x,y+1.18,z,5.8,3.7,5.6,angle,"37765B","Grove")
        table.insert(A.cover,{x=x,z=z,y=y,wet=false,r=9})
    else
        local h=random(12,25)
        if x<-150 then h*=1.17 end
        local w=2.2+h*.046
        box("trunk",x,y+h*.42-1,z,w,h*.84+3,w,angle,"745039","Grove")
        local pine=z< -90 or math.abs(x)>310
        local leaves= pine and {"27685B","358373","317663"} or (x< -150 and {"D96941","F19A3F","EAA550"} or {"369A63","54AD63","7FC457"})
        for j=1,2 do
            local size=h*(j==1 and .71 or .51)
            box(pine and "pine" or "crown",x,y+h*(.72+j*.22),z,size,h*.3,size,angle+.37*j,leaves[(i+j)%3+1],"Grove")
        end
    end
end

-- Trails, orchard fruit, little insects, schools of krill, rune challenges.
local function pickup(x,z,kind,y)
    local ground=A.ground(x,z)
    table.insert(A.items,{x=x,y=y or (ground< -1 and max(ground+1.1,-3) or ground+1.45),z=z,kind=kind})
end
for k,p in A.starts do
    for j=1,4 do
        local kind=j==2 and ({"insect","fruit","krill","fruit"})[k] or "spark"
        pickup(p[1],p[2]-j*10,kind,k==4 and A.ground(p[1],p[2]-j*10)+3.4 or nil)
    end
end
for j=-10,10 do
    for k=-12,12 do
        local x,z=28*k+random(-8,8),27*j+random(-7,7)
        local y=A.ground(x,z)
        if free(x,z,2.3) then
            local kind
            if y< -1.8 then kind=(j+k)%3==0 and "spark" or "krill"
            elseif y>1 then kind=({"insect","fruit","spark","fruit","insect","spark"})[math.floor(random(1,7))] end
            if kind then pickup(x,z,kind) end
        end
    end
end
for _,r in A.rivers do
    for j=2,#r do
        local a,b=r[j-1],r[j]
        for k=1,4 do
            local x,z=a[1]+(b[1]-a[1])*k/4,a[2]+(b[2]-a[2])*k/4
            if free(x,z,1.6) and A.ground(x,z)< -3 then pickup(x,z,k%3==0 and "spark" or "krill") end
        end
    end
end
for i=1,9 do
    local r=94-6.5*i
    pickup(33, -207+r-2.7, i==4 and "fruit" or "spark",6+6*i+1.7)
end
for i=1,9 do pickup(120+i*5,231-i*5,i==9 and "crown" or "spark",9.6+i*2.7) end
for _,p in {{-276,92},{-276,32},{-304,62},{13,-201},{44,-189},{232,-100},{215,-66}} do
    local y=A.ground(p[1],p[2])
    pickup(p[1],p[2],y<0 and "krill" or "fruit",y<0 and -2 or A.support(p[1],p[2],65)+1.5)
end
for i=1,2 do
    local s=i==1 and {-15,182} or {216,-6}
    table.insert(A.lookouts,s)
end

local function beast(path,rank,x,z,drink)
    table.insert(A.beasts,{path=path,rank=rank,x=x,z=z,drink=drink})
end
beast(2,1,-144,109)
beast(1,1,130,27)
beast(3,1,-25,98)
beast(4,1,56,176)
beast(2,2,-15,182,1)
beast(2,2,216,-6,2)
for i=1,115 do
    local x,z=random(-337,337),random(-272,272)
    local y=A.ground(x,z)
    if free(x,z,5) and (y>2 or y< -4) then
        local path=y<0 and 3 or ({1,2,2,4,1})[i%5+1]
        local rank=math.floor(random(1,(z< -60 or abs(x)>250) and 6 or 4))
        beast(path,rank,x,z)
    end
end
for _,l in A.lakes do
    for j=1,7 do
        local x,z=l[1]+cos(j*.898)*l[3]*.53,l[2]+sin(j*.898)*l[3]*.53
        if A.ground(x,z)< -4 and free(x,z,2) then beast(3,j%4+1,x,z) end
    end
end
for _,t in A.trails do
    for j,p in t.gates do
        p.x,p.z,p.y=p[1],p[2],p[3] or math.max(A.ground(p[1],p[2]),0)+2.5
        p.name=t.name.." "..j.."/"..#t.gates
    end
end
-- Floating islands have a stepped underside and a solid crystal spire.
-- Register them last so they do not change the seeded ground layout.
A.islands={{-160,80,-260,13},{-150,71,115,16},{296,83,112,13},{176,93,-290,15},{-351,118,38,18},{40,105,294,17},{320,65,-153,14}}
for i,site in A.islands do
    local x,y,z,r=table.unpack(site)
    for j=1,5 do
        local d=r*(2.05-j*.341)
        box("island",x,y-(j-.5)*r*.24,z,d,.25*r,d,.28*i+j*.16,
            ({"476C70","68557A","605379","4D5070","454C6F"})[j],"Islands")
    end
    box("moss",x,y,z,1.75*r,1.25,1.75*r,.28*i+.16,"5EA178","Islands")
    for s=-1,1,2 do
        local height=s==1 and 8 or 13
        box("spire",x+s*r*.25,y+height*.5,z+s*r*.19,height*.26,height,height*.26,.55,
            s==1 and "A7FCF7" or "60E7E8","Islands")
    end
end
for s=-1,1,2 do
    for j=1,5 do
        local h=6+(j*7)%6
        box("spire",-276+s*37.8,6+h*.5,14+j*16,h*.27,h,h*.27,.31*j,
            j%2==0 and "FE7747" or "FFBB5C","Cavern")
    end
end
return A
