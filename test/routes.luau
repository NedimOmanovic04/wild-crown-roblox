local rb=require("@lune/roblox")
local V=rb.Vector3
local R=require("../src/Rules")
local A=require("../src/Atlas")
local Motion=require("../src/Motion")
local M=Motion(A,R,V)
local Sim=require("../src/Simulation")(R,V,A,Motion,require("../src/Combat"))
local v=V.new
local fails=0
local function check(test,label)
    if not test then print("FAIL",label) fails+=1 end
end
local function run(s,a,dir,seconds,up)
    for _=1,math.ceil(seconds*30) do
        s:input(a,dir,up or 0,false,false,false)
        s:step(1/30)
    end
end
for i,b in A.bridges do
    local x,z,axis=table.unpack(b)
    for _,side in {-1,1} do
        for _,kind in {1,3} do
            for _,rank in {1,6} do
                local sim=Sim.new()
                local a=sim:add(1,kind,"explorer",rank)
                local dx=if (axis==0)==(kind==1) then side else 0
                local dz=if dx==0 then side else 0
                local d=v(dx,0,dz)
                local half=kind==1 and 46 or 18
                local origin=v(x,0,z)
                a.pos=M.birth(kind,x-dx*half,z-dz*half)
                run(sim,a,d,half/R.speed(a))
                local atCenter=a.pos
                local crossed=(a.pos-origin):Dot(d)>-2.5
                check(crossed and (kind==1 and a.pos.Y>7 or kind==3 and a.pos.Y<0),
                    `bridge {i} midpoint path {kind} dir {side} rank {rank} {atCenter}`)
                run(sim,a,d,(half+2)/R.speed(a))
                check((a.pos-origin):Dot(d)>half-.1,
                    `bridge {i} end path {kind} dir {side} rank {rank} {a.pos}`)
            end
        end
    end
end
if fails==0 then print("PASS: 40 bridge crossings at two sizes, both directions, above and below") end
local blocked=0
for _,o in A.objects do
    if o.kind=="trunk" or o.kind=="pillar" or o.kind=="wall" or o.kind=="log" or o.kind=="rock" then
        local dx,dz=o.s*(o.d/2+.52),o.c*(o.d/2+.52)
        check(not A.clear(o.x+dx,o.y,o.z+dz,o.x-dx,o.y,o.z-dz),"attack clips "..o.kind)
        blocked+=1
    end
end
print("Checked",blocked,"attack segments across physical objects")
-- The final jump must be collectable by a land animal, without teleporting to the top.
for _,rank in {1,6} do
    local sim=Sim.new()
    local a=sim:add(1,1,"jumper",rank)
    a.pos=M.birth(1,119,232)
    local maxHeight=a.pos.Y
    for _=1,150 do
        run(sim,a,v(1,0,-1).Unit,.1,1)
        maxHeight=math.max(maxHeight,a.pos.Y)
        if R.maskHas(a.missions,6) then break end
    end
    check(R.maskHas(a.missions,6),`cliff crown rank {rank} max {maxHeight} stopped {a.pos}`)
end
-- Both drinking animals are on drinkable shores and within leap range.
for j,p in A.lookouts do
    local sim=Sim.new()
    sim:populate()
    local fish=sim:add(1,3,"ambush",4)
    local prey=sim.units[-4-j]
    fish.pos=M.birth(3,p[1],p[2]-14)
    fish.dir=v(0,0,1)
    run(sim,fish,v(),.48)
    check(prey.drinking and M.drinkable(prey),`watering hole {j} at {prey.pos}`)
    local start,hp=fish.pos,prey.hp
    sim:action(fish,"jump")
    run(sim,fish,v(),.5)
    sim:action(fish,"attack")
    check(prey.hp<hp,`fish misses drinking animal at {j} start {start} end {fish.pos}`)
    run(sim,fish,v(),.83)
    check(not fish.leap and (fish.pos-start).Magnitude<.1,"failed to return to water")
end
assert(fails==0,`{fails} failed routes`)
print("PASS: crown from ground at both sizes, shore ambush against two wild animals")
