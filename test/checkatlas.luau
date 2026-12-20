local rb=require("@lune/roblox")
local data=rb.Instance.new("DataModel")
local ws=data:GetService("Workspace")
local models=rb.Instance.new("Folder")
models.Parent=data:GetService("ReplicatedStorage")
require("../build/Guardians")(models)
require("../build/Valley")(ws,data:GetService("Lighting"))
print("Scene",#ws:GetDescendants(),"Boss pieces",#models:GetDescendants())
for _,obj in data:GetDescendants() do
    if obj:IsA("BasePart") then
        local p=obj.CFrame.Position
        assert(p.Magnitude<2000,obj:GetFullName())
    end
end
print("Size",#rb.serializePlace(data))
