local Store=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Input=game:GetService("UserInputService")
local Gui=game:GetService("StarterGui")
local wire=Store:WaitForChild("Wild")
local K=Enum.KeyCode
local vec=Vector3.new
local me=nil
local function cameraMode()
    if workspace.CurrentCamera then workspace.CurrentCamera.CameraType=Enum.CameraType.Scriptable end
end
cameraMode()
local View=require(Store:WaitForChild("View"))
local UI=require(Store:WaitForChild("Interface"))
local yaw,zoom,angle=0,18,.25
local cursor,focused=false,true
local systemMenu=game:GetService("GuiService")
local clock,turn,held,acc=0,false,false,0
local nums={[K.One]=1,[K.Two]=2,[K.Three]=3,[K.Four]=4,[K.Five]=5}
local down={}

local function release()
    down={}
    held=false
    turn=false
    Input.MouseIconEnabled=true
    Input.MouseBehavior=Enum.MouseBehavior.Default
end

local function send(kind,arg)
    if kind=="choose" then
        if not me then wire:FireServer(kind,arg) end
    elseif me then wire:FireServer(kind,arg) end
end
UI.send=send
UI.release=release
local function key(k,virtual)
    return down[k] or (virtual and UI.keys[virtual])
end
Input.InputBegan:Connect(function(i,used)
    if used then return end
    if not me then
        if nums[i.KeyCode] then send("choose",nums[i.KeyCode]) end
        return
    end
    if i.KeyCode==K.LeftAlt or i.KeyCode==K.RightAlt then
        cursor=not cursor
        release()
        return
    end
    if i.KeyCode==K.H then UI.toggleHints() return end
    if i.KeyCode==K.M then UI.book() return end
    if i.KeyCode==K.B then UI.stats() return end
    if UI.modal() then
        if nums[i.KeyCode] and me.points>0 then send("up",nums[i.KeyCode]) end
        return
    end
    down[i.KeyCode]=true
    if i.UserInputType==Enum.UserInputType.MouseButton2 then
        if cursor then turn=true Input.MouseBehavior=Enum.MouseBehavior.LockCurrentPosition end
    elseif i.UserInputType==Enum.UserInputType.MouseButton1 or i.KeyCode==K.F then
        held=true
        send("attack")
    elseif i.KeyCode==K.Space then send("jump")
    elseif i.KeyCode==K.E then send("skill")
    elseif i.KeyCode==K.R then send("second")
    elseif nums[i.KeyCode] and me.points>0 then send("up",nums[i.KeyCode]) end
end)
Input.InputEnded:Connect(function(i)
    down[i.KeyCode]=nil
    if i.UserInputType==Enum.UserInputType.MouseButton2 then
        turn=false
        Input.MouseBehavior=Enum.MouseBehavior.Default
    elseif i.UserInputType==Enum.UserInputType.MouseButton1 or i.KeyCode==K.F then held=false end
end)
Input.WindowFocusReleased:Connect(function() focused=false release() end)
Input.WindowFocused:Connect(function() focused=true end)
systemMenu.MenuOpened:Connect(release)
local function rotate(dx,dy)
    yaw=(yaw-dx*.0048+math.pi)%(2*math.pi)-math.pi
    angle=math.clamp(angle+dy*.0038,-.69,1.24)
end
Input.InputChanged:Connect(function(i)
    if not me or UI.modal() then return end
    if i.UserInputType==Enum.UserInputType.MouseWheel then
        zoom=math.clamp(zoom-i.Position.Z*2,2,52)
    elseif turn and i.UserInputType==Enum.UserInputType.MouseMovement then
        rotate(i.Delta.X,i.Delta.Y)
    end
end)
Input.TouchMoved:Connect(function(i,used)
    if used or not me or UI.modal() then return end
    rotate(i.Delta.X,i.Delta.Y)
end)

local function move()
    local x=(key(K.D) and 1 or 0)-(key(K.A) and 1 or 0)+UI.stick.X
    local z=(key(K.S) and 1 or 0)-(key(K.W) and 1 or 0)+UI.stick.Y
    local lift=(key(K.Space,"jump") and 1 or 0)-((key(K.LeftControl,"down") or key(K.Q)) and 1 or 0)
    local v=vec(x,0,z)
    if v.Magnitude>1 then v=v.Unit end
    v=CFrame.Angles(0,yaw,0):VectorToWorldSpace(v)
    if not focused or systemMenu.MenuIsOpen or UI.modal() then wire:FireServer("move",0,0,0,false,false,false) return end
    wire:FireServer("move",v.X,v.Z,lift,key(K.LeftShift,"run")==true,held or UI.keys.attack==true,key(K.G,"drink")==true,yaw)
end

wire.OnClientEvent:Connect(function(kind,a,b,c,d)
    if kind=="state" then
        if not me then
            release()
            yaw,angle,zoom=0,a.path==3 and .16 or .28,17
            cursor=false
            UI.inMenu(false)
            if UI.hints then UI.message("Follow the sparks to food",({"Catch green glowbugs or hunt for food.","Look for red berries.","Eat krill. Dive for bonus XP.","Fly low to gather berries and glowbugs.","Leap across lily pads. Dive with Q."})[a.path],3.6) end
        end
        me=a
        View.sync(a,b,c,d)
        UI.update(a,c,d,yaw,b)
    elseif kind=="menu" then
        release()
        me=nil
        UI.inMenu(true)
        UI.journal(a)
        View.clear()
    elseif kind=="journal" then
        UI.journal(a)
    elseif kind=="effect" and me then
        View.effect(me,a,b,c)
        UI.event(me,a,b,c)
    end
end)

pcall(function()
    if Run:IsStudio() then Gui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat,false) end
    Gui:SetCoreGuiEnabled(Enum.CoreGuiType.Health,false)
    Gui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,false)
    Gui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false)
end)
UI.inMenu(true)
UI.resize()
wire:FireServer("journal")
Run:BindToRenderStep("WildCrown",Enum.RenderPriority.Camera.Value+5,function(dt)
    clock+=dt
    local t=os.clock()
    UI.frame(t)
    if me then
        local locked=focused and Input.MouseEnabled and not UI.touch and not UI.modal() and
            not cursor and not systemMenu.MenuIsOpen and not Input:GetFocusedTextBox() and me.respawn<=0
        if locked then
            Input.MouseBehavior=Enum.MouseBehavior.LockCenter
            local delta=Input:GetMouseDelta()
            rotate(delta.X,delta.Y)
        elseif not turn and Input.MouseBehavior==Enum.MouseBehavior.LockCenter then
            Input.MouseBehavior=Enum.MouseBehavior.Default
        end
        if Input.MouseIconEnabled==locked then Input.MouseIconEnabled=not locked end
        acc+=dt
        if acc>=1/20 then
            acc%=1/20
            move()
        end
        local tilt=angle
        local distance=zoom
        local offset=vec(math.sin(yaw)*math.cos(tilt),math.sin(tilt),math.cos(yaw)*math.cos(tilt))*distance
        View.frame(me,dt,t,offset,yaw)
        UI.navigation(me,yaw)
    else
        if not Input.MouseIconEnabled then Input.MouseIconEnabled=true end
        local a=.53+.17*math.sin(clock*.12)
        View.camera(vec(-108,15,42),vec(163*math.sin(a),63,163*math.cos(a)))
    end
end)
print("[DK2] Client ready")
