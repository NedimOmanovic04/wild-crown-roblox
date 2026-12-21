local A=require("../src/Atlas")
local R=require("../src/Rules")
local counts={0,0,0}
local species={}
for _,b in A.beasts do
    local zone=A.difficulty(b.x,b.z)
    local g=A.regions[zone]
    assert(b.rank>=g.min and b.rank<=g.max)
    counts[zone]+=1
    species[R.paths[b.path].forms[b.rank]]=true
end
print("Zone spawns",table.concat(counts,", "),#A.shrubs,"thickets",#A.pads,"lilies",#A.items,"pickups")
local fail=0
local function check(ok,msg)
    if not ok then fail+=1 print("FAIL",msg) end
end
for k,p in R.paths do
    local s=A.starts[k]
    check(A.difficulty(s[1],s[2])==1,"unsafe spawn "..k)
    for _,name in p.forms do check(species[name],name.." has no spawn") end
    for _,o in A.near(s[1],s[2]) do check(not A.inside(o,s[1],s[2],1.5) or o.low>15,"blocked spawn "..k.." on "..o.kind) end
end
for i,l in A.lakes do
    if i>3 then check(A.ground(l[1],l[2])< -27,"lake "..i.." too shallow") end
end
for i,r in A.rivers do
    local highest=-100
    local px,pz
    for j=2,#r do
        local a,b=r[j-1],r[j]
        for n=0,90 do
            local x,z=a[1]+(b[1]-a[1])*n/90,a[2]+(b[2]-a[2])*n/90
            local y=A.ground(x,z)
            if y>highest then highest=y px,pz=x,z end
        end
    end
    check(highest< -1.8,`river {i} blocked {px} {pz} at {highest}`)
end
for i,m in A.marks do
    if m.depth then check(m.depth>A.ground(m.x,m.z)+2,m.name.." buried") end
end
for _,b in A.shrubs do
    for _,o in A.near(b.x,b.z) do
        if A.inside(o,b.x,b.z,1) then check(o.low>b.y+4 or o.top<b.y,`thicket blocked {b.x} {b.z} {o.kind}`) end
    end
end
assert(fail==0,`{fail} issues`)
print("PASS safe starts, species distribution, all river channels, deep lakes and thickets")
