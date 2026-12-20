local Players=game:GetService("Players")
local Store=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
Players.CharacterAutoLoads=false

local R=require(Store:WaitForChild("Rules"))
local Simulation=require(script.Parent.Simulation)(R,Vector3)
local wire=Store:WaitForChild("Wild")
local sessions={}
local byId={}
local counter=0
local sim=Simulation.new(function(a,...)
    local p=byId[a.id]
    if p then wire:FireClient(p,"effect",...) end
end)
sim:populate()

local function join(p)
    if sessions[p] then return end
    counter+=1
    sessions[p]={id=counter,profiles={},tokens=40,lastChange=-10}
    byId[counter]=p
end
Players.PlayerAdded:Connect(join)
for _,p in Players:GetPlayers() do join(p) end
Players.PlayerRemoving:Connect(function(p)
    local s=sessions[p]
    if s then
        sim.units[s.id]=nil
        byId[s.id]=nil
        sessions[p]=nil
    end
end)

local function legal(n)
    return type(n)=="number" and n>=-1.01 and n<=1.01
end

wire.OnServerEvent:Connect(function(player,kind,key,x,y,sprint,held)
    local s=sessions[player]
    if not s or s.tokens<1 then return end
    s.tokens-=1
    local a=sim.units[s.id]
    if kind=="choose" then
        if a or not (key==1 or key==2 or key==3 or key==4) or sim.time-s.lastChange<0.6 then return end
        local new=sim:add(s.id,key,player.DisplayName,1,nil,s.profiles[key])
        new.kills=s.kills or 0
        s.lastChange=sim.time
    elseif a then
        if kind=="move" then
            if legal(key) and legal(x) and legal(y) then
                sim:input(a,Vector3.new(key,0,x),y,sprint==true,held==true)
            end
        elseif kind=="menu" then
            if a.dead or sim.time-a.lastHit<3 and a.hp<R.health(a) then
                wire:FireClient(player,"effect","wait")
                return
            end
            s.profiles[a.path]={mods=a.mods,points=a.points}
            s.kills=a.kills
            sim.units[s.id]=nil
            wire:FireClient(player,"menu")
        elseif kind=="attack" or kind=="skill" or kind=="jump" or kind=="up" then
            sim:action(a,kind,key)
        end
    end
end)

local function replicate()
    local list,empty={},{}
    for _,b in sim.units do
        if not b.dead then
            table.insert(list,{
                id=b.id,path=b.path,rank=b.rank,name=b.name,pos=b.pos,dir=b.dir,
                hp=math.ceil(b.hp),max=R.health(b),safe=b.safe>sim.time,
                moving=b.moving,swings=b.swings,casts=b.casts,hits=b.hits,
            })
        end
    end
    for i,spark in sim.sparks do
        if spark.ready>sim.time then table.insert(empty,i) end
    end
    for p,s in sessions do
        local a=sim.units[s.id]
        if a then
            local status={
                id=s.id,path=a.path,rank=a.rank,xp=a.xp,points=a.points,mods=a.mods,kills=a.kills,
                energy=math.floor(a.energy),respawn=a.dead and a.dead-sim.time or 0,
                shield=math.max(0,a.safe-sim.time), cooldown=math.max(0,a.skillAt-sim.time),
                health=math.ceil(a.hp),max=R.health(a),
            }
            wire:FireClient(p,"state",status,list,empty)
        end
    end
end

local tickTime,packTime=0,0
Run.Heartbeat:Connect(function(dt)
    for _,s in sessions do s.tokens=math.min(40,s.tokens+dt*28) end
    tickTime+=math.min(0.2,dt)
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
