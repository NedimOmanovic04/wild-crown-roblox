local V=require("@lune/roblox").Vector3
local R=require("../src/Rules")
local Sim=require("../src/Simulation")(R,V)
local world=Sim.new()
world:populate()
local function advance(t)
    for i=1,math.round(30*t) do world:step(1/30) end
end
for i=1,4 do
    local a=world:add(i,i,"test")
    advance(.1)
    assert(a.xp==0,"unexpected XP on spawn "..i)
    for j=1,15 do
        world:input(a,V.new(0,0,-1),0,false,false)
        advance(0.1)
    end
    assert(a.rank==2 and a.xp==(i==2 and 6 or 0),"first trail "..i)
    world:award(a,220)
    assert(a.rank==6 and a.points>=1)
    world:upgrade(a,1)
    assert(a.mods[1]==1 and a.hp==R.health(a))
    world:action(a,"skill")
    world:action(a,"skill")
    assert(a.casts==1)
    world:award(a,2000)
    for j=1,6 do world:upgrade(a,2) end
    assert(a.mods[2]==5)
    for _=1,90 do
        world:input(a,V.new(1,0,1),-1,true,false)
        advance(0.1)
    end
    if i==3 then
        assert((a.pos*V.new(1,0,1)-V.new(R.lakeX,0,R.lakeZ)).Magnitude<=R.lakeRadius)
    else
        assert(a.pos.Magnitude<R.radius+3)
    end
end
world=Sim.new()
local a=world:add(1,1,"hunter")
local b=world:add(2,1,"prey")
world:award(a,250)
world:award(b,205)
world:upgrade(b,1)
world:action(a,"attack")
assert(b.hp==R.health(b))
advance(6.1)
world:action(a,"attack")
assert(b.hp==R.health(b)-R.power(a))
world:action(a,"attack")
assert(b.hits==1)
for i=1,5 do advance(0.55) world:action(a,"attack") end
assert(b.dead~=nil and a.kills==1 and b.rank==5)
advance(3.2)
assert(not b.dead and b.hp==R.health(b) and b.mods[1]==1 and b.safe>world.time)
world=Sim.new()
world:populate()
for j=1,12 do world:add(j,j%4+1,"bot test") end
math.randomseed(111)
for _=1,300 do
    for j=1,12 do
        local actor=world.units[j]
        world:input(actor,V.new(math.random()-0.5,0,math.random()-0.5),0,true,true)
        world:action(actor,"skill")
    end
    advance(0.1)
end
print("PASS: starter paths, XP, boss limits, PvP, respawn, AI and 12 simultaneous inputs")
