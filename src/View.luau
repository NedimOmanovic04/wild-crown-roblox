local Store=game:GetService("ReplicatedStorage")
local Tween=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local R=require(Store:WaitForChild("Rules"))
local forms=Store:WaitForChild("Fauna")
local vec,cf,rot,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local pi=math.pi
local View={}
local container=Instance.new("Folder")
container.Name="Divljina"
container.Parent=workspace
local creatures={}
local sparks={}
local trees={}
local lake=workspace:WaitForChild("Laguna"):WaitForChild("Voda")
local worldCamera=workspace.CurrentCamera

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

-- A portrait is a real 3D miniature of the playable form.
function View.portrait(viewport,path,rank)
    local m=model(path,rank)
    m.Parent=viewport
    local camera=Instance.new("Camera")
    camera.FieldOfView=30
    local center,size=m:GetBoundingBox()
    local focus=center.Position
    local radius=math.max(size.X,size.Y,size.Z)
    local aim=path==3 and vec(.86,.34,-.73) or (path==4 and vec(.44,.6,-1) or vec(.67,.35,-1))
    local distance=radius*({1.91,1.96,1.91,1.68})[path]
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

for _,tree in workspace:WaitForChild("Gaj"):GetChildren() do
    local p,size=tree:GetBoundingBox()
    local pieces={}
    for _,obj in tree:GetDescendants() do
        if obj:IsA("BasePart") then table.insert(pieces,obj) end
    end
    table.insert(trees,{p=p.Position, radius=math.max(size.X,size.Z)*.51, pieces=pieces, faded=false})
end

local function fadeTrees(camera,target)
    local delta=camera-target
    local length2=delta:Dot(delta)
    for _,tree in trees do
        local along=math.clamp((tree.p-target):Dot(delta)/length2,0,1)
        local fade=(tree.p-(target+delta*along)).Magnitude<tree.radius+3
        if tree.faded~=fade then
            tree.faded=fade
            for _,o in tree.pieces do o.LocalTransparencyModifier=fade and .83 or 0 end
        end
    end
end

local function sparkModel(p)
    local m=Instance.new("Model")
    local shine=tile("Iskra",vec(.97,.97,.97),rgb("FFB52C"))
    shine.CFrame=cf(p)*rot(.79,.14,.79)
    shine.Parent=m
    m.PrimaryPart=shine
    local glint=tile("Sjaj",vec(.29,.29,.29),rgb("FFFFB9"))
    glint.CFrame=cf(p+vec(0,.94,0))*rot(.79,.2,.79)
    glint.Parent=m
    local ring=tile("Prsten",vec(.29,1.72,1.72),rgb("FFD24E"))
    ring.Shape=Enum.PartType.Cylinder
    ring.CFrame=cf(p+vec(0,-.2,0))*rot(0,0,pi/2)
    ring.Transparency=.77
    ring.Parent=m
    m.Parent=container
    return m
end

local function initSparks()
    if #sparks>0 then return end
    for i,s in R.spots() do
        local p=vec(s.x,s.water and -2.4 or 1.65,s.z)
        sparks[i]={p=p,obj=sparkModel(p)}
    end
end

local function popup(p,text,c)
    local anchor=tile("FX",vec(.1,.1,.1),c)
    anchor.Transparency=1
    anchor.CFrame=cf(p)
    local sign=Instance.new("BillboardGui")
    sign.Size=UDim2.fromOffset(145,44)
    sign.AlwaysOnTop=true
    sign.Parent=anchor
    local label=Instance.new("TextLabel")
    label.Size=UDim2.fromScale(1,1)
    label.BackgroundTransparency=1
    label.Font=Enum.Font.GothamBlack
    label.TextColor3=c
    label.TextStrokeColor3=rgb("142434")
    label.TextStrokeTransparency=.22
    label.TextSize=22
    label.Text=text
    label.Parent=sign
    Tween:Create(anchor,TweenInfo.new(.89),{Position=p+vec(0,3,0)}):Play()
    Tween:Create(label,TweenInfo.new(.35,Enum.EasingStyle.Quad,Enum.EasingDirection.In,.0,false,.51),{TextTransparency=1,TextStrokeTransparency=1}):Play()
    Debris:AddItem(anchor,1)
end

local function burst(p,tone,radius)
    local wave=tile("Val",vec(.18,1,1),tone)
    wave.Shape=Enum.PartType.Cylinder
    wave.CFrame=cf(p)*rot(0,0,pi/2)
    wave.Transparency=.32
    Tween:Create(wave,TweenInfo.new(.51),{Size=vec(.12,radius*2,radius*2),Transparency=1}):Play()
    Debris:AddItem(wave,.55)
    for j=1,12 do
        local a=j*pi/6
        local chunk=tile("Prah",vec(.48,.48,.48),tone)
        chunk.CFrame=cf(p)*rot(a,a,0)
        local dest=p+vec(math.cos(a),.28+.48*math.sin(j*4)^2,math.sin(a))*radius*.78
        Tween:Create(chunk,TweenInfo.new(.55),{CFrame=cf(dest)*rot(a,a,2),Transparency=1}):Play()
        Debris:AddItem(chunk,.6)
    end
end

local function sound(key,pitch)
    local snd=Instance.new("Sound")
    snd.SoundId="rbxasset://sounds/"..key
    snd.Volume=.22
    snd.PlaybackSpeed=pitch
    snd.Parent=game:GetService("SoundService")
    snd:Play()
    Debris:AddItem(snd,2)
end

function View.effect(me,event,a,b)
    local own=me and creatures[me.id]
    if event=="hit" then
        local target=creatures[a]
        if target then popup(target.pos+vec(0,3,0),"−"..b,rgb("FFD5A4")) end
        sound("action_jump_land.mp3",1.38)
    elseif event=="spark" then
        if sparks[b] then popup(sparks[b].p+vec(0,1.8,0),"+"..a.." XP",rgb("FFE676")) end
        sound("volume_slider.ogg",1.63)
    elseif event=="evolve" and own then
        burst(own.pos+vec(0,.45,0),rgb(R.paths[me.path].color),9)
        for i=1,3 do task.delay((i-1)*.12,sound,"volume_slider.ogg",1+i*.28) end
    elseif event=="stat" or event=="point" or event=="kill" then
        sound("volume_slider.ogg",1.34)
    end
end

local function bar(root,s)
    local label=Instance.new("BillboardGui")
    label.AlwaysOnTop=true
    label.MaxDistance=61
    label.Size=UDim2.fromOffset(132,31)
    label.StudsOffsetWorldSpace=vec(0,(s.path<=2 and 4.31 or 2.41)*R.size(s.rank),0)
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
    return hp,label
end

local function remove(u)
    u.m:Destroy()
    u.shadow:Destroy()
end

local function make(s,me)
    local m=model(s.path,s.rank)
    m.Parent=container
    local u={m=m,parts={},s=s,pos=s.pos,dir=s.dir,t=0}
    for _,g in m:GetChildren() do
        if g:IsA("Model") then
            u.parts[g.Name]={model=g,frame=g:GetPivot()}
        end
    end
    if s.id~=me.id then u.bar,u.label=bar(m.PrimaryPart,s) end
    local shadow=tile("Sjena",vec(.052,2.3,2.9)*R.size(s.rank),rgb("132638"),"SmoothPlastic")
    shadow.Shape=Enum.PartType.Cylinder
    shadow.Transparency=.61
    u.shadow=shadow
    local hi=Instance.new("Highlight")
    hi.FillTransparency=1
    hi.OutlineTransparency=1
    hi.Enabled=false
    hi.Parent=m
    u.highlight=hi
    return u
end

function View.sync(me,units,empty)
    initSparks()
    local missing={}
    for _,i in empty do missing[i]=true end
    for i,item in sparks do
        item.hidden=missing[i]
        if item.hidden then item.obj.Parent=nil end
    end
    local used={}
    local now=os.clock()
    for _,s in units do
        local u=creatures[s.id]
        if u and (u.s.rank~=s.rank or u.s.path~=s.path) then
            remove(u)
            u=nil
        end
        if not u then u=make(s,me) creatures[s.id]=u end
        used[s.id]=true
        if s.swings~=u.s.swings then u.swing=now end
        if s.hits~=u.s.hits then u.hit=now end
        if s.casts~=u.s.casts then
            burst(s.pos+vec(0,.35,0),rgb(R.paths[s.path].color),17)
            if s.id==me.id then sound("impact_explosion_03.mp3",1.46) end
        end
        u.s=s
        if u.bar then u.bar.Size=UDim2.fromScale(math.clamp(s.hp/s.max,0,1),1) end
    end
    for id,u in creatures do
        if not used[id] then remove(u) creatures[id]=nil end
    end
end

local function movePart(u,name,pivot,angles)
    local part=u.parts[name]
    if part then part.model:PivotTo(pivot*part.frame*angles) end
end

local function animate(u,dt,t,own,dist)
    local s=u.s
    local lerp=1-math.exp(-dt*(own and 26 or 17))
    u.pos=u.pos:Lerp(s.pos,lerp)
    local facing=u.dir:Lerp(s.dir,math.min(dt*17,1))
    u.dir=facing.Magnitude>.05 and facing.Unit or s.dir
    local under=(u.pos-vec(R.lakeX,u.pos.Y,R.lakeZ)).Magnitude<R.lakeRadius
    local y=under and -.18 or .19
    local airborne=s.path>=3
    local walk=s.moving and 1 or 0
    local phase=t*(s.id<0 and 9 or 14)+s.id
    local sway=math.sin(phase)*walk
    local breath=math.sin(t*2.7+s.id)
    local bounce=airborne and .18*breath or .11*math.abs(sway)+.027*breath
    local lunge=u.swing and math.sin(math.clamp((t-u.swing)/.31,0,1)*pi) or 0
    local pos=u.pos+vec(0,bounce+.05,0)+u.dir*lunge*1.03
    local pivot=CFrame.lookAt(pos,pos+u.dir)*rot(-.15*lunge,0,.025*sway)
    u.m:PivotTo(pivot)
    u.shadow.CFrame=cf(u.pos.X,s.path==3 and -8.5 or y,u.pos.Z)*rot(0,0,pi/2)
    local hit=u.hit and t-u.hit<.14
    u.highlight.Enabled=(hit or s.safe or (not own and dist<7)) and true or false
    if u.highlight.Enabled then
        u.highlight.FillColor=rgb("FF554B")
        u.highlight.FillTransparency=hit and .38 or 1
        u.highlight.OutlineTransparency=.24
        u.highlight.OutlineColor=rgb(s.safe and "7EFAFC" or "FFFDBF")
    end
    if u.label then u.label.Enabled=dist<29 or (s.id>0 and dist<52) end
    if dist>55 then return end
    movePart(u,"Head",pivot,rot(.045*breath-.49*lunge,0,.026*breath))
    movePart(u,"Tail",pivot,rot(.06*breath,math.sin(t*6.1+s.id)*(s.path==3 and .5 or .26),0))
    if s.path<=2 then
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
    worldCamera.FieldOfView=53
    worldCamera.CFrame=CFrame.lookAt(target+offset,target)
    worldCamera.Focus=cf(target)
end

local focus,slow=nil,0
function View.frame(me,dt,t,offset)
    local player=creatures[me.id]
    if not player then return end
    local origin=player.pos
    lake.LocalTransparencyModifier=(me.path==3 and .7 or .05)
    slow+=dt
    local refresh=slow>=.067
    for id,u in creatures do
        local dist=(u.s.pos-origin).Magnitude
        if dist<46 or refresh then animate(u,dist<46 and dt or slow,t,id==me.id,dist) end
    end
    if refresh then
        slow=0
        for i,item in sparks do
            if not item.hidden then
                local visible=(item.p-origin).Magnitude<91
                if visible and not item.obj.Parent then item.obj.Parent=container
                elseif not visible and item.obj.Parent then item.obj.Parent=nil end
                if visible then
                    item.obj:PivotTo(cf(item.p+vec(0,.18*math.sin(i+t*2.54),0))*rot(.79,t*1.4,.79))
                end
            end
        end
    end
    local ideal=player.pos+vec(0,me.path<=2 and 1.53 or .37,0)
    focus=focus and focus:Lerp(ideal,1-math.exp(-dt*15)) or ideal
    View.camera(focus,offset)
    if refresh then fadeTrees(focus+offset,focus) end
end

function View.clear()
    for id,u in creatures do remove(u) creatures[id]=nil end
    for _,item in sparks do item.obj.Parent=nil end
    for _,tree in trees do
        if tree.faded then
            tree.faded=false
            for _,o in tree.pieces do o.LocalTransparencyModifier=0 end
        end
    end
    focus=nil
    lake.LocalTransparencyModifier=0
end

return View
