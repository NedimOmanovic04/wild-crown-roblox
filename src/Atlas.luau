-- Shared geometry for the build, simulation, camera and world map.
-- Waterlines intersect the terrain triangles at y = 0.
local A={X=960,Z=800,step=16,outer=48,shrubs={},pads={},objects={},cells={},cover={},items={},beasts={},lookouts={}}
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
A.regions={
    {name="Easy",min=1,max=2,x=0,z=113,w=480,h=336,color="9BE28B"},
    {name="Hard",min=3,max=5,x=0,z=0,w=1248,h=1056,color="FFBF66"},
    {name="Extreme",min=6,max=8,x=0,z=0,w=1920,h=1600,color="FF806B"},
}
function A.difficulty(x,z)
    for i,g in A.regions do
        if abs(x-g.x)<=g.w*.5 and abs(z-g.z)<=g.h*.5 then return i end
    end
    return 3
end
A.lakes={{-24,94,86},{216,-86,78},{-234,-162,60},
    {-570,443,135},{640,386,145},{-664,-341,156},{571,-452,158},
    {21,596,118},{-127,-577,102},{794,-36,97}}
A.rivers={
    {{190,-302},{190,-217},{220,-132},{216,-86},{155,-15},{78,-15},{10,64},{-24,94}},
    {{-254,-282},{-234,-162},{-138,-92},{-138,-19},{-43,54},{-24,94}},
    {{-24,94},{-46,195},{-154,238},{-257,238},{-345,281}},
    {{216,-86},{270,1},{272,114},{237,224},{250,305}},
}
-- Wider outer riverbeds keep the major lakes connected through the highlands.
table.insert(A.rivers,{{-345,281},{-449,362},{-570,443},{-716,453},{-829,570},{-896,715}})
table.insert(A.rivers,{{-570,443},{-359,573},{21,596},{256,466},{250,305}})
table.insert(A.rivers,{{256,466},{494,465},{640,386},{782,265},{794,-36},{664,-229},{571,-452}})
table.insert(A.rivers,{{190,-302},{183,-474},{395,-474},{571,-452},{721,-574},{854,-660}})
table.insert(A.rivers,{{183,-474},{-127,-577},{-312,-498},{-424,-344},{-664,-341},{-851,-216}})
table.insert(A.rivers,{{-254,-282},{-271,-400},{-312,-498}})
table.insert(A.rivers,{{-570,443},{-541,194},{-541,-105},{-664,-341}})
function A.width(i) return i==3 and 20 or (i<=4 and 23 or 48) end
local function lineDistance(x,z,p,q)
    local a,b=q[1]-p[1],q[2]-p[2]
    local s=clamp(((x-p[1])*a+(z-p[2])*b)/(a*a+b*b),0,1)
    return distance(x,z,p[1]+s*a,p[2]+s*b)
end
local function shape(x,z)
    local shore=1000
    for _,circle in A.lakes do shore=min(shore,distance(x,z,circle[1],circle[2])-circle[3]) end
    for i,r in A.rivers do
        for j=2,#r do shore=min(shore,lineDistance(x,z,r[j-1],r[j])-A.width(i)) end
    end
    local noise=1.5*sin(x*.034+sin(z*.027))+1.27*cos(z*.033)+.73*sin(x*.053+z*.042)
    local outer=clamp(max(abs(x)-340,abs(z)-300)/136,0,1)
    local y=clamp(shore*.48,-13-outer*43,5.8)+noise*clamp((shore-10)/24,0,1)
    if outer>0 and shore>20 then
        y+=outer*clamp((shore-20)/85,0,1)*(10+8*cos(x*.021)+6*sin(z*.024)+4*sin(x*.044-z*.025))
    end
    if distance(x,z,-276,61)<82 or distance(x,z,33,-207)<85 then y=6 end
    local ridge=math.max(0,max(abs(x)-A.X+58,abs(z)-A.Z+58))
    if shore>14 then y+=ridge*.87*clamp((shore-14)/28,0,1) end
    return y
end
-- Keep the 16-stud grid for the original valley. Beyond it use 48-stud
-- spacing on each extended axis. The renderer shares these exact triangles.
local function axis(inner,outer)
    local points={}
    for n=-outer,-inner-1,A.outer do table.insert(points,n) end
    for n=-inner,inner,A.step do table.insert(points,n) end
    for n=inner+A.outer,outer,A.outer do table.insert(points,n) end
    return points
end
A.xs,A.zs=axis(384,A.X),axis(320,A.Z)
local grid={}
for _,x in A.xs do
    grid[x]={}
    for _,z in A.zs do grid[x][z]=shape(x,z) end
end
A.grid=grid
local function segment(n,inner)
    local s=abs(n)<inner and A.step or A.outer
    if n>=inner then return inner+floor((n-inner)/s)*s,s end
    if n< -inner then return -inner+floor((n+inner)/s)*s,s end
    return floor(n/A.step)*A.step,A.step
end
function A.ground(x,z)
    x,z=clamp(x,-A.X,A.X-.001),clamp(z,-A.Z,A.Z-.001)
    local i,w=segment(x,384)
    local j,h=segment(z,320)
    local dx,dz=(x-i)/w,(z-j)/h
    local a,b,c,d=grid[i][j],grid[i+w][j],grid[i][j+h],grid[i+w][j+h]
    if dx+dz<=1 then return a+(b-a)*dx+(c-a)*dz end
    return d+(c-d)*(1-dx)+(b-d)*(1-dz)
end
function A.zone(x,z)
    if A.ground(x,z)< -25 then return "Midnight Trench" end
    if x< -380 then return z< -130 and "Glacier Basin" or (z<300 and "Thornwood" or "Lotus Marsh") end
    if x>380 then return z< -220 and "Obsidian Lake" or (z<210 and "Lion's Reach" or "Sunstone Basin") end
    if z< -326 then return "Northern Wilds" end
    if z>316 then return "Whispering Delta" end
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
    if o.radius then return (x-o.x)^2+(z-o.z)^2<(o.radius+pad)^2 end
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
for index,l in A.lakes do
    if index>3 then break end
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
        -- Solid ornamental shrubs are scenery. Marked thickets below are enterable.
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
for index,r in A.rivers do
    if index>4 then break end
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
    local region=A.regions[A.difficulty(x,z)]
    rank=clamp(rank,region.min,region.max)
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
-- Wetlands spawn is added after the original seeded routes so old paths
-- stay reproducible. The first pond has real landing pads.
A.starts[5]={6,209}
for j=1,4 do pickup(6,209-10*j,j==2 and "insect" or "spark",max(.65,A.ground(6,209-10*j)+1.2)) end
table.insert(A.trails,{name="Lotus Trail",spirit="Moss",color="85F7BA",gates={
    {6,160,1.65},{23,141,1.65},{44,119,1.65},{61,91,2},{86,77},{106,53}}})
for _,m in {
    {name="Lotus Marsh",x=-570,z=443,wet=true,hue="90FFC7",depth=-28},
    {name="Sunstone",x=640,z=386,wet=true,hue="FFD367",depth=-33},
    {name="Glacier Eye",x=-664,z=-341,wet=true,hue="8AF0FF",depth=-32},
    {name="Obsidian Heart",x=571,z=-452,wet=true,hue="EC83F7",depth=-35},
    {name="Lion's Gate",x=720,z=42,hue="FFBE54"},
    {name="Moon Shrine",x=-707,z=245,hue="C1ABFF"},
    {name="North Spire",x=18,z=-693,hue="88F5F9"},
} do table.insert(A.marks,m) end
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
-- Marsh lilies are broad, walkable platforms. Frogs can leap through
-- them from below and land on top. Fish can swim underneath.
local function lily(x,z,r)
    if A.ground(x,z)>-1.1 then return end
    local o=box("lily",x,.085,z,r*2,.31,r*2,0,"529F55","Lilies")
    o.radius=r
    table.insert(A.pads,o)
end
for _,p in {{6,160},{23,141},{44,119},{-46,117},{-58,125}} do lily(p[1],p[2],4.6) end
for i=4,#A.lakes do
    local l=A.lakes[i]
    for j=1,14 do
        local a=j*.45
        local x,z=l[1]+cos(a)*l[3]*.72,l[2]+sin(a)*l[3]*.72
        if free(x,z,7) then
            if j%3==0 then
                log(x,z,-6,a,true,25)
            elseif i==4 or i==5 or i==8 then lily(x,z,random(3.7,7.8)) end
        end
    end
end
local function thicket(x,z,rad)
    local y=A.ground(x,z)
    if y<2 then return end
    table.insert(A.shrubs,{x=x,z=z,y=y,r=rad,style=1+#A.shrubs%3})
end
for _,p in {{-137,122},{-156,147},{132,57},{43,192},{-7,193},{17,188},{-274,142}} do
    thicket(p[1],p[2],6.5)
end
-- Paired monoliths form entrances to each new land landmark.
for i=14,16 do
    local m=A.marks[i]
    for _,s in {-1,1} do
        local x=m.x+s*12
        local y=A.ground(x,m.z)
        box("pillar",x,y+9,m.z,6,20,6,.16*s,"4A435D","Temple")
        box("spire",x,y+23,m.z,3,8,3,.57,m.hue,"Temple")
    end
end
for i=1,1900 do
    local x,z=random(-922,922),random(-763,763)
    local inner=abs(x)<355 and abs(z)<293
    local y=A.ground(x,z)
    if y<2 or (inner and i%6~=1) or not free(x,z,9) then continue end
    if i%6==1 or i%6==4 then
        thicket(x,z,random(5.6,8.9))
    elseif not inner then
        local frost=z< -320
        local dry=x>370
        local h=random(10,30)
        local a=random(0,3.14)
        if i%5==2 then
            box("rock",x,y+h*.1-2,z,h*.61,h*.6,h*.69,a,dry and "B26145" or "63708C","Rocks")
        elseif i%8==7 then
            box("spire",x,y+h*.26-1,z,3,h*.59,3,a,frost and "76DDEE" or "E990FF","Rocks")
        else
            box("trunk",x,y+h*.4-2,z,3.6,h*.8+6,3.6,a,dry and "724030" or "624451","Grove")
            local hue=frost and "467886" or (dry and (i%2==1 and "B24C41" or "FFA444") or (i%2==1 and "37795D" or "60933F"))
            box(frost and "pine" or "crown",x,y+h*.88,z,h*.77,h*.42,h*.77,a,hue,"Grove")
        end
    end
end
for i=-22,22 do
    for j=-18,18 do
        local x,z=i*41+random(-12,12),j*41+random(-12,12)
        if abs(x)<350 and abs(z)<292 then continue end
        if not free(x,z,3) then continue end
        local floorY=A.ground(x,z)
        local wet=floorY< -2
        if not wet and floorY<1 then continue end
        local band=A.regions[A.difficulty(x,z)]
        if (i+2*j)%4==0 then
            local path=wet and (j%4==1 and 5 or 3) or ({1,2,1,4,5})[math.floor(random(1,6))]
            beast(path,math.floor(random(band.min,band.max+1)),x,z)
        end
        local kind=wet and "krill" or ({"insect","spark","fruit","insect"})[(i+j)%4+1]
        if (2*i+j)%6==0 then kind="rune" end
        pickup(x,z,kind,wet and (kind=="rune" and floorY*.67 or -2.5) or floorY+1.66)
    end
end
for i=4,#A.lakes do
    local l=A.lakes[i]
    for j=1,14 do
        local t=j*.449
        local x,z=l[1]+cos(t)*l[3]*.44,l[2]+sin(t)*l[3]*.44
        local y=A.ground(x,z)
        if y< -10 then
            if j%2==0 then beast(3,math.floor(random(4,9)),x,z) end
            pickup(x,z,j%2==1 and "krill" or "rune",y*.7)
        end
    end
end
-- Guarantee a resident of every species in appropriate terrain.
for k=1,5 do
    for n=1,8 do
        local r=n<=2 and 1 or (n<=5 and 2 or 3)
        for _=1,500 do
            local x,z=random(-923,923),random(-766,766)
            if A.difficulty(x,z)~=r or not free(x,z,4) then continue end
            local y=A.ground(x,z)
            if (k==3 and y< -5) or (k~=3 and y>3) then
                beast(k,n,x,z)
                break
            end
        end
    end
end
-- Reserve a walkable center even when a later seeded tree grew on the site.
for i=#A.shrubs,1,-1 do
    local c=A.shrubs[i]
    for _,o in A.near(c.x,c.z) do
        if o.low<c.y+4 and o.top>c.y and A.inside(o,c.x,c.z,3) then
            table.remove(A.shrubs,i)
            break
        end
    end
end
-- Roll the rare spawns after all other geometry so the old routes stay fixed.
-- Separate drops in each band and leave some on the lake beds for swimmers.
local treasures={}
local function treasure(band,kind,wet,deep)
    local region=A.regions[band]
    for _=1,3000 do
        local x=region.x+random(-region.w*.5+25,region.w*.5-25)
        local z=region.z+random(-region.h*.5+25,region.h*.5-25)
        if A.difficulty(x,z)~=band then continue end
        local floor=A.ground(x,z)
        if wet and floor>(deep and -25 or -5) or not wet and floor<2 then continue end
        if not free(x,z,3) then continue end
        local distant=true
        for _,s in treasures do
            if distance(s.x,s.z,x,z)<39 then distant=false break end
        end
        if not distant then continue end
        pickup(x,z,kind,wet and (deep and floor*.67 or -2.4) or floor+1.65)
        table.insert(treasures,A.items[#A.items])
        return
    end
    error("Missing reward site in "..region.name)
end
for band,total in {6,20,34} do
    for i=1,total do treasure(band,"token",i%3==0,band==3 and i%6==0) end
    for i=1,(band==3 and 2 or 1) do
        for j,key in {"regen","wisdom","fury"} do
            local wet=(j+band+i)%3==0
            treasure(band,key,wet,wet and band==3 and i==2)
        end
    end
end
return A
