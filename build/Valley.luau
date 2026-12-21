local G=require("./Geometry")
local A=require("../src/Atlas")
local R=require("../src/Rules")
local v,cf,rot,Color=G.v,G.cf,G.rot,G.col
local make,part,disc,cone,line,tri=G.make,G.part,G.disc,G.cone,G.segment,G.tri
local sin,cos,pi,abs=math.sin,math.cos,math.pi,math.abs
local function polar(a,r,h) return v(r*cos(a),h or 0,r*sin(a)) end
local function rand(a,b) return a+(b-a)*math.random() end
local function pick(t) return t[math.random(1,#t)] end
local function lamp(parent,hue,radius,power)
    local p=make("PointLight",parent,"Glow")
    p.Color=Color(hue)
    p.Range=radius
    p.Brightness=power
    return p
end
return function(ws,light)
    math.randomseed(13745)
    local folders={}
    for _,key in {"ValleyFloor","Grove","Horizon","Meadows","Lagoon","Rocks","Cavern","Mountain","Bridges","Temple","Steps","SunkenLogs","Lights","Islands","Thickets","Lilies"} do
        folders[key]=make("Folder",ws,key)
    end
    local ground,details,reef,sky,fx=folders.ValleyFloor,folders.Meadows,folders.Lagoon,folders.Horizon,folders.Lights
    local cam=make("Camera",ws,"Camera")
    cam.CFrame=G.C.lookAt(v(-51,103,229),v(-120,12,46))
    cam.Focus=cf(-120,12,46)
    cam.FieldOfView=58
    ws.CurrentCamera=cam
    light.Technology=G.E.Technology.ShadowMap
    light.ClockTime=15.45
    light.ExposureCompensation=-.12
    light.Brightness=2.16
    light.Ambient=Color("887997")
    light.OutdoorAmbient=Color("91ACC5")
    light.ColorShift_Top=Color("FFE4C2")
    light.EnvironmentDiffuseScale=.4
    light.EnvironmentSpecularScale=.37
    light.GlobalShadows=true
    light.ShadowSoftness=.31
    light.GeographicLatitude=31
    local bloom=make("BloomEffect",light,"Pulse")
    bloom.Intensity=.32
    bloom.Size=33
    bloom.Threshold=1.14
    local mist=make("Atmosphere",light,"Mist")
    mist.Density=.345
    mist.Offset=.063
    mist.Color=Color("D0E1FA")
    mist.Decay=Color("D1ADD0")
    mist.Glare=.11
    mist.Haze=1.68
    local tint=make("ColorCorrectionEffect",light,"Sky")
    tint.Saturation=.07
    tint.Contrast=.054
    tint.TintColor=Color("FFF9F2")
    local sun=make("SunRaysEffect",light,"Sun")
    sun.Intensity=.062
    sun.Spread=.81

    local function rockCrystal(parent,p,size,c)
        local q=cf(p)*rot(rand(-.32,.32),rand(0,pi),rand(-.26,.26))
        local w=size*.26
        local o=part(parent,q*cf(0,size*.45,0),v(w,size*.8,w),c,nil,"Neon")
        part(parent,q*cf(0,size*.84,0)*rot(0,0,pi/4),v(.72*w,.72*w,.76*w),c,nil,"Neon")
        part(parent,q*cf(-w*.27,size*.48,w*.511),v(w*.17,size*.57,.053),"E4FDFF",nil,"Neon")
        return o
    end
    local function ribbon(p,q,col,w)
        local beam=line(fx,p,q,w*.16,w,col,"Neon")
        beam.CanQuery=false
        beam.CastShadow=false
        return beam
    end
    local function ring(p,r,c,width,n)
        n=n or 24
        for k=1,n do ribbon(p+polar((k-1)*2*pi/n,r),p+polar(k*2*pi/n,r),c,width) end
    end
    local function gem(p,w,c)
        local g=part(fx,cf(p)*rot(.70,.33,.78),v(w,w,w),c,nil,"Neon","Gem")
        g.CanQuery=false
        return g
    end
    local function biome(x,z,y)
        if y< -29 then return pick({"162A51","1D375E","272F67"}) end
        if y< -7 then return pick({"235D80","286586","296686","2C7390"}) end
        if y< -2.7 then return pick({"3F9DA6","439A9C","459EA0"}) end
        if y<2.6 then return pick({"E9CD87","F8DBA1","F1D792"}) end
        if z< -335 then return pick({"BCDAE2","D3E5EC","BFD2E7"}) end
        if x>364 then return pick({"BF8056","D4935D","C97350","B97C53"}) end
        if z>321 or x< -400 then return pick({"508E68","458969","628E55","549867"}) end
        if y>13 then return pick({"6C8095","798691","657F94"}) end
        if z< -160 or (z< -90 and abs(x-33)<108) then return pick({"99B2B5","B9D1CE","AEC7C8"}) end
        if x< -188 then return pick({"BAA65B","BCAD65","B7A35F","AD9E59"}) end
        if x>140 then return pick({"409F76","469A72","4A9E79","479B6F"}) end
        if z>178 then return pick({"91BA59","99C160","8DB85A"}) end
        return pick({"76BB6C","70B967","77B86C","74BA67"})
    end
    local function surface(p,q,s)
        local c=(p+q+s)/3
        tri(ground,p,q,s,biome(c.X,c.Z,c.Y),nil,.094)
        if math.min(p.Y,q.Y,s.Y)>=0 or math.max(p.Y,q.Y,s.Y)<0 then return end
        local edges={}
        local function cut(a,b)
            if (a.Y<0)~=(b.Y<0) then table.insert(edges,a:Lerp(b,-a.Y/(b.Y-a.Y))) end
        end
        cut(p,q) cut(q,s) cut(s,p)
        if #edges==2 and (edges[1]-edges[2]).Magnitude>1 then
            local lift=v(0,.074,0)
            local foam=ribbon(edges[1]+lift,edges[2]+lift,"B3F2DB",.39)
            foam.Transparency=.17
        end
    end
    for u=1,#A.xs-1 do
        for w=1,#A.zs-1 do
            local x,z=A.xs[u],A.zs[w]
            local i,j=A.xs[u+1],A.zs[w+1]
            local a,b,c,d=v(x,A.grid[x][z],z),v(i,A.grid[i][z],z),v(x,A.grid[x][j],j),v(i,A.grid[i][j],j)
            surface(a,b,c)
            surface(c,b,d)
        end
    end
    local sea=part(reef,v(0,-.11,0),v(A.X*2,.22,A.Z*2),"25B3C5",nil,"SmoothPlastic","Water")
    sea.CastShadow=false
    sea.CanQuery=false
    sea.Transparency=.29
    local function isNearBridge(x,z)
        for _,b in A.bridges do
            if A.distance(x,z,b[1],b[2])<40 then return true end
        end
        return false
    end
    for i=1,1000 do
        local x,z=rand(-A.X+24,A.X-24),rand(-A.Z+24,A.Z-24)
        local y=A.ground(x,z)
        if y< -2 then
            if i%2==1 then
                local p=part(reef,cf(x,.06,z)*rot(0,.17,0),v(rand(1,7),.045,rand(.12,.36)),"9EF1EF")
                p.Transparency=.36 p.CanQuery=false p.CastShadow=false
            end
            if y< -5 and i%5==0 then
                local color=pick({"F18172","975BC6","69CEBB","FFBE6A"})
                for s=-1,1 do
                    local a=v(x+s*.47,y,z)
                    local b=a+v(s*.6,rand(1.1,2.54),.07)
                    line(reef,a,b,.4,.46,color)
                    line(reef,b,b+v(.14,.79,.09),.34,.36,color)
                end
            elseif y> -4 and i%3==0 and not isNearBridge(x,z) then
                disc(reef,v(x,.046,z),1.26,.095,"488D64")
                part(reef,cf(x,.35,z)*rot(.12,.26,.44),v(.51,.69,.51),"FFBACA")
            end
        elseif y>2 and y<10 and (abs(x-33)>100 or z> -110) then
            local p=cf(x,y+.08,z)*rot(0,rand(0,6.28),0)
            local wetland=x>150
            local c=wetland and "286E5A" or (x< -175 and "C38845" or "559B52")
            for t=-1,1 do
                local blade=part(details,p*cf(t*.41,.29,0)*rot(0,0,-t*.53),v(.29,rand(.7,1.32),.21),c)
                blade.CastShadow=false
            end
            if i%4==0 then
                local tone=pick({"F2AF68","FFF0AA","FFBCBC","C991F5","FFFCEF"})
                for t=-1,1 do
                    local o=part(details,p*cf(t*.56,.7+rand(-.17,.25),t*.14)*rot(.1,.3,.39),v(.42,.46,.36),tone)
                    o.CastShadow=false
                end
            end
        end
    end

    -- Every structural part below has the same dimensions and yaw as its
    -- simulation box, including roots, beams, walls and submerged logs.
    for i,o in A.objects do
        local t=cf(o.x,o.y,o.z)*rot(0,o.angle,0)
        local f=folders[o.group]
        if o.kind=="lily" then
            local pad=disc(f,v(o.x,o.y,o.z),o.radius,o.h,o.color,nil,o.kind)
            pad.CanCollide=true
            for k=1,5 do
                local a=k*1.257
                local stem=v(o.x,.27,o.z)+polar(a,o.radius*.46)
                part(f,cf(stem)*rot(0,-a,0),v(o.radius*.83,.06,.095),"91CC68")
                local petal=v(o.x+o.radius*.58,.49,o.z)+polar(a,.5)
                part(f,cf(petal)*rot(0,-a,.44),v(1.04,.43,.69),k%2==1 and "FF8CC8" or "FFE0DF")
            end
            part(f,v(o.x+o.radius*.58,.64,o.z),v(.54,.53,.55),"FFCD53","Ball","Neon")
            continue
        end
        local cube=part(f,t,v(o.w,o.h,o.d),o.color,nil,"SmoothPlastic",o.kind)
        cube.CanCollide=true
        if o.kind=="spire" then
            cube.Material=G.E.Material.Neon
            part(f,t*cf(0,o.h*.5,0)*rot(0,0,pi/4),v(.72*o.w,.72*o.w,.76*o.w),o.color,nil,"Neon")
            part(f,t*cf(-o.w*.27,o.h*.05,o.w*.511),v(o.w*.17,o.h*.66,.053),"FFF3E2",nil,"Neon")
            if o.group=="Cavern" then lamp(cube,"FF8844",24,1.27) end
        elseif o.kind=="crown" or o.kind=="pine" or o.kind=="blossom" then
            local c=o.kind=="blossom" and "FFB886" or (o.kind=="pine" and "6BAC91" or (o.x< -150 and "FFB45C" or "8AD15F"))
            part(f,t*cf(0,o.h*.46,0)*rot(0,.17,0),v(o.w*.89,o.h*.28,o.d*.87),c)
            if o.kind=="pine" and o.z< -157 then
                part(f,t*cf(0,o.h*.51,0),v(o.w*1.02,.5,o.d*1.02),"D7EAFC")
            end
            if o.kind=="blossom" then
                local pos=v(o.x,o.y,o.z)
                local foot=v(-183,21,78)
                line(f,foot,pos,2.65,2.56,"714253")
                local b=pos-v(0,rand(14,19),0)
                ribbon(pos,b,"FFBF66",.14)
                gem(b,1.36,"FFCA68")
                for j=1,4 do
                    local mot=gem(b+polar(j*2.4,rand(1,6),rand(-2,5)),rand(.19,.38),"FFE891")
                    mot.Name="Pollen"
                end
            end
        elseif o.kind=="tier" then
            local col=o.top>32 and "DEEFFB" or "94B7C7"
            part(f,t*cf(0,o.h/2-.36,0),v(o.w+.28,.86,o.d+.28),col)
            for s=-1,1,2 do
                part(f,t*cf(s*(o.w/2-1.7),o.h/2-1.7,0),v(3.7,2.36,o.d+.12),"879BAD")
            end
        elseif o.kind=="rock" or o.kind=="step" then
            local c=o.group=="Cavern" and "958080" or (o.z< -154 and "E5F5FD" or (o.x< -150 and "DEAC60" or "71AA64"))
            part(f,t*cf(0,o.h*.5,0),v(o.w*.96,.21,o.d*.97),c)
        elseif o.kind=="log" then
            for _,s in {-1,1} do
                part(f,t*cf((o.w*.5+.06)*s,0,0),v(.13,o.h*.79,o.d*.79),o.y<0 and "81A8A1" or "D79B61")
                part(f,t*cf((o.w*.5+.14)*s,0,0),v(.06,o.h*.38,o.d*.38),"83583E")
            end
            local algae=o.y<0 and "318477" or "779A50"
            for j=1,4 do
                part(f,t*cf(rand(-o.w*.42,o.w*.42),o.h*.52,0)*rot(0,.2,.22),v(rand(1,2.3),.49,1.6),algae)
            end
        elseif o.kind=="bush" then
            part(f,t*cf(0,1.35,0)*rot(.1,.45,0),v(4.1,1.5,4.5),"59994B")
        elseif o.kind=="post" and i%2==0 then
            local p=v(o.x,o.top+.48,o.z)
            gem(p,.67,"FFDE96")
        elseif o.kind=="pillar" then
            for n=1,3 do
                part(f,t*cf(0,n*3-6,0),v(4.12,.27,4.12),"51FAE9",nil,"Neon")
            end
        end
    end
    -- Only the soft marked thickets can be entered. Ordinary cover remains solid.
    for i,b in A.shrubs do
        local model=make("Model",folders.Thickets,"Thicket"..i)
        local tones=({"326D4C","397956","2B7859"})
        for j=1,7 do
            local a=j*2.4
            local p=v(b.x,b.y+1.34,b.z)+polar(a,j==7 and 0 or b.r*.61,.58*math.sin(a))
            local leaf=part(model,cf(p)*rot(.18,a,.2),v(b.r*.98,j==7 and 5.9 or 4.45,b.r*.86),
                j%3==0 and "57A568" or tones[b.style],nil,"SmoothPlastic","Leaves")
            leaf.CanQuery=false
        end
        for s=-1,1,2 do
            local q=part(model,cf(b.x+s*.67,b.y+4.5,b.z)*rot(0,0,.76*s),v(.65,1.61,.48),"BCFF78",nil,"Neon","Bud")
            q.CanQuery=false
        end
    end
    for _,o in ground:GetChildren() do o.CanCollide=true end

    -- Monumental carved face above the gate of the ember cavern.
    local cave=folders.Cavern
    for _,s in {-1,1} do
        local x=-276+s*12
        part(cave,cf(x,32,113)*rot(0,0,s*.22),v(19,7.7,4),"392F48")
        local eye=part(cave,cf(x,31,115.2)*rot(0,0,s*.23),v(11,1.54,.7),"FF932B",nil,"Neon")
        lamp(eye,"FF843D",17,.72)
        line(cave,v(x+s*12,32,104),v(x+s*22,54,100),5,4,"F9C285")
        line(cave,v(x+s*22,54,100),v(x+s*19,63,98),3,3,"FFDE93")
        for j=1,4 do
            local p=v(-276+s*(10-j*1.7),25,111)
            cone(cave,p,1.4,-(j%2==1 and 3.5 or 2.2),{"FFF3C7","D49E77"},4)
        end
        for j=1,5 do
            local p=v(-276+s*37.8,6.7,14+j*16)
            cone(cave,p+v(-2*s,24,0),2.2,-rand(4,10),{"75566C","66485E"},4)
        end
        for j=1,5 do
            local p=v(-276+s*rand(23,49),5,rand(110,114))
            rockCrystal(cave,p,rand(4,12),"EF6654")
        end
    end
    local summit=folders.Mountain
    for k=1,9 do
        local z=-207+94-6.5*k-2.9
        for _,s in {-1,1} do
            local p=v(33+s*8,6+k*6+.18,z)
            ribbon(p+v(-1,0,1),p+v(0,0,-1),"60FFFF",.48)
            ribbon(p+v(1,0,1),p+v(0,0,-1),"60FFFF",.48)
        end
    end
    for i=1,3 do
        local site=A.guardians[i]
        local y=i==3 and -12.84 or site.y+.21
        local p=v(site.x,y,site.z)
        local hue=site.color
        disc(i==1 and cave or (i==2 and summit or reef),p,24,.16,({"463947","6689A2","294975"})[i])
        ring(p+v(0,.14,0),23,hue,.53,32)
        ring(p+v(0,.14,0),11,hue,.28,20)
        ring(p+v(0,.14,0),8,hue,.45,6)
        for j=1,8 do
            local point=p+polar(j*pi/4,17,.22)
            local a=polar(j*pi/4,2.6)
            local b=polar(j*pi/4+pi*.5,1.35)
            for _,s in {-1,1} do
                ribbon(point+a,point+b*s,hue,.48)
                ribbon(point-a,point+b*s,hue,.48)
            end
        end
    end
    -- An arch of snowy peaks, amber shards and falling water frames the basin.
    for k=1,52 do
        local t=k*2*pi/52
        local dir=polar(t,1)
        local d=math.min((A.X+94)/math.max(abs(dir.X),.001),(A.Z+94)/math.max(abs(dir.Z),.001))
        local p=dir*d-v(0,24,0)
        local h=rand(88,179)*(p.Z<0 and 1.22 or .83)
        local radius=rand(49,93)
        local tip=polar(t+.9,12)
        local colors=p.X< -150 and {"725F84","765273","B77068","9D6783"} or {"354F6C","567396","6C85A1","4C6689"}
        cone(sky,p,radius,h,colors,5,nil,t,tip)
        if p.Z< -48 or h>140 then
            cone(sky,p+v(0,h*.68,0)+tip*.68,radius*.328,h*.332,{"D9EAFE","FFFEF3","B4C8E2"},5,nil,t,tip*.32)
        end
    end
    for k,xyz in A.islands do
        local p=v(xyz[1],xyz[2],xyz[3])
        local d=xyz[4]
        for j=1,4 do
            local q=p+polar(j*1.71,d*.87,-d-rand(0,9))
            part(sky,cf(q)*rot(.73,.22,.54),v(3,3.7,3),"6C6995")
        end
        if k==3 or k==4 then
            local portion=k==3 and v(272,0,108) or v(190,0,-295)
            for j=-2,2 do
                local a=p+v(j*1.81,0,0)
                local b=portion+v(j*1.86,-1,0)
                local strip=line(fx,a,b,2.07,2.08,j%2==0 and "6CE4EF" or "3DBCD7","SmoothPlastic")
                strip.Transparency=.25
                strip.CastShadow=false
                strip.CanQuery=false
            end
            for j=1,17 do
                local q=portion+polar(j*2.4,rand(1,7),.26)
                local foam=part(fx,q,v(2,1.38,2),"D3F9FF","Ball")
                foam.CanQuery=false
            end
        end
    end
    for id,p in A.starts do
        local x,z=p[1],p[2]
        local y=A.ground(x,z)+.17
        local center=v(x,y,z)
        disc(details,center,5.3,.19,"516868")
        ring(center+v(0,.16,0),4.6,R.paths[id].color,.32,16)
        for _,s in {-1,1} do
            local start=center+v(s*4.9,.14,2.7)
            gem(start,1.24,R.paths[id].color)
        end
    end
    -- Landmark beacons sit high above the route and remain visible at dusk.
    for i,p in A.marks do
        local y=p.depth or (i==1 and 50 or (p.wet and -2 or A.support(p.x,p.z,75)+4))
        if p.bridge then y=11 end
        local pos=v(p.x,y,p.z)
        local core=gem(pos,1.83,p.hue)
        core.Name="Landmark"..i
        lamp(core,p.hue,11,.52)
        ring(pos-v(0,1.69,0),2.48,p.hue,.21,12)
        for _,s in {-1,1} do
            local t=pos+v(s*2.75,0,0)
            ribbon(t+v(0,1,0),t+v(-s*.98,-.4,0),p.hue,.36)
        end
    end
end
