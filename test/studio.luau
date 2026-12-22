-- Test-only harness injected by RunScript into a disposable, unsaved copy.
local test=game:GetService("StudioTestService")
-- Wait for the editor to finish loading its built-in playtest controller.
print("[DK2] Waiting for editor initialization")
task.wait(15)
local store=game:GetService("ReplicatedStorage")
-- Supply window sizes in headless Studio. Only this in-memory copy is instrumented.
store.Interface.Source=string.gsub(store.Interface.Source,"local size=workspace%.CurrentCamera%.ViewportSize",
    'local size=Store:GetAttribute("TestViewport") or workspace.CurrentCamera.ViewportSize')
store.Interface.Source=string.gsub(store.Interface.Source,"local size=overlay%.AbsoluteSize",
    'local size=Store:GetAttribute("TestViewport") or overlay.AbsoluteSize')
store.Backpack.Source=string.gsub(store.Backpack.Source,"    return bag\nend",[[    bag.selectTab=selectTab
    bag.selectKey=function(k) key=k draw() end
    return bag
end]])
store.Interface.Source=string.gsub(store.Interface.Source,"return UI%s*$",[[
UI.testBag=bag
UI.testSwipe={start=beginLook,stick=beginStick,move=moveFinger,up=liftFinger,press=pressButton}
UI.testMode=function(on) touch=on UI.touch=on lastSize=nil end
return UI
]])
local client=game:GetService("StarterPlayer").StarterPlayerScripts.Play
local server=game:GetService("ServerScriptService").Valley
assert(#store.Fauna:GetChildren()==40 and #store.Guardians:GetChildren()==3)
print("[DK2] Open",#workspace:GetDescendants())
local check=Instance.new("RemoteEvent")
check.Name="Check"
check.Parent=store
server.Source ..= [==[
local check=Store.Check
local done=false
local function finish(msg)
    if done then return end
    done=true
    print("[DK2] Final",msg)
    game:GetService("StudioTestService"):EndTest(msg)
end
task.delay(160,function() finish("timeout") end)
check.OnServerEvent:Connect(function(p,op,value)
    local a=sim.units[sessions[p].id]
    if op=="turn" then
        check:FireClient(p,"facing",a.dir)
    elseif op=="rival" then
        local rival=sim:add(99999,2,"Rival",1)
        rival.pos=a.pos+Vector3.new(2,0,0)
        a.safe,rival.safe=0,0
    elseif op=="clearRival" then
        sim:remove(99999)
    elseif op=="thirst" then
        a.water=.01
    elseif op=="spirit" then
        local gates=A.trails[a.path].gates
        local gate=gates[#gates]
        a.trail=#gates-1
        a.pos=Vector3.new(gate.x,gate.y,gate.z)
        a.vertical=0
    elseif op=="max" then
        sim:award(a,4400)
        if a.path==1 then
            sim:add(-600,2,"Prey",4,Vector3.new(a.pos.X,0,a.pos.Z-6))
        end
    elseif op=="arena" then
        local g=A.guardians[value]
        a.pos=Vector3.new(g.x,g.y,g.z+7)
        a.safe=sim.time+14
        a.vertical=0
    elseif op=="exit" then a.lastFight=-10
    elseif op=="result" then finish(value) end
end)
]==]
client.Source ..= [==[
local check=Store:WaitForChild("Check")
local A=require(Store.Atlas)
-- Replay held keys at the polling boundary and pass pointer samples to
-- the same handler as the game. This code never goes into the saved place.
local down={}
pressed=function(k) return down[k]==true end
local function tap(k)
    began({KeyCode=k,UserInputType=Enum.UserInputType.Keyboard},false)
end
local function mouse(dx,dy)
    changed({UserInputType=Enum.UserInputType.MouseMovement,Delta=Vector3.new(dx,dy,0)})
end
local overflows={}
local heading
check.OnClientEvent:Connect(function(op,value) if op=="facing" then heading=value end end)
local function checkText(parent)
    for _,o in parent:GetDescendants() do
        if (o:IsA("TextButton") or o:IsA("TextLabel")) and o.Text~="" and not o.TextFits then
            local ancestor=o
            while ancestor~=parent and ancestor.Visible do ancestor=ancestor.Parent end
            if ancestor==parent and not overflows[o.Text] then
                overflows[o.Text]=true
                print("[DK2] Overflow",o:GetFullName(),o.Text,o.TextBounds,o.AbsoluteSize)
            end
        end
    end
end
local function expect(callback,label,timeout)
    local start=os.clock()
    while not callback() do
        if os.clock()-start>(timeout or 7) then error("Timeout "..label) end
        task.wait(.09)
    end
    print("[DK2] Passed",label)
end
local ok,err=pcall(function()
    local gui=game:GetService("Players").LocalPlayer.PlayerGui
    expect(function() return gui.WildCrown.Enabled end,"menu")
    task.wait(1)
    print("[DK2] Viewport",workspace.CurrentCamera.ViewportSize)
    local function resize(x,y)
        Store:SetAttribute("TestViewport",Vector2.new(x,y))
        UI.resize()
        task.wait(.18)
    end
    local function layouts(parent,area)
        for _,size in {{1366,768},{390,844},{844,390},{1024,560}} do
            resize(size[1],size[2])
            assert(area.AbsoluteSize.X>200 and area.AbsoluteSize.X<=size[1] and area.AbsoluteSize.Y<=size[2],"Bad panel bounds at "..tostring(size[1]))
            checkText(parent)
        end
        resize(1366,768)
        print("[DK2] Passed 4 layout sizes",area.Name)
    end
    layouts(gui.WildCrown,gui.WildCrown.Choose.Paths)
    for i=1,5 do
        UI.send("choose",i)
        expect(function() return me and me.path==i and gui.Hunt.Enabled end,"select "..i)
        assert(not gui.Hunt.Controls.Visible and not UI.hints)
        UI.toggleHints()
        assert(UI.hints and (gui.Hunt.Controls.Visible or UI.touch))
        checkText(gui.Hunt)
        UI.toggleHints()
        local mini=gui.Hunt.Options.Minimap
        expect(function() return mini.Visible and mini.Parent.Visible and mini.Nearby.Waypoint.Visible end,"live minimap "..i)
        assert(not gui.Hunt:FindFirstChild("Compass") and not gui.Hunt:FindFirstChild("Objective"))
        if i==1 then
            local bag=UI.testBag
            local wallet=gui.Hunt.Status.Bag.Wallet
            expect(function() return wallet.Text=="200 tokens" end,"Studio balance")
            if not UI.touch then
                local shortcut=wallet.Parent:FindFirstChild("Text")
                assert(shortcut.Text:find("Shift+I",1,true) and shortcut.TextFits,"Studio inventory shortcut")
                print("[DK2] Passed Studio inventory shortcut")
            end
            tap(K.I)
            task.wait(.25)
            local panel=gui.Hunt.Inventory.Panel
            assert(bag.visible() and UI.modal() and not mini.Parent.Visible)
            local function itemTest(op,k,fn)
                task.wait(.65)
                send(op,k)
                expect(fn,op.." "..k)
            end
            itemTest("buy","regen",function() return wallet.Text=="188 tokens" end)
            itemTest("use","wisdom",function() return panel.Item2:FindFirstChild("Swatch") and
                panel:FindFirstChildWhichIsA("TextLabel") and panel.Balance.Text=="188 tokens" and
                (function()
                    for _,o in gui.Hunt.Status:GetChildren() do
                        if o:IsA("TextLabel") and o.Text:find("XP %d+s") then return true end
                    end
                end)() end)
            for j=1,4 do
                bag.selectTab(j)
                layouts(gui.Hunt,panel)
            end
            bag.selectKey("sunset")
            checkText(gui.Hunt)
            itemTest("buy","tide",function() return wallet.Text=="128 tokens" end)
            itemTest("equip","tide",function()
                for _,obj in workspace.Wildlife:GetChildren() do
                    if obj:GetAttribute("LocalSkin")=="tide" then return obj:FindFirstChild("Marking") end
                end
            end)
            itemTest("buy","aurora",function() return wallet.Text=="78 tokens" end)
            itemTest("equip","aurora",function() return workspace.Wildlife:FindFirstChild("LocalTrail",true) end)
            tap(K.I)
            expect(function() return not UI.modal() and mini.Parent.Visible end,"inventory close")
            UI.testMode(true)
            for _,size in {{1366,768},{390,844},{810,400},{844,390},{1024,560}} do
                resize(size[1],size[2])
                local width=gui.Hunt.Status.AbsoluteSize.X+mini.AbsoluteSize.X+24
                assert(width<size[1] and mini.AbsoluteSize.Y<size[2]/3,"overlapping HUD")
                checkText(gui.Hunt)
            end
            local input=UI.testSwipe
            local pad=gui.Hunt.Movement
            local function finger(x,y)
                return {UserInputType=Enum.UserInputType.Touch,Position=Vector3.new(x,y,0)}
            end
            local function fire()
                local mid=pad.AbsolutePosition+pad.AbsoluteSize/2
                local stick=finger(mid.X,mid.Y-pad.AbsoluteSize.Y*.35)
                local right=finger(math.max(650,gui.Hunt.AbsoluteSize.X*.72),150)
                local attack=finger(right.Position.X+10,285)
                input.stick(stick)
                input.start(right,false)
                input.press("attack",attack)
                input.start(attack,false)
                local oldYaw=yaw
                right.Position+=Vector3.new(-65,2,0)
                input.move(right)
                assert(UI.keys.attack and UI.stick.Y<-.93 and yaw>oldYaw+.3,"independent touches")
                input.up(attack)
                assert(not UI.keys.attack and UI.stick.Y<-.93)
                input.up(stick)
                input.up(right)
                assert(UI.stick.Magnitude==0)
                yaw,angle=oldYaw,.28
            end
            fire()
            print("[DK2] Passed multi-touch joystick + aim + hit")
            UI.testMode(false)
            resize(1366,768)
            tap(K.P)
            assert(UI.confirming() and gui.Hunt.Confirm.Visible and UI.modal())
            checkText(gui.Hunt)
            tap(K.P)
            assert(not UI.modal() and me.path==1)
            print("[DK2] Passed P to open and cancel")
            rotate(-math.pi/(.0048*2),0)
            zoom=2
            expect(function()
                local cam=workspace.CurrentCamera.CFrame
                return cam.LookVector.X<-.9 and (cam.Position-me.pos).Magnitude<3
            end,"mouse yaw and first person")
            task.wait(.4)
            check:FireServer("turn")
            expect(function() return heading and heading.X<-.98 end,"server aim while stationary")
            yaw,zoom=0,17
            task.wait(.3)
        end
        down[K.W]=true
        expect(function() return me.xp>21 or me.rank>1 end,"real food and XP "..i)
        down[K.W]=nil
        expect(function() return workspace.Echoes:FindFirstChild("SpiritGate") end,"ring "..i)
        checkText(gui.Hunt)
        if i==1 then
            local start=me.pos
            local mapStart=mini.Nearby.Regions.Position
            down[K.W]=true
            local half=-math.pi/(.0048*4)
            mouse(half,2)
            mouse(half,-2)
            expect(function()
                return workspace.CurrentCamera.CFrame.LookVector.X<-.9 and
                    me.pos.X<start.X-2 and mini.Nearby.Regions.Position~=mapStart and
                    math.abs(mini.Nearby.You.Heading.Rotation+90)<2
            end,"mouse turn with W held and minimap tracking")
            heading=nil
            check:FireServer("turn")
            expect(function() return heading and heading.X<-.98 end,"turn while moving reaches server")
            tap(K.LeftAlt)
            local prev=me.pos
            expect(function() return cursor and me.pos.X<prev.X-1.5 end,"Alt keeps W held")
            tap(K.LeftAlt)
            mouse(-half,0)
            mouse(-half,0)
            prev=me.pos
            expect(function() return not cursor and me.pos.Z<prev.Z-1.5 and math.abs(yaw)<.02 end,"W and look after cursor release")
            down[K.W]=nil
        end
        if i==4 then
            local y=me.pos.Y
            UI.testMode(true)
            task.wait(.23)
            assert(gui.Hunt.Touch.Visible and not gui.Hunt.Touch.jump.Visible and not gui.Hunt.Touch.down.Visible)
            UI.look(0,-172)
            down[K.W]=true
            expect(function() return me.pos.Y>y+5 end,"look up to fly")
            local peak=me.pos.Y
            UI.look(0,344)
            expect(function() return me.pos.Y<peak-3 end,"look down to fly")
            UI.look(0,-172)
            down[K.W]=nil
            UI.testMode(false)
        end
        tap(K.M)
        task.wait(.42)
        assert(not gui.Hunt.Options.Visible,"minimap should yield to atlas")
        assert(gui.Hunt.Atlas.Visible and gui.Hunt.Atlas.Terrain.You.Visible and gui.Hunt.Atlas.Terrain.Waypoint.Visible)
        checkText(gui.Hunt)
        if i==1 then
            layouts(gui.Hunt,gui.Hunt.Atlas)
            local terrain=gui.Hunt.Atlas.Terrain
            assert(terrain.You.ZIndex>terrain.Waypoint.ZIndex and
                (terrain.You.AbsolutePosition-terrain.Waypoint.AbsolutePosition).Magnitude>25,"overlapping pins")
        end
        tap(K.M)
        expect(function() return not gui.Hunt.Atlas.Visible and mini.Parent.Visible and mini.Nearby.Waypoint.Visible end,"minimap restored "..i)
        check:FireServer("spirit")
        expect(function() return workspace.Echoes:FindFirstChild(A.trails[i].spirit) end,"spirit "..i)
        task.wait(.35)
        check:FireServer("max")
        expect(function() return me.rank==8 and me.points>0 end,"boss "..i)
        UI.toggleHints()
        task.wait(.25)
        checkText(gui.Hunt)
        UI.toggleHints()
        UI.stats()
        task.wait(.34)
        assert(gui.Hunt.Progress.Visible)
        checkText(gui.Hunt)
        if i==1 then layouts(gui.Hunt,gui.Hunt.Progress) end
        send("up",4)
        UI.stats()
        send("skill")
        send("second")
        expect(function() return me.mods[4]==1 and me.cooldown>0 and me.other>0 end,"powers "..i)
        task.wait(1.58)
        if i==2 then
            check:FireServer("rival")
            expect(function()
                for _,obj in workspace.Wildlife:GetDescendants() do
                    if obj:IsA("TextLabel") and obj.Text=="Rival" then return true end
                end
            end,"replicated rival")
            local count=0
            for _,obj in workspace.Wildlife:GetChildren() do
                if obj:GetAttribute("LocalSkin") then
                    assert(obj:FindFirstChild("LocalTrail",true))
                    count+=1
                else assert(not obj:FindFirstChild("LocalTrail",true)) end
            end
            assert(count==1,"Private cosmetics")
            print("[DK2] Passed private cosmetics after evolution and path change")
            local old=me.kills
            held=true
            expect(function() return me.kills>old end,"PvP knockout")
            held=false
            check:FireServer("clearRival")
            check:FireServer("thirst")
            expect(function() return me.respawn>0 and me.rank==1 and me.cause=="Thirst" end,"dehydration reset")
            expect(function() return me.respawn==0 and me.health==me.max and me.water>=99 end,"fresh spawn")
        end
        if i==1 or i==3 or i==4 then
            local k=i==4 and 2 or i
            check:FireServer("arena",k)
            expect(function() return me.boss~=nil end,"in arena "..k)
            expect(function() return next(require(Store.Effects).active)~=nil end,"telegraph "..k)
            checkText(gui.Hunt)
            task.wait(2)
        end
        check:FireServer("exit")
        task.wait(.27)
        tap(K.P)
        assert(UI.confirming())
        tap(K.Return)
        expect(function() return not me and gui.WildCrown.Enabled end,"P and Enter return "..i)
        task.wait(.78)
    end
    assert(next(overflows)==nil,"Text overflows: "..tostring(next(overflows)))
    print("[DK2] Text fit",true)
end)
check:FireServer("result",ok and "PASS" or tostring(err))
]==]
local result=test:ExecutePlayModeAsync({})
print("[DK2] Result",result)
assert(result=="PASS",tostring(result))
