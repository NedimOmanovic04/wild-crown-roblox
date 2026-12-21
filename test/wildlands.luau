-- Regression tests for targeting, cover, motion-based attacks and the amphibious route.
local R=require("../src/Rules")
local A=require("../src/Atlas")
local V=require("@lune/roblox").Vector3
local v,zero=V.new,V.new()
local N,S,E,W=v(0,0,-1),v(0,0,1),v(1,0,0),v(-1,0,0)
local Motion=require("../src/Motion")
local M=Motion(A,R,V)
local Sim=require("../src/Simulation")(R,V,A,Motion,require("../src/Combat"))
local world,events
local function reset()
    events={}
    world=Sim.new(function(a,name,value) events[name]=value or true end)
end
local function add(id,path,rank,x,z)
    local a=world:add(id,path,"test",rank,id<0 and v(x,0,z) or nil)
    a.pos=M.birth(path,x,z)
    a.safe=0
    return a
end
local function play(a,ticks,move,lift,sprint,aim,attack)
    for _=1,ticks do
        world:input(a,move or zero,lift or 0,sprint,attack,false,aim)
        world:step(1/30)
    end
end
local function behavior()
    reset()
    local herb=add(1,2,7,-146,155)
    local prey=add(-1,2,1,-146,145)
    play(herb,10)
    assert(prey.intent=="Roam" and not prey.fleeFrom)
    local cat=add(2,1,2,-146,155)
    play(herb,9)
    assert(prey.intent=="Flee" and prey.fleeFrom==cat.id)
    reset()
    local fish=add(1,3,4,-24,94)
    local smaller=add(-1,3,2,-24,84)
    play(fish,6)
    assert(smaller.intent=="Flee" and smaller.fleeFrom==fish.id and smaller.pos.Z<84)
    reset()
    local neutral=add(1,2,4,-146,163)
    local mouse=add(-1,1,1,-146,139)
    local fox=add(-2,1,3,-146,150)
    play(neutral,6)
    assert(mouse.fleeFrom==fox.id)
    reset()
    local player=add(1,1,2,-146,155)
    local predator=add(-1,1,3,-146,150)
    play(player,3,N)
    assert(predator.intent=="Hunt" and predator.windup and player.hp==R.health(player))
    play(player,15)
    assert(player.hp<R.health(player))
end
local function safeStart()
    reset()
    local bird=world:add(1,4,"Bird",1)
    local x,z=bird.pos.X,bird.pos.Z
    local cat=add(-1,1,2,x+2,z)
    play(bird,465)
    assert(bird.startPos and bird.safe<world.time and bird.hp==R.health(bird))
    assert(cat.intent~="Hunt" and not cat.windup)
    local rival=add(2,4,2,x,z+2)
    world:action(rival,"attack")
    assert(bird.hp<R.health(bird),"No extra PvP protection")
    play(bird,1,N)
    assert(not bird.startPos)
    world:fallen(bird,"Cat")
    play(bird,120)
    assert(bird.startPos and not bird.dead)
    world:action(bird,"attack")
    assert(not bird.startPos,"Attacking must release protection")
end
local function hiding()
    reset()
    local c=A.shrubs[1]
    local a=add(1,1,2,c.x,c.z)
    local b=add(2,1,4,c.x+10,c.z)
    play(a,2,E)
    assert(a.hidden and a.bush==1 and not world:canSee(b,a))
    play(a,1,E,0,true)
    assert(not a.hidden and world:canSee(b,a))
    play(a,2)
    assert(a.hidden)
    world:action(a,"attack")
    play(a,5)
    assert(not a.hidden and a.reveal>world.time)
    a.pos=M.birth(1,c.x+c.r+1,c.z)
    play(a,40)
    assert(not a.hidden and not a.bush)
end
local function dashDamage()
    local function attack(mode)
        reset()
        local a=add(1,1,3,-146,155)
        play(a,15,mode=="stand" and zero or N,0,mode~="walk",mode=="back" and S or N)
        local victim=add(2,2,3,a.pos.X,a.pos.Z+(mode=="back" and 3 or -3))
        local hp=victim.hp
        world:action(a,"attack")
        assert(a.runDist==0)
        return hp-victim.hp
    end
    local walk=attack("walk")
    assert(walk>0 and attack("stand")==walk and attack("back")==walk)
    local charged=attack("sprint")
    assert(charged>1.4*walk and events.charge)
    reset()
    local a=add(1,1,2,-170,78)
    play(a,45,W,0,true,W)
    assert(a.runDist==0 and a.pos.X> -180,"wall charge")
    reset()
    local bird=add(1,4,4,53,220)
    play(bird,36,zero,1,false,N)
    play(bird,29,zero,-1,false,N)
    local other=add(2,4,4,53,217)
    local hp=other.hp
    world:action(bird,"attack")
    assert(events.dive and hp-other.hp>R.power(bird)*1.7 and bird.drop==0,tostring(bird.pos).." / "..tostring(other.pos).." dmg "..(hp-other.hp).." drop "..bird.drop)
    print("Hits: walk",walk,"sprint",charged,"bird base",R.power(bird),"dive",hp-other.hp)
end
local function wetlands()
    reset()
    local pad=A.pads[1]
    local frog=add(1,5,1,pad.x,pad.z)
    play(frog,5)
    world:action(frog,"jump")
    play(frog,12)
    assert(frog.pos.Y>8,"frog jump")
    play(frog,30)
    assert(frog.grounded and math.abs(frog.pos.Y-pad.top)<.04 and not frog.swimming,"lily landing")
    play(frog,20,E)
    assert(frog.swimming and frog.pos.Y<0,"leave pad")
    reset()
    local croc=add(1,5,6,-15,168)
    play(croc,12,zero,-1,false,S)
    assert(croc.hidden and croc.diving and croc.pos.Y< -3.5,"hide underwater")
    local b=add(2,2,6,-15,184)
    local hp=b.hp
    world:action(croc,"skill")
    play(croc,19,zero,0,false,S)
    assert(events.catch and hp-b.hp>2*R.power(croc) and b.stun>world.time and R.maskHas(croc.missions,5),
        "shore catch "..tostring(croc.pos).." prey "..tostring(b.pos))
    play(croc,29,S)
    assert(not croc.swimming and croc.pos.Y>0,"climb ashore")
    play(croc,60,N)
    assert(croc.swimming,"swim again")
    reset()
    local m=A.marks[13]
    local diver=add(1,5,6,m.x,m.z)
    play(diver,150,zero,-1)
    assert(diver.pos.Y< -35 and diver.diving and R.maskHas(diver.book.marks,13))
    world:action(diver,"skill")
    assert(events.surface and diver.dash==0 and diver.skillAt==0)
    play(diver,167,zero,1)
    assert(not diver.diving and diver.pos.Y>=-1)
end
local function duel(dodge)
    reset()
    local cat=add(1,1,2,-146,155)
    local fox=add(-1,1,3,-146,150)
    local evade=0
    local dir=zero
    for frame=1,480 do
        local toward=M.unit(M.flat(fox.pos-cat.pos))
        if dodge and fox.windup and frame>evade then
            evade=frame+13
            dir=-fox.windup.dir
        end
        local moving=frame<=evade
        local approach=(cat.pos-fox.pos).Magnitude>4 and toward or zero
        play(cat,1,moving and dir or approach,0,moving,toward,true)
        if cat.dead or fox.dead then break end
    end
    print(dodge and "Dodge" or "Rush","cat HP",cat.hp,"fox HP",fox.hp)
    return cat.dead~=nil,fox.dead~=nil
end
local function skillGap()
    local lost=duel(false)
    local _,won=duel(true)
    assert(lost and won,"side-stepping telegraphed attacks should change the outcome")
end
local failures=0
for _,entry in {{"predator recognition",behavior},{"first move and respawn",safeStart},{"bush stealth",hiding},{"motion damage",dashDamage},
    {"lilies, deep water and shore catch",wetlands},{"rank gap",skillGap}} do
    local ok,err=pcall(entry[2])
    if not ok then failures+=1 end
    print(ok and "PASS" or "FAIL",entry[1],err or "")
end
assert(failures==0,"Wildlands checks failed: "..failures)
