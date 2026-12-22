local V=require("@lune/roblox").Vector3
local R=require("../src/Rules")
local A=require("../src/Atlas")
local Motion=require("../src/Motion")
local M=Motion(A,R,V)
local Sim=require("../src/Simulation")(R,V,A,Motion,require("../src/Combat"))
local v,zero=V.new,V.new()
local N,S,E,W=v(0,0,-1),v(0,0,1),v(1,0,0),v(-1,0,0)
local world,events
local function reset()
    events={}
    world=Sim.new(function(a,e,x) events[e]=(events[e] or 0)+1 end)
end
local function add(path,id,rank,x,z)
    local a=world:add(id or 1,path,"player",rank)
    if x then a.pos=M.birth(path,x,z) end
    return a
end
local function go(a,t,dir,lift,sprint,fight,drink)
    for _=1,math.round(t*30) do
        if a then world:input(a,dir or zero,lift or 0,sprint,fight,drink) end
        world:step(1/30)
    end
end
local function close(a,b,epsilon) return math.abs(a-b)<(epsilon or .15) end
local function firstSteps()
    for path=1,5 do
        reset()
        world:populate()
        local a=add(path)
        go(a,.1)
        assert(a.xp==0 and a.hp==R.health(a))
        go(a,2.6,N)
        assert(a.rank==1 and a.xp>=35,"first trail "..path.." got "..a.xp)
        world:award(a,206)
        assert(a.rank==3,"old curve skipped")
        world:award(a,4399-235-a.xp)
        assert(a.rank==7 and a.xp==1459)
        world:award(a,1)
        assert(a.rank==8 and a.points==4 and R.maskHas(a.book.forms,path))
        world:action(a,"up",4)
        assert(a.mods[4]==1 and a.energy>110)
        local before=R.progress(a)
        world:fallen(a,"test")
        go(a,3.1)
        world:award(a,R.costs[7])
        assert(a.rank==8 and R.progress(a)==before)
        world:award(a,20000)
        for j=1,4 do for _=1,7 do world:action(a,"up",j) end end
        assert(a.points==0 and a.mods[4]==5 and R.energy(a)==210)
    end
end
local function needs()
    reset()
    local a=add(1)
    go(a,1,N)
    assert(a.energy>98.9 and a.energy<100)
    go(a,6,E,0,true)
    assert(a.energy<7 and a.tired)
    go(a,4)
    assert(not a.tired and a.energy>75)
    a.rank=5
    a.food=.01
    go(a,.1)
    assert(a.dead and a.rank==1 and a.cause=="Hunger")
    go(a,3.25)
    assert(a.hp>0 and a.food>99)
    a.rank=6
    a.water=.01
    go(a,.1)
    assert(a.dead and a.rank==1 and a.cause=="Thirst")
    go(a,3.1)
    a.pos=M.birth(1,-15,182)
    a.water=14
    go(a,1,zero,0,false,false,true)
    assert(close(a.water,39) and a.drinking and not R.maskHas(a.missions,2))
    go(a,.5)
    assert(close(a.water,38.755) and not a.drinking)
    go(a,3,zero,0,false,false,true)
    assert(a.water==100 and R.maskHas(a.missions,2) and not a.drinking)
    a.food=40
    a.pos=M.birth(1,-146,135)
    go(a,.16)
    assert(a.food>69 and R.maskHas(a.missions,1))
end
local function drinking()
    for _,path in {1,2,4,5} do
        reset()
        local a=add(path)
        a.foodAt=math.huge
        a.pos=M.birth(path,-15,182)
        if path==4 then a.pos=v(-15,1.55,182) end
        a.water=25.1
        go(a,.7)
        assert(events.need==1 and a.canDrink,"water warning path "..path)
        local start=a.water
        for tick=1,45 do
            go(a,1/30,zero,0,false,false,true)
            assert(close(a.water,start+tick*25/30,.001),"drink rate "..path)
        end
        assert(not events.water and a.drinking and not a.thirstWarn)
        go(a,.1,N,0,false,false,true)
        assert(not a.drinking and a.water<start+37.5,"movement must interrupt")
        a.water=7
        go(a,.5)
        assert(events.need==2,"warning after partial recovery")
        go(a,5,zero,0,false,false,true)
        assert(events.water==1 and a.water==100 and not a.drinking and R.maskHas(a.missions,2))
        go(a,.5,zero,0,false,false,true)
        assert(events.water==1,"no repeated completion sound")
    end
    reset()
    local a=add(1)
    a.foodAt=math.huge
    a.water=10
    go(a,1,zero,0,false,false,true)
    assert(a.water<10 and not a.canDrink and not a.drinking,"cannot drink on dry land")
    a.pos=M.birth(1,-15,182)
    a.stun=world.time+1
    go(a,.5,zero,0,false,false,true)
    assert(not a.drinking and a.water<9.5,"cannot drink while stunned")
    for _,path in {3,5} do
        reset()
        local swimmer=add(path)
        swimmer.pos=v(-24,-7,94)
        swimmer.water=18
        if path==5 then swimmer.diving=true end
        go(swimmer,1)
        assert(close(swimmer.water,30) and not events.need and not swimmer.drinking,"auto water "..path)
    end
end
local function journey()
    reset()
    local a=add(1,1,1,-181,-53)
    go(a,2.61,E)
    assert(a.pos.Y>=7.5 and not a.swimming,"bridge "..tostring(a.pos))
    go(a,3,E)
    assert(a.pos.X> -96 and a.pos.Y>4)
    a.pos=M.birth(1,-179,-35)
    go(a,2.3,E)
    assert(a.swimming and a.pos.Y<0,"swimming "..tostring(a.pos))
    go(a,4.8,E)
    assert(a.pos.X> -112 and not a.swimming,"exit swim "..tostring(a.pos))
    a.pos=M.birth(1,-146,78)
    go(a,3,W)
    assert(a.pos.X> -179,"trunk collision")
    a.pos=M.birth(1,33,-109)
    go(a,1.25,N)
    assert(a.pos.Z> -120 and a.pos.Y<9,"walked through cliff "..tostring(a.pos))
    world:action(a,"jump")
    go(a,.54,N)
    assert(a.pos.Y>=11.9,"jump failed "..tostring(a.pos))
    for step=1,140 do
        go(a,.1,N,1)
        if a.pos.Z< -197 then break end
    end
    assert(a.pos.Y>=59 and world.gates[2] and world.gates[2].boss,"summit climb "..tostring(a.pos))
    reset()
    local b=add(2,1,4,-276,123)
    go(b,2.2,N)
    assert(world.gates[1].boss and b.pos.Z<96)
    reset()
    local f=add(3,1,3,-138,-77)
    go(f,2.8,S)
    assert(f.pos.Z> -37 and f.pos.Y<0,"fish bridge "..tostring(f.pos))
    f.pos=M.birth(3,-15,168)
    go(f,1,S)
    assert(f.pos.Z<181,"fish walks on dry ground")
    reset()
    local bird=add(4)
    go(bird,2,zero,1)
    assert(bird.pos.Y>30)
    go(bird,4,zero,-1)
    assert(bird.pos.Y<12 and bird.pos.Y>A.ground(bird.pos.X,bird.pos.Z))
end
local function ambush()
    reset()
    local fish=add(3,1,3,-15,168)
    local prey=add(1,2,2,-15,182)
    prey.water=45 -- A full animal no longer performs a drinking animation.
    fish.safe,prey.safe=0,0
    fish.dir=S
    local hp=prey.hp
    local orig=fish.pos
    world:action(fish,"jump")
    assert(fish.leap,"breach")
    for _=1,16 do
        world:input(prey,zero,0,false,false,true)
        world:step(1/30)
    end
    assert(prey.drinking and fish.pos.Y>1.3 and fish.pos.Z>=179,"leap arc "..tostring(fish.pos))
    world:action(fish,"attack")
    assert(prey.hp<hp-R.power(fish)*2 and events.ambush)
    go(fish,.8)
    assert(not fish.leap and (orig-fish.pos).Magnitude<.5)
    reset()
    fish=add(3,1,2,-40,165)
    local other=add(3,2,1,-39,158)
    go(fish,.82)
    assert(fish.hidden and not world:canSee(other,fish))
    go(fish,.22,N)
    assert(not fish.hidden and world:canSee(other,fish))
    local bush=A.shrubs[1]
    reset()
    local sneaky=add(2,1,1,bush.x,bush.z)
    go(sneaky,1)
    assert(sneaky.hidden)
end
local function powers()
    for k=1,5 do
        reset()
        local x,z=k==3 and -24 or -141,k==3 and 142 or 150
        local a=add(k,1,8,x,z)
        local b=add(k,2,8,x+6,z)
        b.safe=0
        local hp=b.hp
        a.dir=E
        world:action(a,"skill")
        world:action(a,"skill")
        assert(a.casts==1,"power "..k)
        go(a,2.3)
        assert(b.hp<hp and not a.dead,"power missed "..k)
        if k==3 then assert((a.pos-b.pos).Magnitude<2) end
        world:action(a,"second")
        assert(a.casts==2)
        if k==1 then assert(a.rush>world.time) go(a,.28,E) assert(b.dead or b.hp<hp-130)
        elseif k==2 then assert(a.armor>world.time)
        elseif k==3 then go(a,.5) assert((a.pos-b.pos).Magnitude>5)
        elseif k==5 then go(a,.84) assert(b.dead or b.hp<hp-70)
        else
            a.hp=3
            world:action(b,"attack")
            assert(not a.dead and a.hp>60 and a.revive==0)
        end
    end
end
local function guards()
    for k,g in A.guardians do
        reset()
        local p=add(k==3 and 3 or 1,1,6,g.x,g.z+5)
        local ally=add(k==3 and 3 or 2,2,6,g.x+1,g.z+5)
        p.safe,ally.safe=0,0
        p.pos=v(g.x,g.y,g.z+5)
        ally.pos=v(g.x+1,g.y,g.z+5)
        go(p,.4)
        local b=world.gates[k].boss
        assert(b and b.life>g.life and b.hp>900)
        local before=p.hp
        go(p,2.48)
        assert(next(world.fields) and p.hp==before,"missing windup")
        go(p,1.4)
        assert(p.hp<before,"guardian strike "..k)
        -- Fight shoulder to shoulder. Even a nearer teammate must be safe.
        p.pos=v(g.x,g.y,g.z+4.5)
        ally.pos=v(g.x+1,g.y,g.z+4.5)
        assert(world:truce(p) and world:truce(ally))
        local old=ally.hp
        world:action(p,"attack")
        assert(ally.hp==old and b.hp<b.life)
        go(p,.55)
        for _=1,125 do
            for _,a in {p,ally} do
                a.hp=R.health(a)
                local delta=M.flat(b.pos-a.pos)
                a.dir=M.unit(delta)
                world:input(a,delta.Magnitude>5 and a.dir or zero,0,false,true,false)
                world:action(a,"attack")
            end
            if b.dead then break end
            go(nil,.35)
            if b.dead then break end
        end
        for _,a in {p,ally} do world:input(a,zero,0,false,false,false) end
        assert(b.dead and b.enraged and world.gates[k].cool and events.phase,"phase "..k)
        assert(R.maskHas(p.book.medals,k) and R.maskHas(ally.book.medals,k),"shared reward "..k)
        assert(world:truce(p))
        go(p,5.3)
        assert(not world:truce(p))
        -- The guardian can knock players well beyond melee range.
        p.pos=ally.pos+v(1,0,0)
        local health=ally.hp
        world:action(p,"attack")
        assert(ally.hp<health,"PvP did not resume "..k.." "..tostring(p.pos).." "..tostring(ally.pos).." "..tostring(ally.safe).." "..tostring(world.time))
    end
end
local checks={{"all paths, XP and upgrades",firstSteps},{"survival and fatigue",needs},{"progressive drinks, warnings and auto hydration",drinking},{"traversal",journey},{"ambush and cover",ambush},{"powers",powers},{"guardian encounters",guards}}
local failures=0
for _,case in checks do
    local ok,why=pcall(case[2])
    print(ok and "PASS" or "FAIL",case[1],why or "")
    if not ok then failures+=1 end
end
assert(failures==0,"Failed checks "..failures)
