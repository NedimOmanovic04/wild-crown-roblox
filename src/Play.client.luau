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
local flight=require(Store:WaitForChild("Flight"))
-- The body, attacks and flight use yaw/angle. Only the camera and map use
-- these extra offsets, so looking back never steers a held key or stick.
local yaw,zoom,angle=0,18,.25
local pan,peek=0,0
local ignoreDelta=false
local cursor,focused=false,true
local systemMenu=game:GetService("GuiService")
local clock,turn,held,acc=0,false,false,0
local nums={[K.One]=1,[K.Two]=2,[K.Three]=3,[K.Four]=4,[K.Five]=5}
local mouseX,mouseY=0,0

local function release()
    UI.setFreeLook(false)
    pan,peek=0,0
    mouseX,mouseY=0,0
    ignoreDelta=true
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
-- Movement is sampled independently of mouse capture. Pressing Alt or
-- changing a panel while holding W must not swallow the held key.
local function pressed(k)
    return Input:IsKeyDown(k)
end
local function key(k,virtual)
    return pressed(k) or (virtual and UI.keys[virtual])
end
local function hasFocus()
    return focused and not systemMenu.MenuIsOpen and not Input:GetFocusedTextBox()
end
local function playing()
    return me and me.respawn<=0 and not UI.modal() and hasFocus()
end
local function began(i,used)
    if not hasFocus() then return end
    local k=i.KeyCode
    if not me then
        if not used and nums[k] then send("choose",nums[k]) end
        return
    end
    if UI.confirming() then
        if k==K.P then UI.switchPath()
        elseif k==K.Return or k==K.KeypadEnter then UI.confirmSwitch() end
        return
    end
    if k==K.I then UI.bag() return end
    if used then return end
    if k==K.P then UI.switchPath() return end
    if k==K.M then UI.book() return end
    if k==K.B then UI.stats() return end
    if k==K.H then UI.toggleHints() return end
    if UI.modal() then
        if UI.spending() and nums[k] and me.points>0 then send("up",nums[k]) end
        return
    end
    if k==K.C and playing() then
        UI.setFreeLook(true)
        return
    end
    if k==K.LeftAlt or k==K.RightAlt then
        cursor=not cursor
        release()
        return
    end
    if i.UserInputType==Enum.UserInputType.MouseButton2 then
        if cursor then turn=true Input.MouseBehavior=Enum.MouseBehavior.LockCurrentPosition end
    elseif i.UserInputType==Enum.UserInputType.MouseButton1 or i.KeyCode==K.F then
        held=true
        send("attack")
    elseif i.KeyCode==K.Space and me.path~=4 then send("jump")
    elseif i.KeyCode==K.E then send("skill")
    elseif i.KeyCode==K.R then send("second")
    elseif nums[i.KeyCode] and me.points>0 then send("up",nums[i.KeyCode]) end
end
Input.InputBegan:Connect(began)
local function ended(i)
    if i.KeyCode==K.C then
        -- Discard unrendered look input instead of turning on the release frame.
        mouseX,mouseY=0,0
        ignoreDelta=true
        UI.setFreeLook(false)
    elseif i.UserInputType==Enum.UserInputType.MouseButton2 then
        turn=false
        if cursor then Input.MouseBehavior=Enum.MouseBehavior.Default end
    elseif i.UserInputType==Enum.UserInputType.MouseButton1 or i.KeyCode==K.F then held=false end
end
Input.InputEnded:Connect(ended)
Input.WindowFocusReleased:Connect(function() focused=false release() end)
Input.WindowFocused:Connect(function() focused=true end)
systemMenu.MenuOpened:Connect(release)
Input.TextBoxFocused:Connect(release)
local function wrap(a) return (a+math.pi)%(2*math.pi)-math.pi end
local function pitch(a)
    if me and me.path==4 then return math.clamp(a,-1.38,1.38) end
    return math.clamp(a,-.69,1.24)
end
local function rotate(dx,dy)
    if UI.freeLook then
        pan=wrap(pan-dx*.0048)
        peek=pitch(angle+peek+dy*.0038)-angle
    else
        yaw=wrap(yaw-dx*.0048)
        angle=pitch(angle+dy*.0038)
    end
end
-- Keep every mouse event between frames. Reading just GetMouseDelta after
-- resetting LockCenter could lose motion when keyboard input was also busy.
local function changed(i)
    if not playing() then return end
    if i.UserInputType==Enum.UserInputType.MouseWheel then
        zoom=math.clamp(zoom-i.Position.Z*2,2,52)
    elseif i.UserInputType==Enum.UserInputType.MouseMovement and (turn or not cursor or UI.freeLook) then
        mouseX+=i.Delta.X
        mouseY+=i.Delta.Y
    end
end
Input.InputChanged:Connect(changed)
-- Touch ownership is decided on touch-down, independently of the
-- joystick and action fingers. Crossing another control keeps ownership.
UI.look=function(dx,dy)
    if playing() then rotate(dx*1.23,dy*1.23) end
end

local function updateLook(dt)
    local active=playing()
    if not active and UI.freeLook then release() end
    if not UI.freeLook and (pan~=0 or peek~=0) then
        local decay=math.exp(-dt*17)
        pan,peek=pan*decay,peek*decay
        if math.abs(pan)+math.abs(peek)<.001 then pan,peek=0,0 end
    end
    local lock=active and Input.MouseEnabled and not UI.touch and (not cursor or UI.freeLook)
    local drag=active and cursor and turn
    local mode=lock and Enum.MouseBehavior.LockCenter or
        (drag and Enum.MouseBehavior.LockCurrentPosition or Enum.MouseBehavior.Default)
    if Input.MouseBehavior~=mode then Input.MouseBehavior=mode end
    if Input.MouseIconEnabled==lock then Input.MouseIconEnabled=not lock end
    if lock or drag then
        local dx,dy=mouseX,mouseY
        if dx==0 and dy==0 and not ignoreDelta then
            local delta=Input:GetMouseDelta()
            dx,dy=delta.X,delta.Y
        end
        rotate(dx,dy)
    end
    ignoreDelta=false
    mouseX,mouseY=0,0
end

local function move()
    if not playing() then wire:FireServer("move",0,0,0,false,false,false) return end
    local x=(key(K.D) and 1 or 0)-(key(K.A) and 1 or 0)+UI.stick.X
    local z=(key(K.S) and 1 or 0)-(key(K.W) and 1 or 0)+UI.stick.Y
    local lift=(key(K.Space,"jump") and 1 or 0)-((key(K.LeftControl,"down") or key(K.Q)) and 1 or 0)
    local v=vec(x,0,z)
    if me.path==4 then
        v,lift=flight(x,z,yaw,angle,Vector3)
    else
        if v.Magnitude>1 then v=v.Unit end
        v=CFrame.Angles(0,yaw,0):VectorToWorldSpace(v)
    end
    wire:FireServer("move",v.X,v.Z,lift,key(K.LeftShift,"run")==true,held or UI.keys.attack==true,key(K.G,"drink")==true,yaw)
end

wire.OnClientEvent:Connect(function(kind,a,b,c,d)
    if kind=="state" then
        if not me then
            release()
            yaw,angle,zoom=0,a.path==4 and 0 or (a.path==3 and .16 or .28),17
            cursor=false
            UI.inMenu(false)
        end
        me=a
        View.sync(a,b,c,d)
        UI.update(a,c,d,yaw+pan,b)
    elseif kind=="menu" then
        release()
        me=nil
        UI.inMenu(true)
        UI.journal(a)
        View.clear()
    elseif kind=="inventory" then
        View.style(a.skin,a.trail)
        UI.inventory(a,b)
    elseif kind=="loading" then
        UI.inventory(nil)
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
-- Roblox's default character thumbstick must not cover our custom pad.
if Input.TouchEnabled then
    task.spawn(function()
        local scripts=game:GetService("Players").LocalPlayer:WaitForChild("PlayerScripts")
        local module=scripts:WaitForChild("PlayerModule",10)
        if module then require(module):GetControls():Disable() end
    end)
end
-- The default chat expands on hover, on top of the inventory and map.
-- Remember the current chat setting and restore it when the panel closes.
local modal,restoreChat=false,false
local function syncChat()
    local open=UI.modal()
    if modal==open then return end
    modal=open
    pcall(function()
        if open then restoreChat=Gui:GetCoreGuiEnabled(Enum.CoreGuiType.Chat) end
        if restoreChat then Gui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat,not open) end
    end)
end
UI.inMenu(true)
UI.resize()
wire:FireServer("journal")
Run:BindToRenderStep("WildCrown",Enum.RenderPriority.Camera.Value+5,function(dt)
    clock+=dt
    local t=os.clock()
    UI.frame(t,dt)
    syncChat()
    if me then
        updateLook(dt)
        acc+=dt
        if acc>=1/20 then
            acc%=1/20
            move()
        end
        local bearing,tilt=yaw+pan,pitch(angle+peek)
        local distance=zoom
        local offset=vec(math.sin(bearing)*math.cos(tilt),math.sin(tilt),math.cos(bearing)*math.cos(tilt))*distance
        local position=View.frame(me,dt,t,offset,yaw)
        UI.navigation(me,bearing,position or me.pos)
    else
        if not Input.MouseIconEnabled then Input.MouseIconEnabled=true end
        local a=.53+.17*math.sin(clock*.12)
        View.camera(vec(-108,15,42),vec(163*math.sin(a),63,163*math.cos(a)))
    end
end)
print("[DK2] Client ready")
