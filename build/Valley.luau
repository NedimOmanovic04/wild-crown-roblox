local G=require("./Geometry")
local R=require("../src/Rules")
local v,cf,rot,Color=G.v,G.cf,G.rot,G.col
local make,part,disc,cone,line,tri=G.make,G.part,G.disc,G.cone,G.segment,G.tri
local sin,cos,pi=math.sin,math.cos,math.pi
local function polar(a,r,h) return v(r*cos(a),h or 0,r*sin(a)) end
local lake=v(R.lakeX,0,R.lakeZ)
local function rand(a,b) return a+(b-a)*math.random() end
local function pick(t) return t[math.random(1,#t)] end
local function land(p,gap) return (p-lake).Magnitude>R.lakeRadius+gap and p.Magnitude<149 end

return function(ws,light)
    math.randomseed(42873)
    local terrain=make("Folder",ws,"Dolina")
    local plants=make("Folder",ws,"Gaj")
    local skyline=make("Folder",ws,"Planine")
    local details=make("Folder",ws,"Cvijece")
    local reef=make("Folder",ws,"Laguna")
    local glow=make("Folder",ws,"Kristali")
    local cam=make("Camera",ws,"Camera")
    cam.CFrame=G.C.lookAt(v(79,62,135),v(-12,13,-5))
    cam.Focus=cf(-12,13,-5)
    cam.FieldOfView=56
    ws.CurrentCamera=cam
    light.Technology=G.E.Technology.ShadowMap
    light.ClockTime=15.65
    light.Brightness=2.05
    light.ExposureCompensation=-.16
    light.Ambient=Color("82779A")
    light.OutdoorAmbient=Color("8FA1BC")
    light.ColorShift_Top=Color("FFE7CA")
    light.EnvironmentDiffuseScale=0.42
    light.EnvironmentSpecularScale=0.38
    light.GlobalShadows=true
    light.ShadowSoftness=0.38
    light.GeographicLatitude=31
    local bloom=make("BloomEffect",light,"Sjaj")
    bloom.Intensity=.38
    bloom.Size=30
    bloom.Threshold=1.12
    local mist=make("Atmosphere",light,"Izmaglica")
    mist.Density=.29
    mist.Offset=.11
    mist.Color=Color("D5E9FF")
    mist.Decay=Color("CEA5CF")
    mist.Glare=.13
    mist.Haze=1.57
    local tint=make("ColorCorrectionEffect",light,"Jutro")
    tint.Saturation=.035
    tint.Contrast=.053
    tint.TintColor=Color("FFFAF5")
    local rays=make("SunRaysEffect",light)
    rays.Intensity=.063
    rays.Spread=.83

    -- The island and beach are triangulated around an actual opening in the ground.
    local function edge(a)
        local ray=polar(a,1)
        local b=lake:Dot(ray)
        return lake+ray*(-b+math.sqrt(b*b+169^2-lake:Dot(lake)))
    end
    local function coast(a) return lake+polar(a,R.lakeRadius+4.5+1.6*sin(a*5)+sin(3*a)) end
    local function quad(parent,a,b,c,d,color)
        tri(parent,a,b,c,color,nil,.14)
        tri(parent,a,c,d,color,nil,.14)
    end
    local n=36
    for k=1,n do
        local a,b=pi*2*(k-1)/n,pi*2*k/n
        local u,w=lake+polar(a,R.lakeRadius),lake+polar(b,R.lakeRadius)
        local x,y=coast(a),coast(b)
        quad(terrain,x,y,edge(b),edge(a),pick({"80C479","82C47A","7FC379","81C478"}))
        quad(terrain,u,w,y,x,pick({"F4CF90","F4D594","F2CD90"}))
        quad(reef,u,w,lake+polar(b,52,-9),lake+polar(a,52,-9),"589FA4")
        if k%3~=0 then
            local a1=lake+polar(a,50.5,-.22)
            local b1=lake+polar(a+0.118,50.5,-.22)
            line(reef,a1,b1,.18,.52,"C3FFF1","Neon").Transparency=.32
        end
    end
    local water=disc(reef,lake+v(0,-.36,0),51.4,.15,"32C0CE","SmoothPlastic","Voda")
    water.Transparency=.32
    water.CastShadow=false
    disc(reef,lake+v(0,-9.1,0),53,.5,"338EAC")
    for i=1,55 do
        local p=lake+polar(rand(0,pi*2),rand(2,48),-.255)
        local foam=part(reef,cf(p)*rot(0,.13,0),v(rand(1,5),.045,rand(.1,.31)),"B7FAFF")
        foam.Transparency=rand(.26,.66)
        foam.CastShadow=false
    end
    for i=1,35 do
        local p=lake+polar(rand(0,pi*2),rand(9,48),-8.78)
        local c=pick({"FD8E81","5FE4CD","B29FFF","FFCB70"})
        for j=-1,1 do
            local q=p+v(j*rand(.7,1.88),rand(1.22,3.46),j*.5)
            line(reef,p,q,.48,.48,c)
            line(reef,q,q+v(0,1.2,.08),.36,.37,c)
        end
        part(reef,p,v(3.6,1.4,2.9),"347185")
    end

    local function crystal(parent,p,h,tone)
        local base=cf(p)*rot(rand(-.28,.28),rand(0,pi),rand(-.31,.31))
        local w=h*.26
        local q=part(parent,base*cf(0,h*.48,0)*rot(0,pi/4,0),v(w,h*.70,w),tone,nil,"Neon")
        q.Transparency=.17
        part(parent,base*cf(0,h*.832,0)*rot(0,0,pi/4),v(w,w,w*.92),tone,nil,"Neon")
        part(parent,base*cf(-w*.33,h*.545,-w*.44),v(.084,h*.44,.082),"EDFFFF",nil,"Neon")
    end
    local function rock(parent,p,w,base)
        local r=rot(rand(-.23,.23),rand(0,pi),rand(-.21,.21))
        part(parent,cf(p)*r,v(w,w*.63,w*.87),base or "667A89")
        part(parent,cf(p)*r*cf(0,w*.31,0),v(w*.86,w*.13,w*.73),base and "79909D" or "85AD6A")
    end

    -- Silhouettes at the horizon and a few suspended islands.
    for i=1,30 do
        local theta=i*2*pi/30
        local p=polar(theta,rand(190,245),-14)
        local h=rand(64,142)
        local radius=rand(32,63)
        local tilt=polar(rand(0,2*pi),9)
        cone(skyline,p,radius,h,{"53688C","7286A4","5F6F92","7F8FA8"},5,nil,theta,tilt)
        if h>88 then
            cone(skyline,p+v(0,h*.68,0)+tilt*.68,radius*.33,h*.33,{"D4DBEA","FDF5E6","ACBFD8"},5,nil,theta,tilt*.32)
        end
        local o=polar(theta,168,-6)
        local angle=rot(0,-theta,rand(-.25,.25))
        local height=rand(20,44)
        part(skyline,cf(o)*angle,v(28,height,43),"596F79")
        part(skyline,cf(o)*angle*cf(0,height*.49,0),v(29,3.3,44),"539573")
    end

    local function pine(parent,p,h)
        local tint=pick({
            {"24705F","399575","358A6C","4BAC7C"},
            {"215F61","348B79","2C7C6E","3C9581"},
            {"497759","6B9D5E","5D9256","8EB951"},
        })
        part(parent,p+v(0,h*.31,0),v(h*.111,h*.62,h*.107),"79503F")
        cone(parent,p+v(0,h*.26,0),h*.32,h*.55,tint,5)
        cone(parent,p+v(0,h*.53,0),h*.25,h*.53,{tint[2],tint[3],tint[4]},5,nil,.35)
    end
    for k=1,6 do
        local p=polar(k*1.055,rand(148,184),rand(49,81))
        local size=rand(12,21)
        cone(skyline,p,size,-size*1.38,{"726388","554D77","9380A1"},6)
        disc(skyline,p,size,.92,"62AC87")
        pine(skyline,p+v(2,0,-3),16)
        pine(skyline,p+v(6,0,3),11)
        crystal(skyline,p+v(-5,0,1),11,"7CF7F6")
        for j=1,3 do
            local origin=p+polar(j*1.78,size*.69,-size)
            part(skyline,cf(origin)*rot(.18,.6,.5),v(3,4,3),"786D96")
        end
    end
    for k=1,29 do
        local pos=polar(2*pi*k/29,rand(147,153))
        pine(skyline,pos,rand(13,33))
        rock(skyline,pos+polar(rand(0,pi),8),rand(5,17))
    end
    -- Four glowing waystones, with a warm path running towards the sanctuary.
    for i,p in R.starts do
        local pos=v(p[1],i==3 and -8.8 or .1,p[2])
        local c=R.paths[i].color
        disc(i==3 and reef or terrain,pos,5.5,.24,"537579")
        disc(i==3 and reef or terrain,pos+v(0,.14,0),4.8,.16,c,"Neon")
        disc(i==3 and reef or terrain,pos+v(0,.24,0),4.5,.13,"90AB9B")
        for _,side in {-1,1} do
            crystal(glow,pos+v(side*5,0,2),i==3 and 7 or 3.8,c)
        end
    end
    for i=1,4 do
        if i==3 then continue end
        local pos=R.starts[i]
        local goal=v(-47,0,-21)
        local start=v(pos[1],0,pos[2])
        for j=1,15 do
            local t=j/17
            local p=start:Lerp(goal,t)+v(6*math.sin(t*2*pi),.085,.48*sin(j))
            if land(p,6) then
                disc(terrain,p,rand(2.48,4.17),.06+j*.002,"CDCB83")
                for _=1,2 do
                    part(terrain,cf(p+v(rand(-3,3),.05,rand(-2,2)))*rot(0,rand(0,pi),0),v(1.2,.09,.8),"E1D296")
                end
            end
        end
    end

    local function canopy(parent,p,w,c)
        local r=rot(rand(-.18,.18),rand(0,pi),rand(-.17,.17))
        G.chamfer(parent,cf(p)*r,v(w,w*.58,w*.94),c,.28)
    end
    for k,t in R.trees do
        local base=v(t[1],0,t[2])
        local parent=make("Model",plants,"Stablo"..k)
        local grand=k==1
        if not grand and k%3==0 then pine(parent,base,rand(16,21)) continue end
        local trunk=grand and "643D53" or "75513F"
        local h=grand and 26 or rand(10,15)
        local w=t[3]*1.34
        local top=base+v(-w*.19,h*.57,0)
        local leaves=grand and {"FE8F86","E85977","E8759E","FFB885","FD8497"} or pick({
            {"519B59","7EC254","99D55B"},{"328768","54B177","7DCC64"},
            {"E29842","F9C554","FFAA4E"},{"3D977E","4BA882","6DD49F"},
        })
        line(parent,base,top,w,w,trunk)
        for j=1,(grand and 9 or 4) do
            local theta=j*2.4
            local branch=base+polar(theta,h*rand(.28,.58),h*rand(.8,1.12))
            local joint=base+polar(theta,h*.27,h*.66)
            line(parent,top-v(0,j%3,0),joint,w*.49,w*.48,trunk)
            line(parent,joint,branch,w*.31,w*.36,trunk)
            canopy(parent,branch,h*.77,pick(leaves))
            canopy(parent,branch+polar(theta,h*.21,h*.15),h*.46,pick(leaves))
            line(parent,base+v(0,h*.21,0),base+polar(theta,w*1.06),w*.31,w*.34,trunk)
            if grand then
                local drop=branch-v(0,rand(7,14),0)
                line(parent,branch,drop,.08,.08,"FFCD78","Neon")
                part(parent,cf(drop)*rot(.54,.74,.71),v(1.4,1.4,1.4),"FFE895",nil,"Neon")
            end
        end
        canopy(parent,base+v(0,h*1.23,0),h*.84,leaves[2])
        if grand then
            for j=1,7 do
                local p=base+polar(j*pi*2/7,8.5)
                rock(parent,p,rand(2,5))
                crystal(parent,p,rand(3,7),"FFBC6B")
            end
        end
    end
    for i=1,68 do
        local p=polar(rand(0,2*pi),rand(36,146))
        if not land(p,5) then continue end
        local scale=rand(1.3,4.2)
        rock(details,p,scale)
        if i%3==0 then
            local tone=pick({"7CF2FF","CEA0FF","98F7D5"})
            for j=1,3 do crystal(glow,p+polar(j*2,1.25),rand(1.6,4.9),tone) end
        else
            part(details,cf(p+v(1.7,.6,.68))*rot(.2,.4,.22),v(2,2.3,2.43),"4FAD69")
        end
    end

    for i=1,370 do
        local p=polar(rand(0,pi*2),math.sqrt(math.random())*146)
        if not land(p,5) then continue end
        local a=rand(0,pi)
        local t=cf(p)*rot(0,a,0)
        local shade=pick({"609F54","68B75B","B0D960","56A861"})
        for j=-1,1 do
            local h=rand(.56,1.31)
            local blade=part(details,t*cf(j*.47,.26,0)*rot(0,.18,-j*.53),v(.32,h,.21),shade)
            blade.CastShadow=false
        end
        if i%3==0 then
            local c=pick({"FFEA87","FFEAD4","FF9180","BC95F6","FFFFFF"})
            for j=-1,1 do
                local tip=t*cf(j*.64,rand(.69,1.24),j*.26)
                part(details,tip*rot(0,.42,.15),v(.54,.61,.53),c)
                part(details,tip*cf(0,.33,0),v(.29,.1,.3),"FFE380")
            end
        end
    end
end
