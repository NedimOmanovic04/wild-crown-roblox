local Store=game:GetService("ReplicatedStorage")
local Input=game:GetService("UserInputService")
local Tween=game:GetService("TweenService")
local A=require(Store:WaitForChild("Atlas"))
local R=require(Store:WaitForChild("Rules"))
local View=require(Store:WaitForChild("View"))
local rgb,vec,off,rel=Color3.fromHex,Vector2.new,UDim2.fromOffset,UDim2.fromScale
local middle=vec(.5,.5)
local ink,cream,muted,gold,sea="101F30","FFFAEB","BDD3DB","FFDB79","74EEE0"
local bold,heavy=Enum.Font.GothamBold,Enum.Font.GothamBlack
local touch=Input.TouchEnabled and not Input.KeyboardEnabled
local UI={touch=touch,stick=vec(0,0),keys={}}

local function new(class,parent,name,properties)
    local o=Instance.new(class)
    o.Name=name
    for key,value in properties do o[key]=value end
    o.Parent=parent
    return o
end
local function round(o,r)
    new("UICorner",o,"Round",{CornerRadius=UDim.new(0,r)})
    return o
end
local function outline(o,c,alpha,width)
    return new("UIStroke",o,"Edge",{Color=rgb(c),Thickness=width or 1.5,Transparency=alpha or .35,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
end
local function layer(parent,name,pos,size,c,r,alpha,anchor)
    local f=new("Frame",parent,name,{
        Position=pos,Size=size,BorderSizePixel=0,BackgroundColor3=rgb(c or ink),
        BackgroundTransparency=alpha or 0,AnchorPoint=anchor or vec(0,0),
    })
    if r then round(f,r) end
    return f
end
local function label(parent,text,x,y,w,h,size,c,font,left)
    return new("TextLabel",parent,"Text",{
        Position=off(x,y),Size=off(w,h),Text=text,TextColor3=rgb(c or cream),
        BorderSizePixel=0,BackgroundTransparency=1,Font=font or bold,
        TextSize=size,TextXAlignment=left and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center,
    })
end
local function button(parent,name,txt,x,y,w,h,c)
    local b=new("TextButton",parent,name,{
        Text=txt,Font=bold,TextSize=16,TextColor3=rgb(cream),Position=off(x,y),
        Size=off(w,h),BorderSizePixel=0,BackgroundColor3=rgb(c or "284050"),AutoButtonColor=true,
    })
    round(b,12)
    return b
end
local function gradient(o,start,finish,degrees)
    return new("UIGradient",o,"Gradient",{Rotation=degrees or 90,Color=ColorSequence.new(rgb(start),rgb(finish))})
end
local function scale(parent)
    return new("UIScale",parent,"Scale",{Scale=1})
end
local function meter(parent,name,x,y,w,h,c)
    local trough=layer(parent,name,off(x,y),off(w,h),"071421",h)
    local fill=layer(trough,"Fill",off(0,0),rel(1,1),c,h)
    return fill
end

local root=game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local top=new("ScreenGui",root,"WildCrown",{
    IgnoreGuiInset=true,ResetOnSpawn=false,DisplayOrder=20,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
})
local overlay=new("ScreenGui",root,"Hunt",{
    ResetOnSpawn=false,DisplayOrder=10,Enabled=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
})
local menu=layer(top,"Choose",rel(0,0),rel(1,1),"061524",nil,.43)
local shade=gradient(menu,"FFFFFF","FFFFFF")
shade.Transparency=NumberSequence.new({
    NumberSequenceKeypoint.new(0,.02),NumberSequenceKeypoint.new(.49,.28),NumberSequenceKeypoint.new(1,0)
})
local board=layer(menu,"Paths",rel(.5,.51),off(950,566),ink,nil,1,middle)
local zoom=scale(board)
local header=layer(board,"Title",UDim2.new(.5,0,0,0),off(600,152),ink,nil,1,vec(.5,0))
local mark=layer(header,"Crown",off(300,20),off(46,25),ink,nil,1,middle)
for j=-1,1 do
    local tip=layer(mark,"Tip",off(23+j*15,j==0 and 5 or 11),off(12,12),gold,2,0,middle)
    tip.Rotation=45
    local tooth=layer(mark,"Prong",off(23+j*13,17),off(10,14),gold,2,0,middle)
    tooth.Rotation=-j*22
end
layer(mark,"Trim",off(6,21),off(34,5),gold,2)
local title=label(header,"WILD CROWN",0,38,600,74,63,cream,heavy)
title.TextStrokeColor3=rgb("173246")
title.TextStrokeTransparency=.33
gradient(title,"FFFBEA","FFD571")
label(header,"WILDLANDS",0,112,600,29,23,cream,heavy)
for _,x in {97,431} do layer(header,"Rule",off(x,126),off(72,2),gold,2,.32) end

local cards,portraits,earned={},{},{}
for i,path in R.paths do
    local card=button(board,"Path"..i,"",0,0,222,306,"FFFFFF")
    card.AutoButtonColor=false
    card.AnchorPoint=middle
    local cardScale=scale(card)
    local edge=outline(card,path.color,.22,2)
    local bg=gradient(card,({"684036","3C5545","205575","6F4A35","276957"})[i],"102338")
    bg.Offset=vec(0,-.1)
    local num=layer(card,"Number",off(13,13),off(29,29),ink,9,.32)
    label(num,tostring(i),0,0,29,29,15,path.color,heavy)
    local circle=layer(card,"Moon",off(111,97),off(133,133),path.color,90,.88,middle)
    outline(circle,path.color,.8,1.3)
    for j=1,7 do
        local angle=j*2.4
        local d=j%2==0 and 4 or 6
        local spark=layer(card,"Glow",off(110+83*math.cos(angle),98+69*math.sin(angle)),off(d,d),path.color,1,.27)
        spark.Rotation=45
    end
    local vp=new("ViewportFrame",card,"Form",{Size=off(220,186),Position=off(1,4),BackgroundTransparency=1})
    portraits[i]=View.portrait(vp,i,R.maxRank)
    label(card,path.title,0,187,222,33,23,cream,heavy)
    label(card,path.forms[1].."  →  "..path.forms[R.maxRank],0,218,222,25,16,path.color)
    local cta=layer(card,"Choose",off(15,254),off(192,37),path.color,10)
    label(cta,"PLAY",0,0,192,37,16,ink,heavy)
    local function hover(state)
        Tween:Create(cardScale,TweenInfo.new(.15),{Scale=state and 1.043 or 1}):Play()
        edge.Transparency=state and 0 or .22
    end
    card.MouseEnter:Connect(function() hover(true) end)
    card.MouseLeave:Connect(function() hover(false) end)
    card.Activated:Connect(function()
        if UI.send then UI.send("choose",i) hover(false) end
    end)
    cards[i]=card
    earned[i]=label(card,"★",177,12,34,29,20,gold,heavy)
    earned[i].Visible=false
end
local tip=label(board,touch and "Tap a path to start your adventure." or "1 – 5   Choose     •     P   Switch path     •     M   Map     •     Alt   Cursor",0,0,650,32,17,cream)
tip.AnchorPoint=vec(.5,0)
tip.TextStrokeTransparency=.5


local map=require(Store:WaitForChild("Map"))(overlay,layer,button,label,scale,outline)
local hud=layer(overlay,"Status",off(12,7),off(258,160),ink,17,.066)
local hudScale=scale(hud)
outline(hud,"98D9D2",.62)
local badge=layer(hud,"Stage",off(12,11),off(37,37),gold,12)
local rank=label(badge,"1",0,0,37,37,21,ink,heavy)
local name=label(hud,"",58,7,192,23,19,cream,heavy,true)
local nextForm=label(hud,"",58,30,198,19,14,muted,bold,true)
local rows={}
for j,data in {{"Health","69E3AA"},{"XP",gold},{"Food","FFA66C"},{"Water","76DAFC"},{"Power","C4ACFF"}} do
    local y=47+(j-1)*21
    local h=label(hud,j==5 and "Stamina" or data[1],12,y+5,69,21,14,data[2],bold,true)
    local fill=meter(hud,data[1],80,y+12,95,8,data[2])
    local value=label(hud,"",177,y+6,77,19,14,cream)
    rows[j]={fill,value,h,data[2]}
end

local info=layer(overlay,"Options",UDim2.new(1,-12,0,7),off(190,227),ink,nil,1,vec(1,0))
local infoScale=scale(info)
local open=map.minimap(info,touch)
local swap=button(info,"Path",touch and "Switch path" or "P   Switch path",0,132,190,33,"194359")
swap.TextSize=15
outline(swap,"77E8D8",.46)
local pointsBtn=button(info,"Skills",touch and "Skills" or "B  Skills",0,171,104,31,ink)
pointsBtn.TextSize=14
local hints=button(info,"Hints",touch and "Tips" or "H  Tips",110,171,80,31,ink)
hints.TextSize=14
local score=label(info,"",0,204,190,23,14,cream)
score.TextStrokeTransparency=.12
local confirm=layer(overlay,"Confirm",rel(.5,.48),off(388,169),ink,20,.02,middle)
local confirmScale=scale(confirm)
confirm.ZIndex=8
outline(confirm,gold,.4)
confirm.Visible=false
label(confirm,"Switch paths?",0,15,388,34,23,gold,heavy)
label(confirm,"Start at stage 1 and keep your upgrades.",0,57,388,30,15,cream)
local cancel=button(confirm,"Stay",touch and "Stay" or "P   Stay",20,102,167,45,"385265")
local go=button(confirm,"Leave",touch and "Switch" or "Enter   Switch",201,102,167,45,"A84D3D")


local toast=layer(overlay,"Compass",UDim2.new(.5,0,0,7),off(410,59),ink,15,.09,vec(.5,0))
local toastScale=scale(toast)
local notice=label(toast,"",0,3,410,26,19,gold,heavy)
local note=label(toast,"",0,30,410,23,15,cream)
local arrow=label(toast,"▲",12,4,24,24,18,sea,heavy)
local bossBar=meter(toast,"Boss",12,54,386,5,"FF6C5F")
bossBar.Parent.Visible=false
local toastEnd=0
local active,warning
function UI.message(main,small,duration)
    note.TextColor3=rgb(cream)
    notice.Text,note.Text=main,small or ""
    arrow.Visible=false
    toastEnd=os.clock()+(duration or 2.45)
end

local actions=layer(overlay,"Controls",UDim2.new(.5,0,1,-10),off(774,60),ink,16,.065,vec(.5,1))
local actionsScale=scale(actions)
UI.hints=false
actions.Visible=false
function UI.toggleHints()
    UI.hints=not UI.hints
    hints.Text=UI.hints and (touch and "Hide tips" or "H  Hide") or (touch and "Tips" or "H  Tips")
    actions.Visible=UI.hints and not touch
end
hints.Activated:Connect(UI.toggleHints)
local control=label(actions,"",0,4,774,25,16,cream)
local skill=label(actions,"",0,29,774,25,15,gold)
local panel=layer(overlay,"Progress",rel(.5,.485),off(552,376),ink,20,.01,middle)
panel.ZIndex=12
panel.Active=true
outline(panel,gold,.35)
local panelScale=scale(panel)
panel.Visible=false
local points=label(panel,"",21,12,462,34,22,gold,heavy,true)
local upgrades={}
for i,text in R.skills do
    local b=button(panel,"Stat"..i,"",19+(i-1)%2*264,55+math.floor((i-1)/2)*51,250,44,"284657")
    b.Activated:Connect(function() UI.send("up",i) end)
    upgrades[i]={b,text}
end
local description=label(panel,"",22,157,508,42,15,muted)
description.TextWrapped=true
local skillTitle=label(panel,"",22,209,508,23,17,sea,heavy,true)
local skillDescription=label(panel,"",22,234,508,22,16,cream,bold,true)
local otherTitle=label(panel,"",22,267,508,23,17,sea,heavy,true)
local otherDescription=label(panel,"",22,291,508,22,16,cream,bold,true)
local mission=label(panel,"",22,325,507,37,15,gold)
mission.TextWrapped=true
local closePanel=button(panel,"Close","×",495,12,38,34)
local function dismiss()
    panel.Visible=false
    confirm.Visible=false
    if map.visible() then map.toggle() end
end
local function neutral()
    UI.keys={}
    if UI.release then UI.release() end
end
function UI.book()
    if not active or active.respawn>0 then return end
    local show=not map.visible()
    dismiss()
    neutral()
    if show then map.toggle() end
end
function UI.stats()
    if not active or active.respawn>0 then return end
    local show=not panel.Visible
    dismiss()
    neutral()
    panel.Visible=show
end
function UI.switchPath()
    if not active or active.respawn>0 then return end
    local show=not confirm.Visible
    dismiss()
    neutral()
    confirm.Visible=show
end
function UI.confirmSwitch()
    if not confirm.Visible then return end
    dismiss()
    neutral()
    UI.send("menu")
end
function UI.confirming() return confirm.Visible end
function UI.spending() return panel.Visible end
function UI.modal() return panel.Visible or map.visible() or confirm.Visible end
open.Activated:Connect(UI.book)
pointsBtn.Activated:Connect(UI.stats)
closePanel.Activated:Connect(dismiss)
swap.Activated:Connect(UI.switchPath)
cancel.Activated:Connect(dismiss)
go.Activated:Connect(UI.confirmSwitch)
local touchPad=layer(overlay,"Touch",UDim2.new(1,-16,1,-22),off(223,153),ink,nil,1,vec(1,1))
local touchScale=scale(touchPad)
touchPad.Visible=touch
local pad=layer(overlay,"Movement",UDim2.new(0,27,1,-27),off(140,140),ink,80,.38,vec(0,1))
local padScale=scale(pad)
pad.Visible=touch
pad.Active=true
local knob=layer(pad,"Compass",rel(.5,.5),off(51,51),"F6E9BC",55,.14,middle)
local drag
local function slide(input)
    local offset=vec(input.Position.X,input.Position.Y)-pad.AbsolutePosition-pad.AbsoluteSize/2
    local normalized=offset/(pad.AbsoluteSize.X*.36)
    UI.stick=normalized.Magnitude>1 and normalized.Unit or normalized
    knob.Position=rel(.5+.36*UI.stick.X,.5+.36*UI.stick.Y)
end
pad.InputBegan:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.Touch then drag=i slide(i) end
end)
Input.InputChanged:Connect(function(i) if i==drag then slide(i) end end)
Input.InputEnded:Connect(function(i)
    if i==drag then drag=nil UI.stick=vec(0,0) knob.Position=rel(.5,.5) end
end)
local function touchKey(key,str,x,y,w,h,c)
    local b=button(touchPad,key,str,x,y,w,h,c)
    b.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.Touch then
            UI.keys[key]=true
            if key=="attack" or key=="jump" or key=="skill" or key=="second" then UI.send(key) end
        end
    end)
    b.InputEnded:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.Touch then UI.keys[key]=false end
    end)
    return b
end
touchKey("attack","Attack",127,81,93,70,"AA5538")
touchKey("run","Sprint",31,98,87,53,ink)
local high=touchKey("jump","Jump",139,20,81,53,ink)
local low=touchKey("down","Down",51,35,78,52,ink)
local magic=touchKey("skill","Skill",38,-25,85,50,"634393")
local extra=touchKey("second","Skill 2",136,-35,85,48,"8E5041")
local drinkKey=touchKey("drink","Drink", -47,95,70,57,"176B8C")
local respawn=layer(overlay,"Respawn",rel(.5,.49),off(397,95),ink,16,.06,middle)
local respawnScale=scale(respawn)
local returned=label(respawn,"",0,11,397,38,21,gold,heavy)
local cause=label(respawn,"",0,49,397,30,15,cream)
respawn.Visible=false


local progress=R.quest
local lastSize
function UI.resize()
    local size=workspace.CurrentCamera.ViewportSize
    -- A hidden Studio test or a minimized player may report 1x1.
    if size.X<240 or size.Y<180 then
        if lastSize then return end
        size=vec(1366,768)
    end
    if size==lastSize then return end
    lastSize=size
    local narrow=size.X/size.Y<1.19
    local w,h=narrow and 510 or 1198,narrow and 1209 or 536
    board.Size=off(w,h)
    for i,card in cards do
        local row=narrow and math.floor((i-1)/2) or 0
        local col=narrow and (i==5 and .5 or (i-1)%2) or (i-1)
        card.Position=off(w/2+(col-(narrow and .5 or 2))*238,318+row*323)
    end
    tip.TextSize=narrow and 14 or 17
    tip.Position=UDim2.new(.5,0,1,-44)
    zoom.Scale=math.min((size.X-18)/w,(size.Y-34)/h,1.65)

    local unit=math.clamp(math.min(size.X/976,size.Y/495),.59,1.32)
    hudScale.Scale=unit
    infoScale.Scale=math.min(unit,(size.X-258*unit-34)/190)
    if touch and size.X>size.Y then
        -- Keep both rows above the action buttons in short landscape views.
        infoScale.Scale=math.min(infoScale.Scale,math.max(.5,(size.Y-78-205*math.clamp(size.Y/581,.61,1.22))/227))
    end
    panelScale.Scale=math.min((size.X-26)/552,(size.Y-83)/376,1.25)
    actionsScale.Scale=math.min((size.X-22)/774,unit*1.05)
    local space=(size.X-258*unit-190*infoScale.Scale-45)/410
    toastScale.Scale=math.max(.62,math.min(unit*1.1,space))
    toast.Position=space<.62 and UDim2.new(.5,0,0,math.max(160*unit,227*infoScale.Scale)+14) or UDim2.new(.5,129*unit-95*infoScale.Scale,0,7)
    confirmScale.Scale=math.min(size.X/428,math.max(.8,unit))
    respawnScale.Scale=confirmScale.Scale
    touchScale.Scale=math.clamp(math.min(size.X/722,size.Y/581),.61,1.22)
    padScale.Scale=touchScale.Scale
    map.resize(size)
    if touch then
        actions.Visible=false
        pad.Position=UDim2.new(0,14,1,-13)
        touchPad.Position=UDim2.new(1,-13,1,-12)
    end
end

function UI.journal(book)
    for i,star in earned do star.Visible=R.maskHas(book.forms,i) end
end
function UI.inMenu(on)
    top.Enabled=on
    overlay.Enabled=not on
    dismiss()
    toastEnd=0
    active,warning=nil,nil
    map.reset()
    UI.keys={}
    UI.stick=vec(0,0)
    drag=nil
    knob.Position=rel(.5,.5)
end

function UI.event(me,event,x,n)
    if event=="catch" then UI.message("Snap Lunge","Prey caught!",1.1)
    elseif event=="surface" then UI.message("Rise to launch","Surface near the bank first.",1.2)
    elseif event=="charge" or event=="dive" then
        UI.message(event=="dive" and "Diving strike" or "Charging strike","Bonus damage",.74)
    elseif event=="evolve" then
        UI.message(R.paths[me.path].forms[x],x==R.maxRank and "Final form  •  Your ultimate is ready!" or "Evolved  •  Health restored",2.5)
    elseif event=="point" then UI.message("Skill point earned","Open Skills to spend your point.")
    elseif event=="stat" then UI.message(R.skills[x].." +1","Upgrade equipped.")
    elseif event=="lesson" and UI.hints then UI.message("Challenge complete","+"..n.." XP",1.6)
    elseif event=="kill" and UI.hints and os.clock()>toastEnd then UI.message("Successful hunt","+"..x.." XP",1.45)
    elseif event=="wait" then UI.message("Still in combat","Wait three seconds after combat.")
    elseif event=="trail" then
        local route=A.trails[me.path]
        if x==#route.gates then
            UI.message("Meet "..route.spirit.."!","Trail complete   •   +"..n.." XP",3.3)
        elseif os.clock()>toastEnd then
            UI.message(route.name.."  "..x.."/"..#route.gates,"+"..n.." XP   •   Stamina restored",1.25)
        end
    elseif event=="mark" then UI.message(A.marks[x].name,"Discovered   +"..n.." XP")
    elseif event=="ambush" then UI.message("Ambush!","Bonus damage on your first hit")
    elseif event=="need" then
        map.need(x)
        UI.message(x=="food" and "Find food!" or "Find water!","Follow the arrow to the nearest source.")
    elseif event=="water" and UI.hints then UI.message("Thirst quenched","Water restored.",1.15)
    elseif event=="boss" then UI.message(A.guardians[x].name,"The guardian wakes. Dodge the red zones!",1.95)
    elseif event=="phase" then UI.message("Phase two","Attacks are getting faster!",.87)
    elseif event=="trophy" then UI.message("Trophy  •  "..A.guardians[x].name,"+"..n.." XP   •   Medallion unlocked",3.3)
    elseif event=="closer" then UI.message("No prey nearby","Move closer to call your pack.",1.35)
    elseif event=="reborn" then UI.message("Phoenix reborn","Health restored.")
    elseif event=="power" and UI.hints then
        UI.message(x==1 and R.paths[me.path].skill or R.paths[me.path].second,R.abilities[me.path][x],1.2)
    end
end

local alerts={impact="Get out of the red circle!",line="Dodge sideways out of the red lane!",frost="Dodge the ice!",ring="Enter the teal circle or leave the ring!",surge="Swim out of the vortex!"}
local function row(i,n,max,txt)
    rows[i][1].Size=rel(math.clamp(n/max,0,1),1)
    rows[i][2].Text=txt
    local danger=(i==3 or i==4 or i==1) and n<max*.26
    rows[i][1].BackgroundColor3=rgb(danger and "FF585B" or rows[i][4])
end
local function actionHint(s)
    if s.drink>0 then return "Drinking  •  "..math.floor(s.drink/.012).."%" end
    if s.tired then return "Tired  •  Stand still to recover faster" end
    if s.climb then return "Climbing  •  Hold forward and jump" end
    if s.hidden then return "Hidden  •  Strike for bonus damage" end
    if s.cover then return s.coverType=="timber" and "In cover  •  Stay still to hide" or "In cover  •  Stop sprinting to hide" end
    if s.dive or s.charge then return "Strike now for bonus damage" end
    if s.canDrink and s.path~=3 and (s.water<90 or not R.maskHas(s.quests,2)) then return touch and "Stand still and hold Drink" or "Stand still and hold G to drink" end
    if s.swim and s.path<=2 then return "Swimming" end
    if s.path==3 and s.pos.Y> -4.2 then return touch and "Leap near shore" or "Space  •  Leap from water" end
    if s.points>0 then return touch and "Spend a point in Skills" or "B  •  Upgrade available" end
    if map.target=="trail" and s.trail<#A.trails[s.path].gates then
        return "Follow the rings to meet "..A.trails[s.path].spirit
    end
    return progress(s)
end
local function status(s,yaw)
    local boss=s.boss
    toast.Visible=true
    toast.Size=off(410,59)
    note.Visible=true
    notice.TextColor3=rgb(gold)
    bossBar.Parent.Visible=boss~=nil
    if boss then
        local g=A.guardians[boss.id]
        bossBar.Size=rel(boss.hp/boss.max,1)
        if warning then toastEnd=0 end
        if os.clock()>=toastEnd then
            arrow.Visible=false
            notice.Text=g.name.."  ·  "..boss.hp.." / "..boss.max
            note.Text=warning or (boss.open and "Strike now!   •   +30% damage" or (boss.rage and "Phase two  •  Faster attacks" or "Team up  •  PvP is off in this fight"))
            note.TextColor3=rgb(warning and "FFAB8E" or boss.open and sea or cream)
        end
    elseif os.clock()>=toastEnd then
        local target,dir=map.guide(s,yaw)
        note.TextColor3=rgb(cream)
        local region=A.regions[A.difficulty(s.pos.X,s.pos.Z)]
        arrow.Visible=UI.hints and target~=nil
        if dir then arrow.Rotation=dir end
        notice.Text=UI.hints and target or A.zone(s.pos.X,s.pos.Z).."   ·   "..region.name
        notice.TextColor3=UI.hints and rgb(gold) or rgb(region.color)
        note.Text=actionHint(s)
        if not UI.hints then
            note.Visible=false
            toast.Size=off(410, 34)
            if s.drink>0 then notice.Text=note.Text
            elseif s.hidden then notice.Text=s.coverType=="submerged" and "Hidden   ·   Underwater" or "Hidden   ·   Ambush ready"
            elseif s.dive then notice.Text="Dive ready"
            elseif s.charge then notice.Text="Charge ready"
            elseif s.tired then notice.Text="Exhausted" end
        end
    end
end
function UI.update(s,empty,fields,yaw,units)
    active=s
    map.sync(s,empty,units,yaw)
    warning=nil
    for _,f in fields do
        if f.enemy and s.boss and s.boss.id==f.enemy then warning=alerts[f.kind] break end
    end
    local path=R.paths[s.path]
    local boss=s.rank==R.maxRank
    local fly=s.path>=3
    local full=R.progress(s)>=R.bonusLimit*4
    name.Text=path.forms[s.rank]
    rank.Text=tostring(s.rank)
    badge.BackgroundColor3=rgb(path.color)
    nextForm.Text=boss and "Final form" or "Next · "..path.forms[s.rank+1]
    row(1,s.health,s.max,s.health.."/"..s.max)
    row(2,full and boss and R.costs[s.rank] or s.xp,R.costs[s.rank],full and boss and "MAX" or s.xp.."/"..R.costs[s.rank])
    row(3,s.food,100,s.food.."%")
    row(4,s.water,100,s.water.."%")
    row(5,s.energy,s.limit,s.tired and "Tired" or s.energy.."/"..s.limit)
    score.Text=s.boss and "Team fight" or (s.truce>0 and "PvP in "..math.ceil(s.truce).." s" or "Hunts  "..s.kills..(s.shield>0 and "  ·  Shield "..math.ceil(s.shield) or ""))
    pointsBtn.Text=(touch and "" or "B  ").."Skills"..(s.points>0 and " +"..s.points or "")
    pointsBtn.BackgroundColor3=rgb(s.points>0 and "995323" or ink)
    local keys=s.path==3 and "Space  Rise / Leap    Q  Dive" or (s.path==4 and "Space / Q  Fly    G  Drink" or
        (s.path==5 and "Space  Jump / Rise    Q  Dive    G  Drink" or "Space  Jump    G  Drink"))
    control.Text="WASD  Move    Shift  Sprint    F  Attack    Alt  Cursor    "..keys
    if s.rank>=3 then
        skill.Text="E   "..path.skill..(s.cooldown>0 and "  "..math.ceil(s.cooldown).." s" or "  ✓").."      •      R   "..path.second..(not boss and "  (Stage 8)" or (s.other>0 and "  "..math.ceil(s.other).." s" or "  ✓"))
    else
        skill.Text="Quest  ·  "..progress(s).."     /     Skill at stage 3"
    end
    if panel.Visible then
        points.Text="Skill points   ·   "..s.points..""
        for i,item in upgrades do
            item[1].Text=i.."   "..item[2].."   "..s.mods[i].."/5"..(s.mods[i]<5 and s.points>0 and "   +" or "")
            item[1].TextColor3=rgb(s.mods[i]<5 and s.points>0 and gold or cream)
        end
        description.Text="Earn points at stages 2, 4, 6 and 8, then every 260 XP. Each stamina upgrade adds 22 energy."
        skillTitle.Text=(touch and "I   " or "E   ")..path.skill..(s.rank<3 and "  ·  Stage 3" or "  ·  Cooldown "..(boss and "8" or "11").." s")
        skillDescription.Text=s.path==1 and s.rank<R.maxRank and "One wolf hunts your target. Unlock the pack at stage 8." or R.abilities[s.path][1]
        otherTitle.Text=(touch and "II   " or "R   ")..path.second.."  ·  Stage 8"
        otherDescription.Text=R.abilities[s.path][2]
        mission.Text="Next goal  •  "..progress(s)
    end
    high.Text=s.path==3 and (s.jump>0 and math.ceil(s.jump).." s" or "Up") or (fly and (s.path~=5 or s.diving) and "Up" or "Jump")
    low.Visible=fly
    magic.Visible=s.rank>=3
    magic.Text=s.cooldown>0 and math.ceil(s.cooldown).." s" or "Skill I"
    extra.Visible=boss
    extra.Text=s.other>0 and math.ceil(s.other).." s" or "Skill II"
    drinkKey.Visible=s.canDrink and s.path~=3
    respawn.Visible=s.respawn>0
    if respawn.Visible then
        returned.Text="Respawn in "..math.ceil(s.respawn).." s"
        cause.Text=(s.cause or "").."   •   Return as "..path.forms[s.rank]
        dismiss()
    end
    status(s,yaw)
end
local waypoint=layer(overlay,"Objective",rel(.5,.5),off(22,22),gold,5,.05,middle)
waypoint.Rotation=45
waypoint.Visible=false
outline(waypoint,ink,.02,2)
local icon=label(waypoint,"!",0,0,22,22,17,ink,heavy)
icon.Rotation=-45
local distance=label(overlay,"",0,0,194,21,14,cream,heavy)
distance.AnchorPoint=middle
distance.Visible=false
distance.TextStrokeColor3=rgb("091523")
distance.TextStrokeTransparency=.1
function UI.navigation(s,yaw,position)
    info.Visible=not UI.modal() and s.respawn<=0
    if info.Visible then map.track(position,yaw) end
    local p=map.current
    local show=p~=nil and not UI.modal() and not s.boss and s.respawn<=0
    waypoint.Visible=show
    distance.Visible=show
    if not show then return end
    local camera=workspace.CurrentCamera
    local size=overlay.AbsoluteSize
    if size.X<230 or size.Y<148 then return end
    local y=p.depth or p.y or math.max(0,A.ground(p.x,p.z))
    if p==A.marks[4] then y=13 end
    local screen,visible=camera:WorldToScreenPoint(Vector3.new(p.x,y+3.7,p.z))
    local x,h=screen.X,screen.Y
    local margin=math.min(101,size.X*.29)
    local ceiling=math.min(94,size.Y*.25)
    local bottom=size.Y-math.min(UI.hints and 119 or 62,size.Y*.3)
    local outside = not visible or x<margin or x>size.X-margin or h<ceiling or h>bottom
    if not outside and math.abs(x-size.X*.5)<55 then
        h=math.min(h,math.max(ceiling,size.Y*.5-70))
    end
    if outside then
        local angle=math.atan2(p.x-s.pos.X,s.pos.Z-p.z)+yaw
        if screen.Z<=0 then
            x=size.X*(.5+.46*math.sin(angle))
            h=bottom
        end
        x=math.clamp(x,margin,size.X-margin)
        h=math.clamp(h,ceiling,bottom)
        local tilt=math.deg(math.atan2(screen.X-x,h-screen.Y))
        icon.Rotation=(screen.Z<=0 and math.deg(angle) or tilt)-45
        icon.Text="▲"
    else
        icon.Text="!"
        icon.Rotation=-45
    end
    if x<275*hudScale.Scale+52 then
        h=math.max(h,math.min(175*hudScale.Scale+18,bottom))
    elseif x>size.X-203*infoScale.Scale-52 then
        h=math.max(h,math.min(234*infoScale.Scale+21,bottom))
    end
    waypoint.Position=off(x,h)
    distance.Position=off(x,h+25)
    distance.Text=map.guide(s,yaw) or ""
end
function UI.frame(t)
    UI.resize()
    if top.Enabled then for _,turn in portraits do turn(t) end end
end
return UI
