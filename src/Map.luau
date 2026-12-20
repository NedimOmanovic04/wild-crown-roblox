-- Clickable travel atlas. The 2D rivers come from the same polylines as the 3D riverbeds.
local Store=game:GetService("ReplicatedStorage")
local R=require(Store.Rules)
local A=require(Store.Atlas)
local v,rgb,off,rel=Vector2.new,Color3.fromHex,UDim2.fromOffset,UDim2.fromScale
local center=v(.5,.5)
local function count(mask,n)
    local sum=0
    for j=1,n do if R.maskHas(mask,j) then sum+=1 end end
    return sum
end
local function closest(p,t,wet)
    local best,d=nil,math.huge
    for i,site in t do
        if wet and not site.wet then continue end
        local distance=(p.X-site.x)^2+(p.Z-site.z)^2
        if distance<d then d,best=distance,site end
    end
    return best
end
local banks={}
for x=-360,360,6 do
    for z=-300,300,6 do
        local y=A.ground(x,z)
        if y>=-.45 and y<=.81 and A.support(x,z,10)<1.3 then table.insert(banks,{x=x,z=z}) end
    end
end
return function(parent,layer,button,label,scale,outline)
    local u={target=nil,t=0,empty={}}
    local bg=layer(parent,"Atlas",rel(.5,.49),off(838,474),"0E2031",21,.01,center)
    bg.Visible=false
    bg.Active=true
    bg.ZIndex=20
    outline(bg,"B8E7DA",.44)
    u.scale=scale(bg)
    local function set(site)
        u.target=site
        u.restore=nil
        u.t=0
        bg.Visible=false
    end
    function u.toggle()
        bg.Visible=not bg.Visible
    end
    function u.visible() return bg.Visible end
    function u.reset()
        set("trail")
        u.current=nil
    end
    label(bg,"VALLEY MAP",22,10,307,40,22,"FFDE8D",Enum.Font.GothamBlack,true)
    local tally=label(bg,"",211,14,556,30,15,"B7CFD7")
    local close=button(bg,"Close","×",789,10,36,34)
    close.Activated:Connect(u.toggle)
    local map=layer(bg,"Terrain",off(18,55),off(478,398),"427658",13)
    map.ClipsDescendants=true
    local function at(x,z) return rel(.5+x/(2*A.X),.5+z/(2*A.Z)) end
    local function path(x,z,w,h,c,r)
        return layer(map,"Land",at(x,z),off(w*.622,h*.622),c,r,0,center)
    end
    path(-316,0,253,680,"997041",25)
    path(7,-240,400,233,"8FAFBF",57)
    path(143,241,710,186,"759746",72)
    path(314,29,248,398,"2F8267",75)
    path(33,-207,166,166,"D6EAF2",24)
    path(-276,55,106,94,"523C54",13)
    for _,r in A.rivers do
        for j=2,#r do
            local a,b=r[j-1],r[j]
            local dx,dz=b[1]-a[1],b[2]-a[2]
            local p=path(a[1]+dx/2,a[2]+dz/2,math.sqrt(dx*dx+dz*dz)+24,43,"279BB5",10)
            p.Rotation=math.deg(math.atan2(dz,dx))
        end
    end
    for _,lake in A.lakes do
        local body=path(lake[1],lake[2],2*lake[3],2*lake[3],"279BB5",90)
        outline(body,"A4F4EC",.58,1)
    end
    for _,b in A.bridges do
        local deck=path(b[1],b[2],b[3]==1 and 14 or 74,b[3]==1 and 74 or 14,"E0BB7C",3)
        outline(deck,"734F36",.2,1)
    end
    for _,o in A.objects do
        if o.kind=="trunk" then path(o.x,o.z,9,9,"254A43",4) end
    end
    local dots,guardBtns,miniBtns={},{},{}
    local function node(site,c,name,w,target)
        local b=button(map,"Target",name,0,0,w,w,c)
        b.AnchorPoint=center
        b.Position=at(site.x,site.z)
        b.TextColor3=rgb("102534")
        b.TextSize=16
        outline(b,"132438",.1,1.7)
        b.Activated:Connect(function() set(target or site) end)
        return b
    end
    for i,site in A.marks do dots[i]=node(site,"FFF7D0","◆",23) end
    for i,g in A.guardians do
        miniBtns[i]=node(g,g.color,tostring(i),30)
        local b=button(bg,"Guardian"..i,"",514,89+(i-1)*48,304,42,"233F52")
        b.TextSize=16
        b.TextColor3=rgb(g.color)
        b.Activated:Connect(function() set(g) end)
        guardBtns[i]=b
    end
    local you=path(0,0,19,19,"FFFFFF",16)
    you.Active=false
    you.ZIndex=3
    outline(you,"182B4A",0,2.5)
    local pulse=path(0,0,33,33,"FFFFFF",26)
    pulse.BackgroundTransparency=1
    outline(pulse,"FFFFFF",.36,1.3)
    local guardiansLabel=label(bg,"GUARDIANS  /  Set a waypoint",515,51,303,35,16,"FFDF8E",nil,true)
    local nearbyLabel=label(bg,"FIND NEARBY",515,234,299,26,14,"FFE3A3",nil,true)
    local food=button(bg,"Food","Food",514,267,145,38,"347051")
    local water=button(bg,"Water","Water",671,267,147,38,"246783")
    food.Activated:Connect(function() set("food") end)
    water.Activated:Connect(function() set("water") end)
    local places=button(bg,"Places","Discovery  ◆",514,314,145,39)
    places.Activated:Connect(function() set("mark") end)
    local trail=button(bg,"Trail","Spirit trail",671,314,147,39,"604394")
    trail.Activated:Connect(function() set("trail") end)
    local taskLabel=label(bg,"",514,356,304,48,14,"D7E7EE")
    taskLabel.TextWrapped=true
    local clear=button(bg,"Clear","Clear waypoint",514,408,304,42)
    clear.Activated:Connect(function() set(nil) end)
    local gate=node({x=0,z=0},"FFDD6A","★",23,"trail")
    function u.resize(size)
        local tall=size.Y>size.X*1.18
        local function layout(item,x,y,w,h,a,b,c,d)
            item.Position=tall and off(a,b) or off(x,y)
            item.Size=tall and off(c,d) or off(w,h)
        end
        local w,h=tall and 514 or 838,tall and 885 or 474
        bg.Size=off(w,h)
        u.scale.Scale=math.min((size.X-18)/w,(size.Y-79)/h,1.35)
        layout(close,789,10,36,34,445,10,50,43)
        layout(tally,211,14,556,30,3,53,508,32)
        layout(map,18,55,478,398,18,91,478,398)
        layout(guardiansLabel,515,51,303,35,18,491,472,38)
        nearbyLabel.Visible=not tall
        for i,b in guardBtns do
            layout(b,514,89+(i-1)*48,304,42,18,529+(i-1)*51,478,44)
        end
        layout(food,514,267,145,38,18,685,231,46)
        layout(water,671,267,147,38,263,685,233,46)
        layout(places,514,314,145,39,18,739,231,46)
        layout(trail,671,314,147,39,263,739,233,46)
        layout(taskLabel,514,356,304,48,18,786,478,36)
        layout(clear,514,408,304,42,18,825,478,44)
    end
    local function findGoal(s)
        local target=u.target
        if not target then return nil end
        if target=="trail" then return A.trails[s.path].gates[s.trail+1]
        elseif target=="food" then
            local possible={}
            for i,site in A.items do
                local reachable=(s.path~=3 or site.y<0) and (s.path~=4 or site.y>=-2.8)
                if not u.empty[i] and reachable and R.edible(s.path,site.kind) then table.insert(possible,site) end
            end
            return closest(s.pos,possible)
        elseif target=="water" then return closest(s.pos,banks)
        elseif target=="mark" then
            local left={}
            for i,m in A.marks do
                if not R.maskHas(s.album.marks,i) then table.insert(left,m) end
            end
            return closest(s.pos,left,s.path==3)
        end
        return target
    end
    function u.need(mode)
        if not u.restore then u.restore={target=u.target} end
        u.target=mode
        u.t=0
    end
    function u.sync(s,missing)
        if u.restore and (u.target=="food" and s.food>26 or u.target=="water" and s.water>26) then
            if s.food<=26 then u.target="food"
            elseif s.water<=26 then u.target="water"
            else u.target=u.restore.target u.restore=nil end
            u.t=0
        end
        if u.target=="food" then
            table.clear(u.empty)
            for _,i in missing do u.empty[i]=true end
        end
        if os.clock()>u.t or u.target=="trail" then
            u.current=findGoal(s)
            u.t=os.clock()+.45
        end
        if not bg.Visible then return end
        you.Position=at(s.pos.X,s.pos.Z)
        pulse.Position=you.Position
        local n=count(s.album.marks,#A.marks)
        tally.Text="Places  "..n.."/9    •    Trophies  "..count(s.album.medals,3).."/3    •    Forms  "..count(s.album.forms,4).."/4    •    Spirits  "..count(s.album.trails,4).."/4"
        for i,g in A.guardians do
            local cooldown=s.gates[i]
            local earned=R.maskHas(s.album.medals,i)
            guardBtns[i].Text=i.."    "..g.name.."   ·   "..(cooldown>0 and cooldown.." s" or g.site)..(earned and "   ✓" or "")
            miniBtns[i].Text=earned and "✓" or tostring(i)
        end
        for i,d in dots do
            local visited=R.maskHas(s.album.marks,i)
            d.Text=visited and "✓" or "◆"
            d.BackgroundColor3=rgb(visited and "84F6AF" or "FFF7D0")
        end
        local route=A.trails[s.path]
        local nextGate=route.gates[s.trail+1]
        gate.Visible=nextGate~=nil
        if nextGate then gate.Position=at(nextGate.x,nextGate.z) end
        trail.Text=nextGate and "Trail  "..s.trail.."/"..#route.gates or route.spirit.."  ✓"
        taskLabel.Text=nextGate and "You are the white dot. Follow the ★ rings to meet "..route.spirit.."." or "Spirit found! Visit ◆ landmarks or face a guardian with friends."
    end
    function u.guide(s,yaw)
        local site=u.current
        if not site then return nil end
        local x,z=site.x-s.pos.X,site.z-s.pos.Z
        local dist=math.floor(math.sqrt(x*x+z*z))
        local dir=math.deg(math.atan2(x,-z)+yaw)
        local desc=site.site or site.name or (site.kind and R.food[site.kind].name) or "Water"
        if site.y and s.path>=3 and dist<26 and math.abs(site.y-s.pos.Y)>3.4 then
            return desc..(site.y<s.pos.Y and "   ↓ Down" or "   ↑ Up"),dir
        end
        return desc.."   "..dist.." studs",dir
    end
    return u
end
