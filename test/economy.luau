local C=require("../src/Catalog")
local I=require("../src/Inventory")(C)
local R=require("../src/Rules")
local V=require("@lune/roblox").Vector3
local A=require("../src/Atlas")
local flight=require("../src/Flight")
local Sim=require("../src/Simulation")(R,V,A,require("../src/Motion"),require("../src/Combat"))
local store={}
function store:GetAsync(k) return self[k] end
function store:UpdateAsync(k,f)
    -- Roblox may retry the transform.
    f(self[k])
    local d=f(self[k])
    if d then self[k]=d end
    return d
end
local empty=I.load(store,7)
assert(empty.tokens==0 and not empty.skin and not empty.trail)
local d=I.load(nil,7)
assert(d.tokens==200 and d.counts.fury==1)
assert(not I.apply(empty,"equip","gold",0))
assert(not I.apply(empty,"buy","gold",0))
assert(not I.apply(empty,"buy","vault",0))
assert(not I.apply(empty,"pickup","chest",0))
assert(not I.apply(empty,"use","fury",0))
assert(not I.apply(empty,"use",{},0))
assert(not I.apply(empty,"receipt","chest",0))
assert(I.apply(d,"buy","silver",123))
assert(I.apply(d,"equip","silver",123))
assert(not I.apply(d,"buy","silver",123))
assert(I.apply(d,"buy","fire",123) and I.apply(d,"equip","fire",123))
assert(d.skin=="silver" and d.trail=="fire" and d.tokens==105)
assert(C.cost(d,"sunset")==75)
assert(I.apply(d,"buy","sunset",123) and d.tokens==30 and d.owned.gold)
assert(not I.apply(d,"buy","sunset",123))
assert(I.apply(d,"equip","fire",123) and d.trail==nil)
assert(I.apply(d,"pickup","token",123) and d.tokens==35)
assert(I.apply(d,"buy","fury",123) and d.counts.fury==2 and d.tokens==20)
assert(I.apply(d,"use","fury",123) and d.counts.fury==1 and d.expires.fury==143)
assert(not I.apply(d,"use","fury",142) and d.counts.fury==1)
assert(I.apply(d,"use","fury",143) and d.counts.fury==0)
assert(I.apply(d,"pickup","regen",123) and d.counts.regen==2)
assert(I.apply(d,"use","regen",123) and d.expires.regen==133)
assert(I.apply(d,"use","wisdom",123) and d.expires.wisdom==213)
print("PASS token prices, elixir charges and timers, equipment and partial bundles")
local paid=I.commit(store,7,nil,"receipt","chest",1,"A")
assert(paid.tokens==100 and not I.public(paid).receipts)
assert(I.commit(store,7,nil,"receipt","chest",2,"A").tokens==100)
assert(I.commit(store,7,nil,"receipt","gold",3,"B").owned.gold)
assert(I.commit(store,7,nil,"receipt","gold",3,"C").tokens==175)
assert(I.commit(store,7,empty,"buy","fury",4).tokens==160)
assert(I.commit(store,7,empty,"equip","gold",4).skin=="gold")
assert(I.commit(store,7,nil,"receipt","fury",4,"D").counts.fury==2)
assert(I.commit(store,7,nil,"receipt","fury",5,"D").counts.fury==2)
assert(I.load(store,7).tokens==160 and I.load(store,7).skin=="gold")
assert(I.load(store,8).tokens==0 and not I.load(store,8).skin)
local broken={UpdateAsync=function() error("offline") end,GetAsync=function() error("offline") end}
assert(not I.load(broken,7) and not I.commit(broken,7,empty,"receipt","vault",6,"X"))
local products={}
for k,item in C.items do
    table.insert(products,{Name=item.product,ProductId=C.productIds[k] or 1000+#products})
end
local ids,keys=C.resolve(products)
for k in C.items do assert(keys[ids[k]]==k) end
local dup=C.resolve({{Name=C.items.fury.product,ProductId=2},{Name=C.items.fury.product,ProductId=3}})
assert(not dup.fury)
print("PASS receipts, retries, stale snapshots, persistence, failure handling and catalog discovery")

local function attack(expiry)
    local world=Sim.new(function() end)
    local a=world:add(1,1,"Attacker",3)
    local b=world:add(2,2,"Prey",3)
    local M=require("../src/Motion")(A,R,V)
    a.pos=M.birth(1,-146,155)
    b.pos=M.birth(2,-146,152)
    a.boosts={fury=expiry}
    a.safe,b.safe=0,0
    local hp=b.hp
    world:action(a,"attack")
    return hp-b.hp
end
local n=attack(0)
assert(n>0 and attack(20)==math.round(n*1.35),n.." and "..attack(20))
local world=Sim.new(function() end)
local bird=world:add(1,4,"Bird",1)
bird.boosts={regen=10,wisdom=90}
world:award(bird,10)
assert(bird.xp==20)
bird.boosts.wisdom=0
world:award(bird,10)
assert(bird.xp==30)
bird.hp,bird.lastHit,bird.foodAt=30,0,100
bird.pos=V.new(53,35,220)
local travel,lift=flight(0,-1,0,-math.pi/4,V)
assert(math.abs(lift+travel.Z)<1e-5 and travel.Z<-.7)
for _=1,30 do
    world:input(bird,travel,lift,false,false,false)
    world:step(1/30)
end
assert(math.abs(bird.hp-30-R.health(bird)*.05)<.001)
assert(bird.pos.Y>45 and math.abs(bird.pos.Y-35+bird.pos.Z-220)<.02)
local side,drop=flight(1,-1,math.pi/4,.87,V)
assert(drop<0 and math.abs(side.Magnitude^2+drop^2-1)<1e-6)
local flat,hover=flight(0,0,0,1.1,V)
assert(flat.Magnitude==0 and hover==0)
world:input(bird,V.new(1,0,1),1,false,false,false)
assert(bird.move.Magnitude^2+bird.lift^2<1.001)
print("PASS damage, healing, XP, camera flight, hover and server speed limit")
local counts,wet={},0
local bag=I.read()
local picked={}
world.pickup=function(_,k,i)
    assert(I.apply(bag,"pickup",k,0))
    picked[i]=true
    return true
end
for i,s in A.items do
    if not R.food[s.kind].loot then continue end
    counts[s.kind]=(counts[s.kind] or 0)+1
    if s.y<0 then wet+=1 end
    local a=world:add(2,s.y<0 and 3 or 1,"Collector",1)
    a.pos=V.new(s.x,s.y,s.z)
    a.foodAt=0
    world:step(1/30)
    assert(picked[i] and world.ready[i]>world.time+90,"Inaccessible loot "..i)
    world:remove(2)
end
assert(wet>0 and counts.token==60 and bag.tokens==300)
for _,k in C.order[1] do assert(counts[k]==4 and bag.counts[k]==4) end
print("PASS 60 token sites, 12 rare elixirs,",wet,"underwater pickups")
