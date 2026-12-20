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
local yaw,zoom,angle=0,32,.67
local clock,turn,held,acc=0,false,false,0
local nums={[K.One]=1,[K.Two]=2,[K.Three]=3,[K.Four]=4}
local down={}

local function release()
    down={}
    held=false
    turn=false
    Input.MouseBehavior=Enum.MouseBehavior.Default
end

local function send(kind,arg)
    if kind=="choose" then
        if not me then wire:FireServer(kind,arg) end
    elseif me then wire:FireServer(kind,arg) end
end
UI.send=send
local function key(k,virtual)
    return down[k] or (virtual and UI.keys[virtual])
end
Input.InputBegan:Connect(function(i,used)
    if used then return end
    if not me then
        if nums[i.KeyCode] then send("choose",nums[i.KeyCode]) end
        return
    end
    down[i.KeyCode]=true
    if i.UserInputType==Enum.UserInputType.MouseButton2 then
        turn=true
        Input.MouseBehavior=Enum.MouseBehavior.LockCurrentPosition
    elseif i.UserInputType==Enum.UserInputType.MouseButton1 or i.KeyCode==K.F then
        held=true
        send("attack")
    elseif i.KeyCode==K.Space then send("jump")
    elseif i.KeyCode==K.E then send("skill")
    elseif nums[i.KeyCode] and me.rank==6 then send("up",nums[i.KeyCode]) end
end)
Input.InputEnded:Connect(function(i)
    down[i.KeyCode]=nil
    if i.UserInputType==Enum.UserInputType.MouseButton2 then
        turn=false
        Input.MouseBehavior=Enum.MouseBehavior.Default
    elseif i.UserInputType==Enum.UserInputType.MouseButton1 or i.KeyCode==K.F then held=false end
end)
Input.WindowFocusReleased:Connect(release)
Input.InputChanged:Connect(function(i)
    if not me then return end
    if i.UserInputType==Enum.UserInputType.MouseWheel then
        zoom=math.clamp(zoom-i.Position.Z*2.5,18,52)
    elseif turn and i.UserInputType==Enum.UserInputType.MouseMovement then
        yaw-=i.Delta.X*.005
        angle=math.clamp(angle+i.Delta.Y*.004,.34,1.18)
    end
end)
Input.TouchMoved:Connect(function(i,used)
    if used or not me then return end
    yaw-=i.Delta.X*.005
    angle=math.clamp(angle+i.Delta.Y*.004,.39,1.17)
end)

local function move()
    local x=(key(K.D) and 1 or 0)-(key(K.A) and 1 or 0)+UI.stick.X
    local z=(key(K.S) and 1 or 0)-(key(K.W) and 1 or 0)+UI.stick.Y
    local lift=(key(K.Space,"jump") and 1 or 0)-((key(K.LeftControl,"down") or key(K.Q)) and 1 or 0)
    local v=vec(x,0,z)
    if v.Magnitude>1 then v=v.Unit end
    v=CFrame.Angles(0,yaw,0):VectorToWorldSpace(v)
    wire:FireServer("move",v.X,v.Z,lift,key(K.LeftShift,"run")==true,held or UI.keys.attack==true)
end

wire.OnClientEvent:Connect(function(kind,a,b,c)
    if kind=="state" then
        if not me then
            release()
            yaw,angle,zoom=0,(a.path==3 and .93 or .66),a.path==4 and 34 or 27
            UI.inMenu(false)
            UI.message("Prati zlatne iskre",a.path==2 and "Svaka iskra ti donosi 7 XP." or "Skupi tri iskre za prvu evoluciju.",3.6)
        end
        me=a
        View.sync(a,b,c)
        UI.update(a)
    elseif kind=="menu" then
        release()
        me=nil
        UI.inMenu(true)
        View.clear()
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
Run:BindToRenderStep("DivljaKruna",Enum.RenderPriority.Camera.Value+5,function(dt)
    clock+=dt
    local t=os.clock()
    UI.frame(t)
    if me then
        acc+=dt
        if acc>=1/20 then
            acc%=1/20
            move()
        end
        local tilt=me.path==3 and math.max(.8,angle) or angle
        local offset=vec(math.sin(yaw)*math.cos(tilt),math.sin(tilt),math.cos(yaw)*math.cos(tilt))*zoom
        View.frame(me,dt,t,offset)
    else
        local a=.47+.07*math.sin(clock*.17)
        View.camera(vec(-14,12,-7),vec(128*math.sin(a),43,128*math.cos(a)))
    end
end)
print("[DK] Client ready")
