local Store=game:GetService("ReplicatedStorage")
local Lighting=game:GetService("Lighting")
local A=require(Store:WaitForChild("Atlas"))
local E=require(Store:WaitForChild("Effects"))
local guardians=Store:WaitForChild("Guardians")
local R=require(Store:WaitForChild("Rules"))
local forms=Store:WaitForChild("Fauna")
local vec,cf,rot,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local pi=math.pi
local View={}
local C=require(Store:WaitForChild("Catalog"))
local skin,trail
function View.style(coat,ribbon)
    skin,trail=coat,ribbon
end
local container=Instance.new("Folder")
container.Name="Wildlife"
container.Parent=workspace
local creatures={}
local sparks={}
local missing={}
local lake=workspace:WaitForChild("Lagoon"):WaitForChild("Water")
local worldCamera=workspace.CurrentCamera
local thickets=workspace:WaitForChild("Thickets")
local insideBush
local function revealBush(i)
    if insideBush==i then return end
    local function set(index,value)
        local model=index and thickets:FindFirstChild("Thicket"..index)
        if model then for _,p in model:GetChildren() do p.LocalTransparencyModifier=value end end
    end
    set(insideBush,0)
    insideBush=i
    set(i,.79)
end

local function tile(name,size,tone,material)
    local p=Instance.new("Part")
    p.Name=name
    p.Size=size
    p.Color=tone
    p.Anchored=true
    p.CanCollide=false
    p.CastShadow=false
    p.CanQuery=false
    p.CanTouch=false
    p.Material=material or Enum.Material.Neon
    p.Parent=container
    return p
end

local function model(path,rank)
    return forms:WaitForChild("Form"..path.."_"..rank):Clone()
end

-- The first chamfered block on each animal is its torso. Place the
-- markings on its top and two side strips, away from the beveled edges.
local function dress(m,key)
    local item=C.items[key]
    if not item then return end
    m:SetAttribute("LocalSkin",key)
    local light,dark=rgb(item.color),rgb(item.shade)
    local torso
    for _,p in m:GetDescendants() do
        if not p:IsA("BasePart") or p.Transparency==1 then continue end
        if p.Parent==m and p:IsA("Part") and (not torso or p.Size.Z>torso.Size.Z) and
            math.abs(p.Position.X)<.01 and p.Size.Y>.65 and p.Size.Z>1 then torso=p end
        local c=p.Color
        local lum=c.R*.3+c.G*.55+c.B*.15
        if p.Size.Magnitude<.38 or p.Material==Enum.Material.Neon or lum<.14 then continue end
        p.Color=dark:Lerp(light,math.clamp(lum*1.23,.16,1))
        if not item.pattern then
            p.Material=Enum.Material.Metal
            p.Reflectance=.14
        end
    end
    if not item.pattern or not torso then return end
    local strip=item.pattern=="stripe"
    local function mark(frame,size)
        local p=E.part("Marking",size,dark,Enum.Material.SmoothPlastic,m)
        p.CFrame=frame
        if not strip then p.Shape=Enum.PartType.Ball end
    end
    local w,h,d=torso.Size.X,torso.Size.Y,torso.Size.Z
    local half=w/2
    for _,p in m:GetChildren() do
        if p:IsA("Part") and math.abs(p.Position.Y-torso.Position.Y)<.01 and math.abs(p.Size.Y-h)<.01 then
            half=math.max(half,math.abs(p.Position.X)+p.Size.X/2)
        end
    end
    for j=-1,1 do
        local z=d*.19*j
        mark(torso.CFrame*cf(0,h*.5,z),vec(strip and half*1.8 or w*.39,.035,d*.09))
        for _,side in {-1,1} do
            local dy=strip and h*.16 or (j==0 and -.07 or .18)*h
            mark(torso.CFrame*cf(half*side,dy,z)*rot(strip and .16*j or 0,0,0),
                vec(.036,h*(strip and .6 or .22),d*.097))
        end
    end
end
local function ribbon(m,key,path,rank)
    local item=C.items[key]
    if not item then return end
    local effect=Instance.new("Trail")
    effect.Name="LocalTrail"
    local scale=R.size(rank)
    for _,sign in {-1,1} do
        local a=Instance.new("Attachment")
        a.Position=vec(.43*sign,R.feet(path) and .99 or 0,1.1)*scale
        a.Parent=m.PrimaryPart
        effect[sign==-1 and "Attachment0" or "Attachment1"]=a
    end
    effect.Color=ColorSequence.new(rgb(item.color),rgb(item.shade))
    effect.Transparency=NumberSequence.new(.09,1)
    effect.WidthScale=NumberSequence.new(1,.04)
    effect.FaceCamera=true
    effect.LightEmission=.73
    effect.Lifetime=.54
    effect.MinLength=.06
    effect.Enabled=false
    effect.Parent=m.PrimaryPart
    return effect
end

-- Portraits get a separate clone, never the live animal or the template.
function View.portrait(viewport,path,rank,key)
    local m=model(path,rank)
    if key then dress(m,key) end
    m.Parent=viewport
    local camera=Instance.new("Camera")
    camera.FieldOfView=30
    local center,size=m:GetBoundingBox()
    local focus=center.Position
    local radius=math.max(size.X,size.Y,size.Z)
    local aim=path==3 and vec(.86,.34,-.73) or (path==4 and vec(.44,.6,-1) or vec(.67,.35,-1))
    local distance=radius*({1.91,1.96,1.91,1.68,1.73})[path]
    camera.CFrame=CFrame.lookAt(focus+aim.Unit*distance,focus)
    camera.Parent=viewport
    viewport.CurrentCamera=camera
    viewport.Ambient=rgb("C1BBD1")
    viewport.LightColor=rgb("FFF1D1")
    viewport.LightDirection=vec(-.28,-.66,.81)
    return function(t)
        m:PivotTo(cf(0,math.sin(t*1.68+path)*.10,0)*rot(0,math.sin(t*.82+path)*.20,0))
    end
end


local function itemModel(s)
    local m=Instance.new("Model")
    m.Name=R.food[s.kind].name
    local function dot(x,y,z,w,h,d,color,ball)
        local p=E.part("Piece",vec(w,h,d),color,nil,m)
        p.CFrame=cf(x,y,z)
        if ball then p.Shape=Enum.PartType.Ball end
        return p
    end
    local c=R.food[s.kind].color
    local origin=dot(0,0,0,.1,.1,.1,c)
    origin.Transparency=1
    m.PrimaryPart=origin
    if s.kind=="token" then
        local disk=dot(0,0,0,.28,1.52,1.52,"FFCB61")
        disk.Shape=Enum.PartType.Cylinder
        disk.CFrame*=rot(0,pi/2,0)
        local face=dot(0,0,0,.32,1.25,1.25,"126B76")
        face.Shape=Enum.PartType.Cylinder
        face.CFrame=disk.CFrame
        dot(0,-.2,0,.74,.16,.36,c)
        for j=-1,1 do dot(j*.27,.05,0,.19,j==0 and .64 or .45,.37,c).CFrame*=rot(0,0,-j*.32) end
    elseif R.food[s.kind].loot then
        dot(0,-.12,0,1.06,1.16,1.06,c,true)
        dot(0,.49,0,.45,.54,.45,c)
        dot(0,.65,0,.62,.16,.62,"FFE7A3")
        dot(0,.84,0,.39,.23,.39,"B5683B").Material=Enum.Material.Wood
        dot(0,-.47,0,.82,.11,.82,"FFF3AC")
        dot(-.25,.04,-.39,.16,.31,.16,"FAFFFF",true)
    elseif s.kind=="fruit" then
        for j=-1,1 do dot(j*.49,math.abs(j)*-.24,0,.91,.91,.91,c,true) end
        dot(.28,.52,0,.89,.34,.4,"87EE56").CFrame*=rot(0,0,.44)
    elseif s.kind=="spark" or s.kind=="rune" or s.kind=="crown" then
        dot(0,0,0,.96,.96,.96,c).CFrame*=rot(.74,0,.78)
        dot(0,1.04,0,.29,.29,.29,"FFFABE").CFrame*=rot(.63,0,.8)
        if s.kind=="crown" then
            for j=-1,1 do dot(j*.67,.75,0,.38,1.19,.41,"FF9D46").CFrame*=rot(0,0,-j*.38) end
        end
    elseif s.kind=="insect" then
        dot(0,0,0,.69,.92,.76,c)
        for _,side in {-1,1} do dot(side*.64,.19,0,.8,.24,.57,"B0F4F8").CFrame*=rot(0,0,side*.57) end
    else
        dot(0,0,0,1.45,.65,.78,c)
        dot(.91,.33,0,.53,.83,.19,"FFDD9E").CFrame*=rot(0,0,-.53)
        dot(-.52,.24,-.34,.18,.18,.13,"62253B")
    end
    m.Parent=container
    return m
end
function View.effect(me,event,a,b)
    local own=me and creatures[me.id]
    if event=="dive" or event=="charge" or event=="catch" then
        local target=creatures[a]
        if target then
            local c=event=="dive" and "8CE8FF" or event=="catch" and "94FFB1" or "FFD76B"
            E.burst(target.pos+vec(0,1,0),c,5,10)
        end
    elseif event=="hit" then
        local target=creatures[a]
        if target then E.text(target.pos+vec(0,target.s.guard and 7 or 3,0),"−"..b,"FFD5A4") end
        E.sound("action_jump_land.mp3",1.32)
    elseif event=="loot" then
        local s=A.items[b]
        E.burst(vec(s.x,s.y,s.z),R.food[a].color,4,12)
        E.sound("volume_slider.ogg",1.85)
    elseif event=="spark" then
        local s=A.items[b]
        E.text(vec(s.x,s.y+1.8,s.z),"+"..a.." XP",R.food[s.kind].color)
        E.sound("volume_slider.ogg",1.67)
    elseif event=="trail" then
        local route=A.trails[me.path]
        local site=route.gates[a]
        local p=vec(site.x,site.y,site.z)
        E.burst(p,route.color,7,14)
        E.text(p+vec(0,2,0),"+"..b.." XP",route.color)
        E.sound("volume_slider.ogg",1.05+.13*a)
    elseif (event=="evolve" or event=="trophy" or event=="reborn") and own then
        E.burst(own.pos+vec(0,.6,0),R.paths[me.path].color,10,22)
        for i=1,3 do task.delay((i-1)*.12,E.sound,"volume_slider.ogg",1+i*.28) end
    elseif event=="stat" or event=="point" or event=="kill" or event=="mark" then
        E.sound("volume_slider.ogg",1.34)
    elseif event=="water" then E.sound("action_swim.mp3",1.32)
    elseif event=="boss" or event=="phase" then E.sound("impact_explosion_03.mp3",.62,.24) end
end
local function bar(root,s)
    local label=Instance.new("BillboardGui")
    label.AlwaysOnTop=false
    label.MaxDistance=61
    label.Size=UDim2.fromOffset(132,31)
    label.StudsOffsetWorldSpace=vec(0,(R.feet(s.path) and 4.31 or 2.41)*R.size(s.rank),0)
    label.Parent=root
    local name=Instance.new("TextLabel")
    name.Text=s.id<0 and R.paths[s.path].forms[s.rank] or s.name
    name.Font=Enum.Font.GothamBold
    name.TextSize=13
    name.TextColor3=s.id<0 and rgb("FFF3C9") or rgb("FFFFFF")
    name.TextStrokeTransparency=.19
    name.BackgroundTransparency=1
    name.Size=UDim2.fromOffset(132,22)
    name.Parent=label
    local back=Instance.new("Frame")
    back.Size=UDim2.fromOffset(60,5)
    back.Position=UDim2.fromOffset(36,22)
    back.BorderSizePixel=0
    back.BackgroundColor3=rgb("213139")
    back.Parent=label
    local hp=Instance.new("Frame")
    hp.BackgroundColor3=rgb(s.id<0 and "FFAD63" or "FF7168")
    hp.BorderSizePixel=0
    hp.Size=UDim2.fromScale(1,1)
    hp.Parent=back
    return hp,label,name
end

local function remove(u)
    u.m:Destroy()
    u.shadow:Destroy()
    if u.crown then u.crown:Destroy() end
    if u.spirit then u.spirit:Destroy() end
end

local function make(s,me)
    local m=s.guard and guardians["Guard"..s.guard]:Clone() or model(s.path,s.rank)
    m.Parent=container
    local u={m=m,parts={},s=s,pos=s.pos,dir=s.dir,t=0}
    if s.id==me.id then
        u.coat,u.ribbonKey=skin,trail
        dress(m,skin)
        u.ribbon=ribbon(m,trail,s.path,s.rank)
    end
    if s.spirit then u.spirit=E.spirit(s.path) end
    for _,g in m:GetChildren() do
        if g:IsA("Model") then
            u.parts[g.Name]={model=g,frame=g:GetPivot()}
        end
    end
    if s.id~=me.id and not s.guard then u.bar,u.label,u.labelName=bar(m.PrimaryPart,s) end
    if s.medals then
        local crown=Instance.new("Model")
        crown.Name="Crown"
        for i=1,3 do
            if R.maskHas(s.medals,i) then
                local gem=E.part("Medallion",vec(.27,.42,.27),A.guardians[i].color,nil,crown)
                gem.CFrame=cf((i-2)*.56,0,0)*rot(.65,.3,.27)
            end
        end
        crown.Parent=container
        u.crown=crown
    end
    local shadow=tile("Shadow",vec(.052,2.3,2.9)*R.size(s.rank),rgb("132638"),"SmoothPlastic")
    shadow.Shape=Enum.PartType.Cylinder
    shadow.Transparency=.61
    u.shadow=shadow
    local hi=Instance.new("Highlight")
    hi.FillTransparency=1
    hi.OutlineTransparency=1
    hi.Enabled=false
    hi.DepthMode=Enum.HighlightDepthMode.Occluded
    hi.Parent=m
    u.highlight=hi
    return u
end


function View.sync(me,units,empty,fields)
    table.clear(missing)
    for _,i in empty do missing[i]=true end
    E.sync(fields,me.pos)
    local used={}
    local now=os.clock()
    for _,s in units do
        local u=creatures[s.id]
        if u and ((s.id==me.id and (u.coat~=skin or u.ribbonKey~=trail)) or u.s.rank~=s.rank or u.s.path~=s.path or u.s.medals~=s.medals or u.s.spirit~=s.spirit) then
            remove(u)
            u=nil
        end
        if not u then
            u=make(s,me)
            u.m:PivotTo(cf(s.pos))
            creatures[s.id]=u
            if s.guard then E.burst(s.pos+vec(0,2,0),A.guardians[s.guard].color,17,26) end
        end
        used[s.id]=true
        if s.swings~=u.s.swings then u.swing=now end
        if s.hits~=u.s.hits then u.hit=now end
        if s.breach~=u.s.breach then
            E.burst(s.pos+vec(0,2,0),"9AFBFF",6)
            E.sound("impact_water.mp3",1.27)
        end
        if s.casts~=u.s.casts then
            E.burst(s.pos+vec(0,.5,0),R.paths[s.path].color,10)
            if s.id==me.id then E.sound("impact_explosion_03.mp3",1.46) end
        end
        u.s=s
        if u.bar then
            u.bar.Size=UDim2.fromScale(math.clamp(s.hp/s.max,0,1),1)
            u.labelName.Text=s.windup and "!  STRIKE  !" or s.drink and "Drinking" or (s.id<0 and R.paths[s.path].forms[s.rank].."  ·  "..s.rank or s.name)
            u.labelName.TextColor3=rgb(s.windup and "FF7650" or s.rank>me.rank and "FFB38D" or "FFF7D1")
        end
    end
    for id,u in creatures do if not used[id] then remove(u) creatures[id]=nil end end
end
local function movePart(u,name,pivot,angles)
    local part=u.parts[name]
    if part then part.model:PivotTo(pivot*part.frame*angles) end
end

local function animate(u,dt,t,own,dist,look)
    local s=u.s
    local lerp=1-math.exp(-dt*(own and 26 or 17))
    u.pos=u.pos:Lerp(s.pos,lerp)
    local facing=u.dir:Lerp(s.dir,math.min(dt*17,1))
    u.dir=own and look or (facing.Magnitude>.05 and facing.Unit or s.dir)
    local y=A.support(u.pos.X,u.pos.Z,u.pos.Y+.39)+.11
    if s.path~=3 and y<0 then y=.1 end
    local airborne=(not R.feet(s.path) or s.swim) and not s.guard
    local walk=s.moving and 1 or 0
    local phase=t*(s.id<0 and 9 or 14)+s.id
    local sway=math.sin(phase)*walk
    local breath=math.sin(t*2.7+s.id)
    local bounce=airborne and .18*breath or .11*math.abs(sway)+.027*breath
    local lunge=u.swing and math.sin(math.clamp((t-u.swing)/.31,0,1)*pi) or 0
    local pos=u.pos+vec(0,bounce+.05,0)+u.dir*lunge*1.03
    local pivot=CFrame.lookAt(pos,pos+u.dir)*rot(math.asin(math.clamp(s.flight or 0,-1,1))-.15*lunge+(s.climb and .68 or 0),0,.025*sway)
    if u.crown then
        u.crown:PivotTo(cf(pos+vec(0,(R.feet(s.path) and 3.9 or 2.24)*R.size(s.rank)+breath*.16,0))*rot(0,t,0))
    end
    if u.spirit then
        local side=vec(-u.dir.Z,0,u.dir.X)
        local aim=pos-u.dir*2.35+side*2.06+vec(0,(R.feet(s.path) and 2.72 or 1.32)+.37*breath,0)
        if s.path==3 and not s.leap then aim=vec(aim.X,math.min(-.52,aim.Y),aim.Z) end
        u.follow=u.follow and u.follow:Lerp(aim,1-math.exp(-dt*7)) or aim
        u.spirit:PivotTo(CFrame.lookAt(u.follow,u.follow+u.dir)*rot(.16*breath,0,math.sin(t*4)*.14))
    end
    if s.drink then pivot*=rot(-.24,0,0) end
    if s.guard and s.guard==2 then pivot+=vec(0,1+breath*.43,0) end
    if (s.rush or s.lunging or (s.flight or 0)<-.35) and t-(u.trail or 0)>.1 then E.burst(pos,s.rush and "FF7122" or "76EDFF",2.4,3) u.trail=t end
    if s.swim and s.pos.Y> -4 and s.moving and t-(u.ripple or 0)>.32 then
        E.pulse(vec(pos.X,.13,pos.Z),"AAFEFF",2.6)
        u.ripple=t
    end
    u.m:PivotTo(pivot)
    u.shadow.CFrame=cf(u.pos.X,y,u.pos.Z)*rot(0,0,pi/2)
    local hit=u.hit and t-u.hit<.14
    u.highlight.Enabled=(hit or s.safe or s.armor or s.phoenix or s.rage or (not own and dist<7)) and true or false
    if u.highlight.Enabled then
        u.highlight.FillColor=rgb("FF554B")
        u.highlight.FillTransparency=hit and .38 or 1
        u.highlight.OutlineTransparency=.24
        u.highlight.OutlineColor=rgb(s.armor and "9BFF65" or s.rage and "FF6A33" or s.phoenix and "FFE233" or s.safe and "7EFAFC" or "FFFDBF")
    end
    if u.label then u.label.Enabled=dist<29 or (s.id>0 and dist<52) end
    if dist>55 then return end
    movePart(u,"Head",pivot,rot(.045*breath-.49*lunge-(s.drink and .57 or 0),0,.026*breath))
    movePart(u,"Tail",pivot,rot(.06*breath,math.sin(t*6.1+s.id)*(s.path==3 and .5 or .26),0))
    if s.guard==1 then
        local lift=u.swing and math.sin(pi*math.clamp((t-u.swing)/1.47,0,1)) or 0
        movePart(u,"ArmL",pivot,rot(1.75*lift,0,-.14*breath))
        movePart(u,"ArmR",pivot,rot(1.75*lift,0,.14*breath))
    elseif s.guard==3 then
        for j=1,8 do
            movePart(u,"Tentacle"..j,pivot,rot(.2*math.sin(3*t+j),.19*math.cos(t*2+j),.19*math.sin(3*t+j)))
        end
    end
    if R.feet(s.path) then
        for _,side in {"L","R"} do
            local step=(side=="L" and .49 or -.49)*sway
            movePart(u,"Front"..side,pivot,rot(step,0,0))
            movePart(u,"Back"..side,pivot,rot(-step,0,0))
        end
    elseif s.path==4 then
        local flap=math.sin(t*(s.moving and 7.9 or 5.1)+s.id)*.52
        movePart(u,"WingL",pivot,rot(0,0,flap))
        movePart(u,"WingR",pivot,rot(0,0,-flap))
    end
end

function View.camera(target,offset)
    worldCamera=workspace.CurrentCamera
    worldCamera.CameraType=Enum.CameraType.Scriptable
    worldCamera.FieldOfView=65
    worldCamera.CFrame=CFrame.lookAt(target+offset,target)
    worldCamera.Focus=cf(target)
end


local focus,slow=nil,0
local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Include
local solids={}
for _,group in {"Grove","Cavern","Bridges","Mountain","Rocks","SunkenLogs","Lilies","ValleyFloor","Steps","Temple","Islands"} do
    table.insert(solids,workspace:WaitForChild(group))
end
params.FilterDescendantsInstances=solids
-- Preserve the mouse pitch as well as yaw, including at a wall.
local function frameCamera(from,offset)
    local hit=workspace:Raycast(from,offset,params)
    if not hit then return offset end
    return offset.Unit*math.max(.25,hit.Distance-.66)
end

local function nearItems(me,t)
    local origin=me.pos
    for i,s in A.items do
        local dx,dz=s.x-origin.X,s.z-origin.Z
        local d=dx*dx+dz*dz
        local valid=R.food[s.kind].loot or s.kind=="spark" or s.kind=="rune" or s.kind=="crown" and me.path~=4 or R.edible(me.path,s.kind)
        if valid and not missing[i] and d<97^2 then
            local obj=sparks[i]
            if not obj then obj=itemModel(s) sparks[i]=obj end
            obj:PivotTo(cf(s.x,s.y+.21*math.sin(i+t*2.54),s.z)*rot(0,t*1.48+i,0))
        elseif sparks[i] then sparks[i]:Destroy() sparks[i]=nil end
    end
end
function View.frame(me,dt,t,offset,yaw)
    E.frame(t)
    local player=creatures[me.id]
    if not player then return end
    revealBush(me.bush)
    local look=vec(-math.sin(yaw),0,-math.cos(yaw))
    lake.LocalTransparencyModifier=(me.path==3 or me.diving) and .76 or (me.swim and .22 or .04)
    slow+=dt
    local refresh=slow>.09
    for id,u in creatures do
        local dist=(u.s.pos-player.pos).Magnitude
        if dist<58 or refresh then animate(u,dist<58 and dt or slow,t,id==me.id,dist,look) end
    end
    if refresh then
        slow=0
        E.route(me,t)
        nearItems(me,t)
        Lighting.ClockTime=14.5+3.75*math.sin((workspace:GetServerTimeNow()%720)/720*2*pi)
    end
    local scale=R.size(me.rank)
    local height=({2.21,2.28,.37,.64,1.58})[me.path]
    local ideal=player.pos+vec(0,scale*height,0)
    if focus and (focus-ideal).Magnitude<19 then
        focus=focus:Lerp(ideal,1-math.exp(-dt*21))
    else focus=ideal end
    if workspace:Raycast(ideal,focus-ideal,params) then focus=ideal end
    local eye=offset.Magnitude<=3.1
    local behind=not eye and frameCamera(focus,offset) or vec()
    local close=eye or behind.Magnitude<scale*2.9
    if player.ribbon then
        local show=not close and not me.hidden and me.respawn<=0
        if player.ribbon.Enabled~=show then
            player.ribbon.Enabled=show
            if not show then player.ribbon:Clear() end
        end
    end
    if player.close~=close then
        player.close=close
        for _,p in player.m:GetDescendants() do
            if p:IsA("BasePart") then p.LocalTransparencyModifier=close and 1 or 0 end
        end
    end
    if close then
        player.highlight.Enabled=false
        local eyePos=ideal+look*(scale*1.12)
        if workspace:Raycast(ideal,eyePos-ideal,params) then eyePos=ideal end
        View.camera(eyePos-offset.Unit*6,offset.Unit*6)
    else
        View.camera(focus,behind)
    end
    return player.pos
end
function View.clear()
    for id,u in creatures do remove(u) creatures[id]=nil end
    for i,m in sparks do m:Destroy() sparks[i]=nil end
    E.clear()
    revealBush(nil)
    focus=nil
    lake.LocalTransparencyModifier=0
    Lighting.ClockTime=15.45
end
return View
