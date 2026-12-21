-- lune run build [output.rbxl]
local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local args=require("@lune/process").args
local G=require("./build/Geometry")
local data=rb.Instance.new("DataModel")
local ws=data:GetService("Workspace")
local storage=data:GetService("ReplicatedStorage")
local server=data:GetService("ServerScriptService")
local starter=data:GetService("StarterPlayer")
local client=starter:FindFirstChildOfClass("StarterPlayerScripts") or G.make("StarterPlayerScripts",starter)
data:GetService("Players").CharacterAutoLoads=false
data:GetService("TextChatService").ChatVersion=rb.Enum.ChatVersion.TextChatService
ws.StreamingEnabled=false
G.make("RemoteEvent",storage,"Wild")

local function include(parent,kind,file,name)
    local s=G.make(kind,parent,name or file)
    s.Source=fs.readFile("src/"..file..".luau")
end

include(storage,"ModuleScript","Rules")
include(storage,"ModuleScript","Atlas")
include(server,"ModuleScript","Simulation")
include(server,"ModuleScript","Combat")
include(server,"ModuleScript","Motion")
include(server,"ModuleScript","Journal")
include(server,"Script","Game.server","Valley")
local fauna=G.make("Folder",storage,"Fauna")
require("./build/Animals")(fauna)
local bosses=G.make("Folder",storage,"Guardians")
require("./build/Guardians")(bosses)
print("Models",#fauna:GetChildren(),#fauna:GetDescendants())
require("./build/Valley")(ws,data:GetService("Lighting"))
include(storage,"ModuleScript","View")
include(storage,"ModuleScript","Interface")
include(storage,"ModuleScript","Effects")
include(storage,"ModuleScript","Map")
include(client,"LocalScript","Play.client","Play")
local out=args[1] or "WildCrown-v4.rbxl"
local bytes=rb.serializePlace(data)
local check=rb.deserializePlace(bytes)
assert(#check:GetService("ReplicatedStorage").Fauna:GetChildren()==40)
assert(#check:GetService("ReplicatedStorage").Guardians:GetChildren()==3)
assert(#check:GetDescendants()==#data:GetDescendants())
print("Place",out,#bytes,"bytes",#ws:GetDescendants(),"scene objects")
fs.writeFile(out,bytes)
