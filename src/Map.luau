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
for x=-A.X+6,A.X-6,12 do
    for z=-A.Z+6,A.Z-6,12 do
        local y=A.ground(x,z)
        if y>=-.45 and y<=.81 and A.support(x,z,10)<1.3 then table.insert(banks,{x=x,z=z}) end
    end
end
return function(parent,layer,button,label,scale,outline)
    local u={target=nil,t=0,empty={},zoom=1}
    local bg=layer(parent,"Atlas",rel(.5,.49),off(838,474),"0E2031",21,.01,center)
    bg.Visible=false
    bg.Active=true
    bg.ZIndex=20
    outline(bg,"B8E7DA",.44)
    u.scale=scale(bg)
    local function set(site)
        u.target=site
        u.current=nil
        u.restore=nil
        u.t=0
        bg.Visible=false
    end
    function u.toggle()
        bg.Visible=not bg.Visible
    end
    function u.visible() return bg.Visible end
    function u.reset()
        set("quest")
        u.zoom=1
        u.current=nil
    end
    label(bg,"WILDLANDS",22,10,307,40,22,"FFDE8D",Enum.Font.GothamBlack,true)
    local tally=label(bg,"",211,14,556,30,15,"B7CFD7")
    local close=button(bg,"Close","×",789,10,36,34)
    close.Activated:Connect(u.toggle)
    local map=layer(bg,"Terrain",off(18,55),off(478,398),"82444A",13)
    map.ClipsDescendants=true
    local land=layer(map,"Regions",rel(.5,.5),rel(1,1),"82444A",nil,0,center)
    local function world(x,z) return rel(.5+x/(2*A.X),.5+z/(2*A.Z)) end
    local function at(x,z)
        return rel(.5+(x-(u.x or 0))*u.zoom/(2*A.X),.5+(z-(u.z or 0))*u.zoom/(2*A.Z))
    end
    local function path(x,z,w,h,c,r)
        return layer(land,"Land",world(x,z),rel(w/(2*A.X),h/(2*A.Z)),c,r,0,center)
    end
    for i=2,1,-1 do
        local band=A.regions[i]
        local box=path(band.x,band.z,band.w,band.h,i==1 and "388061" or "9A703B",2)
        outline(box,band.color,.15,2)
    end
    for i,r in A.rivers do
        for j=2,#r do
            local a,b=r[j-1],r[j]
            local dx,dz=b[1]-a[1],b[2]-a[2]
            local p=path(a[1]+dx/2,a[2]+dz/2,math.sqrt(dx*dx+dz*dz)+A.width(i),2*A.width(i),"237CA5",18)
            p.Rotation=math.deg(math.atan2(dz,dx))
        end
    end
    for _,lake in A.lakes do
        local body=path(lake[1],lake[2],2*lake[3],2*lake[3],"2176A0",200)
        outline(body,"A4F4EC",.58,1)
    end
    for _,b in A.bridges do
        local deck=path(b[1],b[2],b[3]==1 and 14 or 74,b[3]==1 and 74 or 14,"E0BB7C",3)
        outline(deck,"734F36",.2,1)
    end
    -- The small map uses the same river geometry and zone boundaries as
    -- the atlas. Only its viewing window moves. No extra world camera.
    function u.minimap(parent,touch)
        local w,h,ppm=180,116,.56
        local frame=button(parent,"Minimap","",0,0,w+10,h+10,"0A1E2B")
        frame.AutoButtonColor=false
        outline(frame,"79CECA",.28,1.5)
        local window=layer(frame,"Nearby",off(5,5),off(w,h),"1C3241")
        window.ClipsDescendants=true
        local surface=land:Clone()
        surface.Size=off(2*A.X*ppm,2*A.Z*ppm)
        surface.Parent=window
        local icons={}
        local function landmark(site,symbol,color)
            local m=label(window,symbol,0,0,15,15,13,color,Enum.Font.GothamBlack)
            m.AnchorPoint=center
            m.TextStrokeColor3=rgb("0D2031")
            m.TextStrokeTransparency=.03
            m.ZIndex=2
            m.Visible=false
            table.insert(icons,{m=m,p=site})
        end
        for _,p in A.marks do landmark(p,"◆","FFF4D4") end
        for i,p in A.guardians do landmark(p,tostring(i),p.color) end
        local function badge(name,x,z,w,h,text,color)
            local box=layer(window,name,off(x,z),off(w,h),"0D2230",5,.08)
            box.ZIndex=3
            label(box,text,0,0,w,h,13,color,Enum.Font.GothamBlack)
        end
        badge("North",4,4,20,20,"N","EFF9E6")
        badge("Expand",w-30,h-24,26,20,touch and "+" or "M","B7FFFA")
        local hero=layer(window,"You",rel(.5,.5),off(21,21),"0C2634",13,.02,center)
        hero.ZIndex=6
        outline(hero,"56FFF3",.02,1.6)
        local arrow=label(hero,"▲",0,0,21,21,15,"5CFFF1",Enum.Font.GothamBlack)
        arrow.Name="Heading"
        local goal=layer(window,"Waypoint",rel(.5,.5),off(17,17),"FFDA54",10,0,center)
        goal.Visible=false
        goal.ZIndex=5
        outline(goal,"102638",.02,1.7)
        local glyph=label(goal,"!",0,0,17,17,13,"11222C",Enum.Font.GothamBlack)
        local function project(x,z)
            local dx,dz=(x-w*.5),(z-h*.5)
            local dist=math.sqrt(dx*dx+dz*dz)
            if dist<.01 then dx,dz,dist=0,-1,1 end
            local cap=math.max(math.abs(dx)/(w*.5-12),math.abs(dz)/(h*.5-12))
            local factor=cap>1 and 1/cap or math.max(1,23/dist)
            local px,pz=w*.5+dx*factor,h*.5+dz*factor
            if px<33 and pz<33 then pz=33 end
            if px>w-39 and pz>h-33 then pz=h-33 end
            return px,pz,cap>1,math.deg(math.atan2(dx,-dz))
        end
        function u.track(pos,yaw)
            local x,z=w*.5-pos.X*ppm,h*.5-pos.Z*ppm
            surface.Position=off(x,z)
            arrow.Rotation=-math.deg(yaw)
            local p=u.current
            goal.Visible=p~=nil
            local gx,gz=-50,-50
            if p then
                local edge,heading
                gx,gz,edge,heading=project(x+p.x*ppm,z+p.z*ppm)
                goal.Position=off(gx,gz)
                glyph.Text=edge and "▲" or "!"
                glyph.Rotation=edge and heading or 0
            end
            for _,entry in icons do
                local px,pz=x+entry.p.x*ppm,z+entry.p.z*ppm
                local show=px>7 and px<w-7 and pz>7 and pz<h-7
                    and (px-w*.5)^2+(pz-h*.5)^2>18^2 and (px-gx)^2+(pz-gz)^2>16^2
                entry.m.Visible=show
                if show then entry.m.Position=off(px,pz) end
            end
        end
        return frame
    end
    for i,g in A.regions do
        local title=label(map,g.name.."  "..g.min.."–"..g.max,6+154*(i-1),4,151,24,14,g.color)
        title.BackgroundColor3=rgb("0B2232")
        title.BackgroundTransparency=.1
        title.ZIndex=3
    end
    local dots,guardBtns,miniBtns={},{},{}
    local function node(site,c,name,w,target)
        local b=button(map,"Target",name,0,0,w,w,c)
        b.AnchorPoint=center
        b.Position=at(site.x,site.z)
        b.TextColor3=rgb("102534")
        b.TextSize=math.min(15,w-4)
        outline(b,"132438",.1,1.7)
        b.Activated:Connect(function() set(target or site) end)
        return b
    end
    for i,site in A.marks do dots[i]=node(site,"FFF7D0","◆",17) end
    for i,g in A.guardians do
        miniBtns[i]=node(g,g.color,tostring(i),22)
        local b=button(bg,"Guardian"..i,"",514,89+(i-1)*48,304,42,"233F52")
        b.TextSize=16
        b.TextColor3=rgb(g.color)
        b.Activated:Connect(function() set(g) end)
        guardBtns[i]=b
    end
    local function pin(id,symbol,color,diameter,z)
        local p=layer(map,id,rel(.5,.5),off(diameter,diameter),color,30,0,center)
        p.ZIndex=z
        outline(p,"071827",0,2.5)
        local icon=label(p,symbol,0,0,diameter,diameter,diameter-6,"071827",Enum.Font.GothamBlack)
        local ring=layer(p,"Pulse",rel(.5,.5),off(37,37),color,40,1,center)
        outline(ring,color,.22,2)
        return p,icon,ring
    end
    local leader=layer(map,"Guide",rel(.5,.5),off(1,2),"FFDD49",1,0,center)
    leader.ZIndex=4
    local target,targetIcon=pin("Waypoint","!","FFDD49",23,5)
    local you,pointer,pulse=pin("You","▲","48FFF8",25,7)
    local tag=label(you,"YOU",-11,-26,47,20,14,"64FFFA",Enum.Font.GothamBlack)
    tag.BackgroundColor3=rgb("071827")
    local detail=button(map,"Zoom","3×",421,357,49,33,"0C263A")
    detail.ZIndex=8
    detail.Activated:Connect(function() u.zoom=u.zoom==1 and 3 or 1 end)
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
    local quest=button(bg,"Quest","!   Quest",514,408,145,42,"F5CD61")
    quest.TextColor3=rgb("101D2F")
    quest.Activated:Connect(function() set("quest") end)
    local clear=button(bg,"Clear","Clear marker",671,408,147,42)
    clear.Activated:Connect(function() set(nil) end)
    local gate=node({x=0,z=0},"FFDD6A","★",18,"trail")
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
        layout(quest,514,408,145,42,18,825,231,44)
        layout(clear,671,408,147,42,263,825,233,44)
    end
    local crown
    for _,site in A.items do if site.kind=="crown" then crown=site end end
    local function findGoal(s,units) -- Resolve only when the selected task changes or moves.
        local mode=u.target
        if mode=="quest" then
            local _,n=R.quest(s)
            if n==3 or n==5 and (s.hidden or s.ambush>0) then
                local prey={}
                for _,b in units do
                    if b.id<0 and not b.guard and not b.safe and b.rank<=s.rank and
                        (s.path~=3 or b.pos.Y<1) and (s.path==3 or s.path==5 or b.pos.Y>=-2) then
                        table.insert(prey,{x=b.pos.X,y=b.pos.Y,z=b.pos.Z,name="Hunt · "..R.paths[b.path].forms[b.rank]})
                    end
                end
                local animal=closest(s.pos,prey)
                if animal then return animal end
                local spawns={}
                for _,b in A.beasts do
                    if b.rank<=s.rank and (s.path~=3 or b.path==3) and (s.path==3 or s.path==5 or b.path~=3) then table.insert(spawns,b) end
                end
                local nest=closest(s.pos,spawns)
                if nest then return {x=nest.x,z=nest.z,name="Hunting grounds"} end
            elseif n==5 then
                local cover=s.path==3 and closest(s.pos,A.cover,true) or closest(s.pos,A.shrubs)
                if cover then return {x=cover.x,z=cover.z,y=cover.y,name=s.path==3 and "Sunken log" or "Thicket"} end
            elseif n==6 then return crown
            elseif n==7 then return A.guardians[s.path==3 and 3 or (s.path==4 and 2 or 1)]
            elseif n==2 and s.path==3 then
                if A.ground(s.pos.X,s.pos.Z)<-7 then return {x=s.pos.X,z=s.pos.Z,y=-7,name="Dive"} end
                return {x=-24,z=94,y=-7,name="Dive"}
            end
            mode=({[1]="food",[2]="water",[4]="mark"})[n] or "trail"
        end
        if mode=="trail" then return A.trails[s.path].gates[s.trail+1]
        elseif mode=="food" then
            local possible={}
            for i,site in A.items do
                local reachable=(s.path~=3 or site.y<0) and (s.path==3 or s.path==5 or site.y>=-2.8)
                if not u.empty[i] and reachable and R.edible(s.path,site.kind) then table.insert(possible,site) end
            end
            return closest(s.pos,possible)
        elseif mode=="water" then return closest(s.pos,banks)
        elseif mode=="mark" then
            local left={}
            for i,m in A.marks do
                if not R.maskHas(u.target=="quest" and s.seen or s.album.marks,i) and
                    (not m.depth or s.path==3 or s.path==5) then table.insert(left,m) end
            end
            return closest(s.pos,left,s.path==3)
        end
        return mode
    end
    function u.need(mode)
        if not u.target then return end
        if not u.restore then u.restore={target=u.target} end
        u.target=mode
        u.t=0
    end
    function u.sync(s,missing,units,yaw)
        if u.restore and (u.target=="food" and s.food>R.lowNeed or u.target=="water" and s.water>R.lowNeed) then
            if s.food<=R.lowNeed then u.target="food"
            elseif s.water<=R.lowNeed then u.target="water"
            else u.target=u.restore.target u.restore=nil end
            u.t=0
        end
        if u.target=="food" or u.target=="quest" then
            table.clear(u.empty)
            for _,i in missing do u.empty[i]=true end
        end
        if os.clock()>u.t or u.target=="trail" or s.quests~=u.quests then
            u.quests=s.quests
            u.current=findGoal(s,units)
            u.t=os.clock()+(u.target=="quest" and .19 or .45)
        end
        if not bg.Visible then return end
        local q=u.zoom
        u.x=math.clamp(s.pos.X,-A.X*(1-1/q),A.X*(1-1/q))
        u.z=math.clamp(s.pos.Z,-A.Z*(1-1/q),A.Z*(1-1/q))
        detail.Text=q==1 and "3×" or "1×"
        land.Size=rel(q,q)
        land.Position=at(0,0)
        local pos=at(s.pos.X,s.pos.Z)
        you.Position=rel(math.clamp(pos.X.Scale,.03,.97),math.clamp(pos.Y.Scale,.04,.96))
        tag.Position=off(math.clamp(-11,2-you.Position.X.Scale*478+12,478-you.Position.X.Scale*478-36),pos.Y.Scale<.18 and 30 or -26)
        pointer.Rotation=-math.deg(yaw)
        local width=40+5*math.sin(os.clock()*5)
        pulse.Size=off(width,width)
        target.Visible=u.current~=nil
        leader.Visible=false
        if u.current then
            local pos=at(u.current.x,u.current.z)
            local x,z=pos.X.Scale*478,pos.Y.Scale*398
            local ux,uz=you.Position.X.Scale*478,you.Position.Y.Scale*398
            local dx,dz=x-ux,z-uz
            local len=math.sqrt(dx*dx+dz*dz)
            local outside=x<14 or x>464 or z<15 or z>383
            if len<49 then
                -- Near the player a pin would be covered by YOU. Offset the
                -- callout along the bearing, with a line back to its real site.
                if len<1 then dx,dz,len=1,0,1 end
                local nx,nz=ux+dx/len*54,uz+dz/len*54
                if nx<20 or nx>458 then nx=ux+(ux<239 and 47 or -47) end
                if nz<43 or nz>380 then nz=uz+(uz<199 and 48 or -48) end
                leader.Position=off((x+nx)/2,(z+nz)/2)
                leader.Size=off(math.sqrt((nx-x)^2+(nz-z)^2),2)
                leader.Rotation=math.deg(math.atan2(nz-z,nx-x))
                leader.Visible=true
                x,z=nx,nz
            end
            if x>401 and z>338 then z=337 end
            target.Position=off(math.clamp(x,16,462),math.clamp(z,16,382))
            targetIcon.Text=outside and "▲" or "!"
            targetIcon.Rotation=outside and math.deg(math.atan2(dx,-dz)) or 0
        end
        local n=count(s.album.marks,#A.marks)
        tally.Text="Places  "..n.."/"..#A.marks.."    •    Trophies  "..count(s.album.medals,3).."/3    •    Forms  "..count(s.album.forms,5).."/5    •    Spirits  "..count(s.album.trails,5).."/5"
        for i,g in A.guardians do
            miniBtns[i].Position=at(g.x,g.z)
            local cooldown=s.gates[i]
            local earned=R.maskHas(s.album.medals,i)
            guardBtns[i].Text=i.."    "..g.name.."   ·   "..(cooldown>0 and cooldown.." s" or g.site)..(earned and "   ✓" or "")
            miniBtns[i].Text=earned and "✓" or tostring(i)
        end
        for i,d in dots do
            local m=A.marks[i]
            d.Position=at(m.x,m.z)
            local visited=R.maskHas(s.album.marks,i)
            d.Text=visited and "✓" or "◆"
            d.BackgroundColor3=rgb(visited and "84F6AF" or "FFF7D0")
        end
        local route=A.trails[s.path]
        local nextGate=route.gates[s.trail+1]
        gate.Visible=nextGate~=nil
        if nextGate then gate.Position=at(nextGate.x,nextGate.z) end
        trail.Text=nextGate and "Trail  "..s.trail.."/"..#route.gates or route.spirit.."  ✓"
        taskLabel.Text="!   "..R.quest(s).."\n"..(u.guide(s,yaw) or "Choose a marker on the map")
    end
    function u.guide(s,yaw)
        local site=u.current
        if not site then return nil end
        local x,z=site.x-s.pos.X,site.z-s.pos.Z
        local dist=math.floor(math.sqrt(x*x+z*z))
        local dir=math.deg(math.atan2(x,-z)+yaw)
        local desc=site.site or site.name or (site.kind and R.food[site.kind].name) or (u.target=="trail" and A.trails[s.path].name or "Water")
        local y=site.depth or site.y
        if y and dist<26 and math.abs(y-s.pos.Y)>3.4 then
            return desc..(y<s.pos.Y and "   ↓ Down" or "   ↑ Up"),dir
        end
        return desc.."  ·  "..dist,dir
    end
    return u
end
