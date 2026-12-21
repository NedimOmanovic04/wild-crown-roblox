local A=require("../src/Atlas")
local R=require("../src/Rules")
local rb=require("@lune/roblox")
local V=rb.Vector3
local motion=require("../src/Motion")
local M=motion(A,R,V)
local Sim=require("../src/Simulation")(R,V,A,motion,require("../src/Combat"))
local fails=0
for k,t in A.trails do
    local gain=0
    local sim=Sim.new(function(a,action,n,xp)
        if action=="trail" then gain+=xp end
    end)
    local a=sim:add(1,k,"ranger")
    for i,p in t.gates do
        local why={}
        for _,o in A.near(p.x,p.z) do
            if A.inside(o,p.x,p.z,3.6) and o.top>p.y-(o.kind=="lily" and 1 or 2.1) and o.low<p.y+2.1 then
                table.insert(why,o.kind)
            end
        end
        if #why>0 then print("Blocked gate",p.name,table.concat(why,",")) fails+=1 end
        local destination=V.new(p.x,p.y,p.z)
        for _=1,300 do
            local vector=destination-M.center(a)
            local dir=M.flat(vector)
            local lift=if k<=2 then 1 else math.clamp(vector.Y*1.6,-1,1)
            sim:input(a,dir,lift,false,false,false)
            sim:step(1/30)
            if a.trail==i and dir.Magnitude<1.1 then break end
        end
        if a.trail~=i then
            print("Stuck at",p.name,a.pos,destination,"energy",a.energy)
            for _,o in A.near(a.pos.X,a.pos.Z) do
                if A.inside(o,a.pos.X,a.pos.Z,3) then print(o.kind,o.x,o.z,o.low,o.top,o.w) end
            end
            fails+=1
            break
        end
    end
    if R.maskHas(a.book.trails,k) then
        assert(gain==95+(#t.gates-1)*16)
        sim:step(1/30)
        assert(gain==95+(#t.gates-1)*16)
        print("PASS",t.name,#t.gates,"gates, spirit unlocked, XP",gain)
    else fails+=1 end
end
assert(fails==0,tostring(fails).." trail issues")
