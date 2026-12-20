-- Pokrenuti kroz Roblox Studio --task RunScript na privremenoj kopiji projekta.
-- Kod ispod postoji isključivo u testnoj sesiji, bez zapisivanja ili objave.
local test=game:GetService("StudioTestService")
local store=game:GetService("ReplicatedStorage")
local client=game:GetService("StarterPlayer").StarterPlayerScripts.Play
local server=game:GetService("ServerScriptService").Valley
assert(#store.Fauna:GetChildren()==24)
print("[DK] Open",#workspace:GetDescendants(), workspace.CurrentCamera.CFrame.LookVector)
local check=Instance.new("RemoteEvent")
check.Name="Check"
check.Parent=store
server.Source ..= [==[
local check=Store.Check
local done=false
local function finish(msg)
    if done then return end
    done=true
    print("[DK] Final",msg)
    game:GetService("StudioTestService"):EndTest(msg)
end
task.delay(65,function() finish("timeout") end)
check.OnServerEvent:Connect(function(p,op,value)
    local a=sim.units[sessions[p].id]
    if op=="max" then
        sim:award(a,206)
    elseif op=="result" then
        finish(value)
    end
end)
]==]
client.Source ..= [==[
local check=Store:WaitForChild("Check")
local function expect(callback,label)
    local start=os.clock()
    while not callback() do
        if os.clock()-start>5 then error("Timeout "..label) end
        task.wait(.08)
    end
    print("[DK] Passed",label)
end
local ok,err=pcall(function()
    local gui=game:GetService("Players").LocalPlayer.PlayerGui
    expect(function() return gui.DivljaKruna.Enabled end,"menu")
    task.wait(1)
    for i=1,4 do
        UI.send("choose",i)
        expect(function() return me and me.path==i and gui.Lov.Enabled end,"select "..i)
        down[K.W]=true
        expect(function() return me.rank>=2 end,"evolve "..i)
        down[K.W]=nil
        send("attack")
        if i>=3 then
            down[K.Space]=true
            task.wait(.32)
            down[K.Space]=nil
        end
        check:FireServer("max")
        expect(function() return me.rank==6 and me.points>0 end,"boss "..i)
        send("up",1)
        send("skill")
        expect(function() return me.mods[1]==1 and me.cooldown>0 end,"stats "..i)
        task.wait(.28)
        send("menu")
        expect(function() return not me and gui.DivljaKruna.Enabled end,"return "..i)
        task.wait(.72)
    end
end)
check:FireServer("result",ok and "PASS" or tostring(err))
]==]
local result=test:ExecutePlayModeAsync({})
print("[DK] Result",result)
assert(result=="PASS",tostring(result))
