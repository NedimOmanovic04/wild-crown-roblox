-- Verify the serialized file, not just the generator in memory.
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local args=require("@lune/process").args
local A=require("../src/Atlas")
local R=require("../src/Rules")
local game=rb.deserializePlace(fs.readFile(args[1] or "WildCrown-v6.rbxl"))
local store=game:GetService("ReplicatedStorage")
local ws=game:GetService("Workspace")
local server=game:GetService("ServerScriptService")
local scripts=0
for _,item in game:GetDescendants() do
    if item:IsA("LuaSourceContainer") then
        local name=({Valley="Game.server",Play="Play.client"})[item.Name] or item.Name
        assert(item.Source==fs.readFile("src/"..name..".luau"),"Source mismatch: "..name)
        assert(not item.Source:find("StudioTestService") and not item.Source:find("Store.Check"),"Test script in release")
        scripts+=1
    end
end
assert(scripts==17 and not store:FindFirstChild("Check") and store.Wild:IsA("RemoteEvent"))
assert(server.Valley:IsA("Script"))
assert(#store.Fauna:GetChildren()==40 and #store.Guardians:GetChildren()==3)
for i,path in R.paths do
    for j,name in path.forms do
        local m=store.Fauna["Form"..i.."_"..j]
        assert(m.PrimaryPart and m.Head.PrimaryPart and m.Tail.PrimaryPart,name)
        if i==4 then assert(m.WingL and m.WingR) end
    end
end
for i,g in A.guardians do
    local m=store.Guardians["Guard"..i]
    assert(m.PrimaryPart and m.Head.PrimaryPart,g.name)
end
assert(#ws.Thickets:GetChildren()==#A.shrubs)
for i in A.shrubs do
    local plant=ws.Thickets["Thicket"..i]
    assert(#plant:GetChildren()==9)
    for _,leaf in plant:GetChildren() do assert(not leaf.CanCollide and not leaf.CanQuery) end
end
local solids={}
for _,object in ws:GetDescendants() do
    if object:IsA("BasePart") and object.CanCollide then
        assert(object.Anchored and object.Transparency==0,object:GetFullName())
        if object.Parent~=ws.ValleyFloor then
            local key=object.Parent.Name.."/"..object.Name
            solids[key]=solids[key] or {}
            table.insert(solids[key],object)
        end
    end
end
local facets=0
for _,part in ws.ValleyFloor:GetChildren() do
    assert(part.CanCollide and part.CanQuery and part.Transparency==0)
    facets+=1
end
assert(facets==(#A.xs-1)*(#A.zs-1)*4)
local logCount=0
for i,o in A.objects do
    local key=o.group.."/"..o.kind
    local list=solids[key]
    local found=false
    local target=rb.Vector3.new(o.x,o.y,o.z)
    local size=rb.Vector3.new(o.w,o.h,o.d)
    local right=rb.Vector3.new(o.c,0,-o.s)
    if o.radius then size=rb.Vector3.new(o.h,o.w,o.d) right=rb.Vector3.new(0,1,0) end
    for j,p in list do
        if (p.CFrame.Position-target).Magnitude<.01 and (p.Size-size).Magnitude<.01 and
            p.CFrame.RightVector:Dot(right)>.9999 then
            assert(p.CanQuery,p:GetFullName())
            found=true
            table.remove(list,j)
            break
        end
    end
    assert(found,"Missing solid "..key.." #"..i)
    if o.group=="SunkenLogs" and o.kind=="log" then logCount+=1 end
end
assert(logCount>=4)
print("PASS",scripts,"release scripts, exact sources, 40 playable forms, 3 guardians, no test hooks")
print("PASS",facets,"solid terrain facets,",#A.objects,"matched opaque colliders,",logCount,"sunken logs")
print("World",#A.items,"collectibles,",#A.beasts,"wild animals,",#A.shrubs,"bushes",#A.pads,"lily pads")
