-- Exercise the full encounter from a natural entrance with no healing cheats.
local R=require("../src/Rules")
local A=require("../src/Atlas")
local V=require("@lune/roblox").Vector3
local v=V.new
local Motion=require("../src/Motion")
local M=Motion(A,R,V)
local Sim=require("../src/Simulation")(R,V,A,Motion,require("../src/Combat"))
local function battle(k,path,rank,dodge)
    local g=A.guardians[k]
    local sim=Sim.new()
    local a=sim:add(1,path,"hunter",rank)
    a.pos=v(g.x,g.y,g.z+({33,30,32})[k])
    a.safe=0
    a.hp=R.health(a)
    local hp=a.hp
    local lowest=hp
    local press=true
    local lost,won=false,false
    for i=1,90*30 do
        local boss=sim.gates[k] and sim.gates[k].boss
        local dir=v(0,0,-1)
        local sprint=false
        if boss then
            local distance=M.flat(boss.pos-a.pos)
            dir=distance.Magnitude>4 and M.unit(distance) or v()
            if dodge then
                for _,field in sim.fields do
                    if field.owner~=boss then continue end
                    local d=M.flat(a.pos-field.pos)
                    if field.kind=="ring" then
                        if d.Magnitude>field.inner-1 and d.Magnitude<field.r+1 then dir=-M.unit(d) end
                    elseif field.kind=="line" then
                        local side=v(-field.dir.Z,0,field.dir.X)
                        local shift=side:Dot(d)
                        if math.abs(shift)<6 then dir=shift<0 and -side or side else dir=v() end
                    elseif d.Magnitude<field.r+1 then
                        if d.Magnitude>.25 then dir=M.unit(d) else dir=M.unit(distance) end
                        sprint=true
                        break
                    else dir=v() end
                end
            end
            if distance.Magnitude<8 then
                if a.skillAt<=sim.time then sim:cast(a,false) end
                if a.otherAt<=sim.time and (path~=4 or a.hp<70) then sim:cast(a,true) end
            end
        end
        sim:input(a,dir,0,sprint,press,false)
        sim:step(1/30)
        lowest=math.min(lowest,a.hp)
        if a.dead then lost=true break end
        if a.book.medals~=0 then won=true break end
    end
    print(g.name,R.paths[path].forms[rank],dodge and "dodge" or "rush",lost and "lost" or (won and "won" or "timed out"),"in",math.floor(sim.time),"s, lowest HP",math.ceil(lowest),"/",hp)
    return won,lost
end
for k in A.guardians do
    local path=k==3 and 3 or 1
    local _,lost=battle(k,path,2,false)
    assert(lost,"A novice should have to evolve further or team up")
    local _,rash=battle(k,path,R.maxRank,false)
    local careful=battle(k,path,R.maxRank,true)
    assert(rash and careful,"Dodging should make a difference at max stage")
end
