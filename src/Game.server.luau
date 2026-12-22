local Players=game:GetService("Players")
local Store=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
Players.CharacterAutoLoads=false
local R=require(Store:WaitForChild("Rules"))
local A=require(Store:WaitForChild("Atlas"))
local Journal=require(script.Parent.Journal)
local Simulation=require(script.Parent.Simulation)(R,Vector3,A,require(script.Parent.Motion),require(script.Parent.Combat))
local wire=Store:WaitForChild("Wild")
local sessions,byId={},{}
local counter=0
local records
-- A local .rbxl is always offline with respect to player records.
if not Run:IsStudio() and game.GameId>0 then
    records=game:GetService("DataStoreService"):GetDataStore("WildCrownAlbum_1")
end
local sim=Simulation.new(function(a,...)
    local p=byId[a.id]
    if p then wire:FireClient(p,"effect",...) end
end)
sim:populate()
local shop=require(script.Parent.Shop)(sim,wire,sessions,byId,records~=nil)
local function join(p)
    if sessions[p] then return end
    counter+=1
    local s={id=counter,profiles={},tokens=45,lastChange=-10,book=Journal.merge()}
    sessions[p]=s
    byId[counter]=p
    shop.join(p,s)
    if records then
        task.spawn(function()
            local old=Journal.read(records,p.UserId)
            if sessions[p]~=s then return end
            local merged=Journal.merge(s.book,old)
            for k,val in merged do s.book[k]=val end
            wire:FireClient(p,"journal",s.book)
        end)
    end
end
Players.PlayerAdded:Connect(join)
for _,p in Players:GetPlayers() do join(p) end
local pending=0
local function leave(p)
    local s=sessions[p]
    if not s then return end
    sim:remove(s.id)
    byId[s.id],sessions[p]=nil,nil
    pending+=1
    Journal.save(records,p.UserId,s.book)
    pending-=1
end
Players.PlayerRemoving:Connect(leave)
if records then
    game:BindToClose(function()
        for p in sessions do task.spawn(leave,p) end
        while pending>0 or shop.pending>0 do task.wait(.15) end
    end)
end
local function legal(n)
    return type(n)=="number" and n>=-1.01 and n<=1.01
end
wire.OnServerEvent:Connect(function(player,kind,key,x,y,sprint,held,drink,yaw)
    local s=sessions[player]
    if not s or s.tokens<1 then return end
    s.tokens-=1
    local a=sim.units[s.id]
    if kind=="journal" then
        wire:FireClient(player,"journal",s.book)
        shop.sync(player,s)
    elseif kind=="buy" or kind=="use" or kind=="equip" then
        shop.act(player,s,a,kind,key)
    elseif kind=="choose" then
        if a or not (key==1 or key==2 or key==3 or key==4 or key==5) or sim.time-s.lastChange<.5 then return end
        local fresh=sim:add(s.id,key,player.DisplayName,1,nil,s.profiles[key],s.book)
        fresh.kills=s.kills or 0
        shop.sync(player,s)
        s.lastChange=sim.time
    elseif a then
        if kind=="move" then
            if legal(key) and legal(x) and legal(y) then
                local aim
                if type(yaw)=="number" and math.abs(yaw)<7 then aim=Vector3.new(-math.sin(yaw),0,-math.cos(yaw)) end
                sim:input(a,Vector3.new(key,0,x),y,sprint==true,held==true,drink==true,aim)
            end
        elseif kind=="menu" then
            if a.dead or sim.time-a.lastFight<3 then wire:FireClient(player,"effect","wait") return end
            s.profiles[a.path]=sim:record(a)
            s.kills=a.kills
            sim:remove(s.id)
            wire:FireClient(player,"menu",s.book)
        else
            sim:action(a,kind,key)
        end
    end
end)
local function remaining(t) return math.max(0,t-sim.time) end
local function packet(b)
    return {
        id=b.id,path=b.path,rank=b.rank,name=b.name,pos=b.pos,dir=b.dir,guard=b.guard,
        hp=math.ceil(b.hp),max=R.health(b),safe=b.safe>sim.time,moving=b.moving,
        swings=b.swings,casts=b.casts,hits=b.hits,rage=b.enraged,drink=b.drinking or nil,
        hidden=b.hidden or nil,swim=b.swimming or nil,leap=(b.leap and true) or nil,breach=b.breachCount,
        climb=b.climbing or nil,armor=b.armor>sim.time or nil,rush=b.rush>sim.time or nil,
        phoenix=b.revive>sim.time or nil,medals=b.book.medals>0 and b.book.medals or nil,
        windup=b.windup~=nil,flight=b.path==4 and b.lift or nil,lunging=b.dash>sim.time,
        spirit=not b.bot and R.maskHas(b.book.trails or 0,b.path) or nil,
    }
end
local function replicate()
    if not next(sim.players) then return end
    local cache,empty,fields,cool={},{},{},{}
    for i,t in sim.ready do if t>sim.time then table.insert(empty,i) end end
    for i,g in A.guardians do
        local gate=sim.gates[i]
        cool[i]=gate and gate.cool and math.ceil(remaining(gate.cool)) or 0
    end
    for id,f in sim.fields do
        table.insert(fields,{id=id,owner=f.owner.id,enemy=f.owner.guard,kind=f.kind,pos=f.pos,r=f.r,
            inner=f.inner,delay=remaining(f.next),duration=f.duration,age=sim.time-f.started,
            count=f.left,dir=f.dir,source=f.owner.pos})
    end
    for p,s in sessions do
        local a=sim.players[s.id]
        if a then
            local list={}
            for id,b in sim.units do
                if sim:canSee(a,b) then
                    cache[id]=cache[id] or packet(b)
                    table.insert(list,cache[id])
                end
            end
            local status={
                id=s.id,path=a.path,rank=a.rank,xp=a.xp,points=a.points,mods=a.mods,kills=a.kills,pos=a.pos,
                energy=math.floor(a.energy),limit=R.energy(a),respawn=a.dead and remaining(a.dead) or 0,cause=a.cause,
                shield=remaining(a.safe),cooldown=remaining(a.skillAt),other=remaining(a.otherAt),jump=remaining(a.leapAt),
                health=math.ceil(a.hp),max=R.health(a),food=math.ceil(a.food),water=a.water,tired=a.tired,
                canDrink=a.canDrink,drinking=a.drinking,holdingDrink=a.holdDrink,swim=a.swimming,climb=a.climbing,hidden=a.hidden,
                bush=a.bush,
                diving=a.diving,cover=a.inCover,ambush=remaining(a.ambush),album=s.book,quests=a.missions,seen=a.seen,
                boss=sim:bossInfo(a),gates=cool,truce=remaining(a.truceUntil or 0),trail=a.trail,
            }
            wire:FireClient(p,"state",status,list,empty,fields)
        end
    end
end
local tickTime,packTime=0,0
Run.Heartbeat:Connect(function(dt)
    for _,s in sessions do s.tokens=math.min(45,s.tokens+dt*31) end
    tickTime+=math.min(.2,dt)
    while tickTime>=1/30 do
        sim:step(1/30)
        tickTime-=1/30
    end
    packTime+=dt
    if packTime>=1/15 then
        packTime%=1/15
        replicate()
    end
end)
