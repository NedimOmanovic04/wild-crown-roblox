local Store=game:GetService("ReplicatedStorage")
local Tween=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local A=require(Store.Atlas)
local R=require(Store.Rules)
local v,cf,rot,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local pi=math.pi
local E={active={},last={}}
local root=Instance.new("Folder")
root.Name="Echoes"
root.Parent=workspace
function E.part(name,size,tone,material,parent)
    local p=Instance.new("Part")
    p.Name=name
    p.Size=size
    p.Color=typeof(tone)=="Color3" and tone or rgb(tone)
    p.Anchored=true
    p.CanCollide=false
    p.CastShadow=false
    p.CanQuery=false
    p.CanTouch=false
    p.Material=material or Enum.Material.Neon
    p.Parent=parent or root
    return p
end
function E.sound(file,rate,volume)
    local snd=Instance.new("Sound")
    snd.SoundId="rbxasset://sounds/"..file
    snd.Volume=volume or .21
    snd.PlaybackSpeed=rate or 1
    snd.Parent=game:GetService("SoundService")
    snd:Play()
    Debris:AddItem(snd,3.5)
end
function E.text(pos,msg,tone)
    local a=E.part("Popup",v(.1,.1,.1),tone)
    a.Position=pos
    a.Transparency=1
    local plate=Instance.new("BillboardGui")
    plate.Size=UDim2.fromOffset(150,42)
    plate.AlwaysOnTop=true
    plate.Parent=a
    local t=Instance.new("TextLabel")
    t.Size=UDim2.fromScale(1,1)
    t.Font=Enum.Font.GothamBlack
    t.TextSize=19
    t.TextColor3=a.Color
    t.TextStrokeColor3=rgb("11283B")
    t.TextStrokeTransparency=.18
    t.BackgroundTransparency=1
    t.Text=msg
    t.Parent=plate
    Tween:Create(a,TweenInfo.new(.85),{Position=pos+v(0,3.2,0)}):Play()
    Tween:Create(t,TweenInfo.new(.35,Enum.EasingStyle.Quad,Enum.EasingDirection.In,0,false,.45),{TextTransparency=1,TextStrokeTransparency=1}):Play()
    Debris:AddItem(a,.87)
end
function E.pulse(pos,c,r,life)
    life=life or .51
    local p=E.part("Pulse",v(.13,1,1),c)
    p.Shape=Enum.PartType.Cylinder
    p.CFrame=cf(pos)*rot(0,0,pi/2)
    p.Transparency=.54
    Tween:Create(p,TweenInfo.new(life),{Size=v(.04,r*2,r*2),Transparency=1}):Play()
    Debris:AddItem(p,life+.04)
end
function E.burst(pos,c,r,n)
    E.pulse(pos,c,r)
    n=n or 15
    for j=1,n do
        local theta=j*2*pi/n
        local p=E.part("Trail",v(.47,.65,.47),c)
        p.CFrame=cf(pos)*rot(theta,theta,0)
        local dest=pos+v(math.cos(theta),.28+.48*math.sin(j*4)^2,math.sin(theta))*r*.83
        Tween:Create(p,TweenInfo.new(.67),{CFrame=cf(dest)*rot(theta,theta,2),Size=v(.09,.09,.09),Transparency=1}):Play()
        Debris:AddItem(p,.7)
    end
end

-- A lantern-sized companion, with a different silhouette for each path.
function E.spirit(path)
    local m=Instance.new("Model")
    local route=A.trails[path]
    m.Name=route.spirit
    local function piece(name,pos,size,color,mat)
        local p=E.part(name,size,color,mat,m)
        p.CFrame=pos
        return p
    end
    local body=piece("Glow",cf(),v(1.05,.97,.92),route.color)
    m.PrimaryPart=body
    piece("Mask",cf(0,-.04,-.39),v(.93,.68,.23),"FFEFCA",Enum.Material.SmoothPlastic)
    for _,s in {-1,1} do
        piece("Eye",cf(s*.215,-.025,-.52),v(.125,.225,.07),"183045",Enum.Material.SmoothPlastic)
        piece("Glint",cf(s*.215-.019,.034,-.559),v(.046,.055,.018),"FFFFFF")
        if path==1 or path==2 then
            local h=path==1 and .46 or .71
            piece("Ear",cf(s*.35,.42+h*.32,0)*rot(.17,0,-.37*s),v(.27,h,.32),route.color)
        elseif path==3 then
            piece("Fin",cf(.18*s,.14,.8)*rot(0,s*.34,s*.42),v(.28,.59,.27),"FFAB79")
        elseif path==5 then
            piece("Leaf",cf(s*.27,.52,.05)*rot(.35,0,-.72*s),v(.36,.63,.18),"49E598")
            piece("Bud",cf(s*.42,.73,.05),v(.17,.21,.15),"FFD06B")
        else
            piece("Feather",cf(s*.23,.55,.15)*rot(.65,0,-.28*s),v(.21,.59,.22),"FF913F")
        end
        piece("Wing",cf(.69*s,.13,.17)*rot(.54,0,.52*s),v(.62,.14,.57),"FFFBDE")
        piece("Tip",cf(.93*s,.16,.26)*rot(.64,0,.41*s),v(.32,.12,.43),route.color)
    end
    piece("Nose",cf(0,-.16,-.55)*rot(0,0,.78),v(.115,.115,.095),path==4 and "FF7C46" or "AB4A51",Enum.Material.SmoothPlastic)
    m.Parent=root
    return m
end
local hoop
local function removeHoop()
    if hoop then hoop.model:Destroy() hoop=nil end
end
function E.route(s,t)
    local route=A.trails[s.path]
    local site=route.gates[s.trail+1]
    if not site then removeHoop() return end
    local pos=v(site.x,site.y,site.z)
    if (s.pos-pos).Magnitude>132 then removeHoop() return end
    if hoop and hoop.site~=site then removeHoop() end
    if not hoop then
        local model=Instance.new("Model")
        model.Name="SpiritGate"
        local prev=route.gates[s.trail]
        local start=A.starts[s.path]
        local from=prev and v(prev.x,site.y,prev.z) or v(start[1],site.y,start[2])
        local frame=CFrame.lookAt(pos,from)*rot(.44,0,0)
        local radius=R.feet(s.path) and 3.06 or (s.path==3 and 3.45 or 4.6)
        for j=1,24 do
            local angle=j*pi/12
            local bit=E.part("Arc",v(.21,.238*radius,.25),j%6==0 and "FFFAE6" or route.color,nil,model)
            bit.CFrame=frame*rot(0,0,angle)*cf(radius,0,0)
        end
        local crystal=E.part("Shard",v(1.05,1.05,1.05),route.color,nil,model)
        model.PrimaryPart=crystal
        crystal.CFrame=frame
        for _,s in {-1,1} do
            local wing=E.part("Feather",v(.91,.19,.38),"FFF6D6",nil,model)
            wing.CFrame=frame*cf(s*1.1,.19,0)*rot(0,0,s*.52)
        end
        model.Parent=root
        hoop={site=site,model=model,center=frame,crystal=crystal}
    end
    hoop.crystal.CFrame=hoop.center*cf(0,math.sin(t*2.4)*.17,0)*rot(.24,t*1.5,.78)
end

local function band(group,center,r,tone,height)
    local parts={}
    local count=math.max(20,math.ceil(r*1.45))
    for j=1,count do
        local a=pi*2*j/count
        local x,z=center.X+r*math.cos(a),center.Z+r*math.sin(a)
        local p=E.part("Boundary",v(.35,height or .25,2*pi*r/count*.91),tone,nil,group)
        p.CFrame=cf(x,center.Y,z)*rot(0,-a,0)
        parts[j]=p
    end
    return parts
end
local function centre(f)
    local p=f.pos
    local base=A.support(p.X,p.Z,p.Y+1.15)
    local y=math.max(base+.31,math.min(p.Y+.2,.32))
    if f.enemy==2 then y=60.63 elseif f.enemy==1 then y=6.56 elseif f.enemy==3 then y=.32 end
    return v(p.X,y,p.Z)
end
local function field(f)
    local folder=Instance.new("Folder")
    folder.Name=f.kind
    folder.Parent=root
    local p=centre(f)
    local hue=f.enemy and "FF5743" or ({roll="64FFA4",quake="CDFA66",flame="FF922F",vortex="66F4FF",tide="35FAFC",wolves="FFAD45"})[f.kind]
    local obj={m=folder,kind=f.kind,f=f,p=p,c=hue,at=os.clock(),bits={},deadline=os.clock()+f.delay}
    if f.kind=="wolves" then
        local wolf=Store.Fauna.Form1_5:Clone()
        for _,o in wolf:GetDescendants() do
            if o:IsA("BasePart") and o.Transparency<1 then
                o.Color=rgb(o.Color.R>.6 and "FFDB63" or "FC5C28")
                o.Transparency=.14
                o.Material=Enum.Material.Neon
            end
        end
        wolf.Parent=folder
        obj.wolf=wolf
        return obj
    end
    if f.kind=="line" then
        local base=CFrame.lookAt(p,p+f.dir)
        for _,s in {-1,1} do
            local edge=E.part("Trim",v(.28,.3,f.r),hue,nil,folder)
            edge.CFrame=base*cf(4.75*s,0,-f.r/2)
        end
        obj.fill=E.part("Charge",v(9.5,.15,f.r),hue,nil,folder)
        obj.fill.CFrame=base*cf(0,0,-f.r/2)
        obj.fill.Transparency=.73
        return obj
    end
    obj.ring=band(folder,p,f.r,hue)
    if f.inner>0 then
        band(folder,p,f.inner,"6AFFF3",.39)
        -- Shade the damaging annulus with nested rows of thin tiles.
        -- Keep the center clear and readable from a low camera angle.
        local segments=32
        local span=(f.r-f.inner)/3
        for j=1,segments do
            for bandIndex=1,3 do
                local middle=f.inner+(bandIndex-.5)*span
                local tile=E.part("Danger",v(span,.09,2*middle*math.tan(pi/segments)),hue,nil,folder)
                tile.CFrame=cf(p)*rot(0,j*pi*2/segments,0)*cf(middle,0,0)
                tile.Transparency=.71
            end
        end
        local safe=E.part("Cover",v(.15,f.inner*2,f.inner*2),"42CEBA",nil,folder)
        safe.Shape=Enum.PartType.Cylinder
        safe.CFrame=cf(p)*rot(0,0,pi/2)
        safe.Transparency=.65
    else
        local fill=E.part("Attack",v(.11,2*f.r,2*f.r),hue,nil,folder)
        fill.Shape=Enum.PartType.Cylinder
        fill.CFrame=cf(p)*rot(0,0,pi/2)
        fill.Transparency=.78
        obj.fill=fill
    end
    for i=1,14 do
        local piece=E.part("Fragment",v(.39,1.25,.39),i%2==1 and hue or "FFF3B2",nil,folder)
        obj.bits[i]=piece
    end
    if f.enemy then E.sound("action_get_up.mp3",.74,.14) end
    return obj
end
function E.sync(fields,origin)
    local seen={}
    for _,f in fields do
        if (origin-f.pos).Magnitude>96 then continue end
        local item=E.active[f.id]
        if not item then item=field(f) E.active[f.id]=item end
        seen[f.id]=true
        if item.f.count~=f.count then
            E.burst(item.p,item.c,math.min(f.r,12),7)
            item.deadline=os.clock()+f.delay
        end
        item.f=f
    end
    for id,o in E.active do
        if not seen[id] then
            local f=o.f
            local p=o.p
            if f.kind=="line" then
                for k=1,7 do
                    local q=p+f.dir*k*4.5
                    E.burst(q,o.c,4,5)
                end
            elseif f.kind~="wolves" then
                E.burst(p,o.c,f.r,17)
                if f.enemy then E.sound("impact_explosion_03.mp3",.86,.2) end
            end
            o.m:Destroy()
            E.active[id]=nil
        end
    end
end
function E.frame(t)
    for _,o in E.active do
        local f=o.f
        local age=t-o.at
        local left=math.max(0,o.deadline-t)
        local approach=1-math.min(1,left/1.46)
        if o.wolf then
            local to=f.pos-f.source
            if to.Magnitude>.01 then
                local q=math.clamp(1-left/.55,0,1)
                local from=f.source+(f.source-f.pos).Unit*2.6+v(0,1,0)
                local p=from:Lerp(f.pos,q)+v(0,math.sin(pi*q)*2.8,0)
                o.wolf:PivotTo(CFrame.lookAt(p,p+to))
            end
        else
            if o.fill then o.fill.Transparency=.87-.17*approach-.06*math.sin(t*13) end
            for i,b in o.bits do
                local spin=f.kind=="vortex" or f.kind=="roll" or f.kind=="surge"
                local theta=2*pi*i/14+age*(spin and 4.5 or .74)
                local d=f.r*(spin and (1-((t*.94+i*.17)%.9)) or 1)
                local h=.3+approach^2*2.65
                if f.kind=="flame" or f.kind=="frost" then
                    h=2+((i*.63-age*1.74)%1)*11
                    d=f.r*(.27+.65*math.abs(math.sin(i*2.42)))
                end
                b.CFrame=cf(o.p+v(math.cos(theta)*d,h,math.sin(theta)*d))*rot(.3,theta,.4)
            end
        end
    end
end
function E.clear()
    removeHoop()
    for _,o in E.active do o.m:Destroy() end
    E.active={}
end
return E
