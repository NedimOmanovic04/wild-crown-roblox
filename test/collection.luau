local Journal=require("../src/Journal")
local R=require("../src/Rules")
local A=require("../src/Atlas")
local rb=require("@lune/roblox")
local data=nil
local store={}
function store:GetAsync(k)
    assert(k=="album_19")
    return data
end
function store:UpdateAsync(k,update)
    assert(k=="album_19")
    data=update(data)
end
local book=Journal.read(store,19)
assert(book.marks==0 and book.medals==0)
Journal.save(store,19,{marks=1,medals=2,forms=8,trails=1})
Journal.save(store,19,{marks=2,medals=1,forms=4,trails=8})
local back=Journal.read(store,19)
assert(back.marks==3 and back.medals==3 and back.forms==12 and back.trails==9)
assert(Journal.merge({forms=1},{medals=1}).trails==0)
assert(Journal.merge({marks=65536,forms=-1},nil).marks==0)
for i=1,#A.marks do
    assert(R.maskHas(R.maskAdd(0,i),i))
end
assert(Journal.read(nil,1).forms==0)
print("PASS: merge-only trophy data, simulated reconnect, offline defaults")
local sim=require("../src/Simulation")(R,rb.Vector3,A,require("../src/Motion"),require("../src/Combat")).new()
local a=sim:add(11,1,"one")
local base=a.book
sim:award(a,4400)
assert(a.rank==8 and a.xp==0 and R.maskHas(base.forms,1))
sim:upgrade(a,4)
sim:upgrade(a,5)
local prev=sim:record(a)
sim:remove(11)
a=sim:add(11,1,"one",1,nil,prev,base)
sim:award(a,4400)
assert(a.points==3 and a.mods[4]==1 and R.progress(a)==4)
local diver=sim:add(12,3,"diver",1,nil,nil,base)
for _,p in A.marks do
    local scout=p.depth and diver or a
    scout.pos=rb.Vector3.new(p.x,p.depth or (p.wet and -2 or (p.x==33 and 24 or 6)),p.z)
    scout.vertical=0
    for _=1,6 do sim:step(1/30) end
end
assert(base.marks==65535)
print("PASS: all discovery bits, free point exploit prevented, path progress")
