-- Play an entire run using only normal input. Swim laps and hunt in Moonlake.
-- All food, contact damage, abilities and XP use the same server rules.
local R=require("../src/Rules")
local A=require("../src/Atlas")
local V=require("@lune/roblox").Vector3
local v=V.new
local Motion=require("../src/Motion")
local M=Motion(A,R,V)
local Sim=require("../src/Simulation")(R,V,A,Motion,require("../src/Combat"))
local start,history,elapsed,deaths=1,{},0,0
local outbound=true
local back=5
local season=Sim.new(function(a,e,rank)
    if e=="evolve" then
        table.insert(history,rank)
        print(R.paths[a.path].forms[rank],"at",math.floor(elapsed),"seconds","hunts",a.kills)
    elseif e=="down" then
        deaths+=1
        if deaths<=3 then print("Knocked out",rank,elapsed) end
        start=1
    end
end)
season:populate()
local a=season:add(1,3,"swimmer")
local points={{-24,94},{-24,64},{10,66},{18,88},{13,117},{-9,137},{-42,137},{-66,116},{-69,89},{-54,66}}
local origin=a.pos
local escape=0
for frame=1,30*1200 do
    elapsed=frame/30
    if deaths>=3 or elapsed>=65 and a.rank<3 or elapsed>170 and a.rank<4 then break end
    if frame%60==0 then
        if (a.pos-origin).Magnitude<3 then escape=frame+64 end
        origin=a.pos
    end
    local d=math.huge
    local target=nil
    for _,b in season.awake or {} do
        if b.path==3 and not b.dead and b.rank<=a.rank and a.rank>=2 then
            local distance=(a.pos-b.pos).Magnitude
            if distance<d and distance<35 and frame>escape and A.distance(b.pos.X,b.pos.Z,-24,94)<66 and M.visible(a,b) then
                target,d=b,distance
            end
        end
    end
    if frame%15==0 and target and a.rank>=3 and d<13 then season:action(a,"skill") end
    if a.rank==R.maxRank then
        assert(#history>=7 and a.book.forms==4)
        print("PASS ordinary run with no XP grants, teleports or changes to survival meters",a.kills,math.floor(elapsed))
        break
    end
    if a.points>0 then season:action(a,"up",a.mods[2]>=5 and 3 or 2) end
    local route=points[start]
    local wp=v(route[1],-2.56,route[2])
    if not target and (M.flat(a.pos-wp).Magnitude<3 or frame%210==0) then start=start%#points+1 end
    local dest=target and target.pos or wp
    local sprint=target~=nil and d>4.8 and a.energy>28
    if outbound then
        -- Follow the starter route and dive through the reef before hunting.
        local gate=A.trails[3].gates[a.trail+1]
        if a.trail>=6 then gate=A.trails[3].gates[back] end
        dest=v(gate.x,gate.y,gate.z)
        if a.trail==0 then dest=v(-24,a.pos.Z>114 and -2.5 or -6.5,89) end
        if a.trail>=6 and (a.pos-dest).Magnitude<4 then
            back-=1
            if back<3 then outbound=false end
        end
        sprint=a.energy>35 and (a.trail<3 or a.trail>=6)
        if a.rank<3 then target=nil end
    end
    if frame<escape then dest=v(-24,-1,94) end
    local dir=M.flat(dest-a.pos)
    local lift=math.clamp((dest.Y-a.pos.Y)*1.7,-1,1)
    season:input(a,dir,lift,sprint,target~=nil and d<7,false,dir.Magnitude>.1 and dir.Unit or a.dir)
    season:step(1/30)
end
assert(a.rank==R.maxRank and elapsed>60,"Incomplete run at rank "..a.rank..", XP "..a.xp..", hunts "..a.kills..", deaths "..deaths)
