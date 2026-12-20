-- Play an entire run using only normal input. Swim laps and hunt in Moonlake.
-- All food, contact damage, abilities and XP use the same server rules.
local R=require("../src/Rules")
local A=require("../src/Atlas")
local V=require("@lune/roblox").Vector3
local v=V.new
local Motion=require("../src/Motion")
local M=Motion(A,R,V)
local Sim=require("../src/Simulation")(R,V,A,Motion,require("../src/Combat"))
local start,history,elapsed=1,{},0
local season=Sim.new(function(a,e,rank)
    if e=="evolve" then
        table.insert(history,rank)
        print(R.paths[a.path].forms[rank],"at",math.floor(elapsed),"seconds","hunts",a.kills)
    elseif e=="down" then
        print("Knocked out",rank,elapsed)
    end
end)
season:populate()
local a=season:add(1,3,"swimmer")
local points={{-24,94},{-24,64},{10,66},{18,88},{13,117},{-9,137},{-42,137},{-66,116},{-69,89},{-54,66}}
for frame=1,30*1200 do
    elapsed=frame/30
    local d=math.huge
    local target=nil
    for id,b in season.units do
        if b~=a and b.path==3 and not b.dead then
            local distance=(a.pos-b.pos).Magnitude
            if distance<d and distance<26 and M.visible(a,b) then
                target,d=b,distance
            end
        end
    end
    if frame%15==0 and target and a.rank>=3 and d<13 then season:action(a,"skill") end
    if a.rank==6 then
        assert(#history>=5 and a.book.forms==4)
        print("PASS ordinary run with no XP grants, teleports or changes to survival meters",a.kills,math.floor(elapsed))
        break
    end
    if a.points>0 then season:action(a,"up",2) end
    local route=points[start]
    local wp=v(route[1],-2.56,route[2])
    if not target and (M.flat(a.pos-wp).Magnitude<3 or frame%210==0) then start=start%#points+1 end
    local dest=target and target.pos or wp
    local dir=M.flat(dest-a.pos)
    local lift=math.clamp((dest.Y-a.pos.Y)*1.7,-1,1)
    season:input(a,dir,lift,false,target~=nil,false)
    season:step(1/30)
end
assert(a.rank==6 and elapsed>60,"Failed to verify a complete evolution run")
