local Store=game:GetService("ReplicatedStorage")
local Input=game:GetService("UserInputService")
local Tween=game:GetService("TweenService")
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
local top=new("ScreenGui",root,"DivljaKruna",{
    IgnoreGuiInset=true,ResetOnSpawn=false,DisplayOrder=20,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
})
local overlay=new("ScreenGui",root,"Lov",{
    ResetOnSpawn=false,DisplayOrder=10,Enabled=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
})
local menu=layer(top,"Izbor",rel(0,0),rel(1,1),"061524",nil,.43)
local shade=gradient(menu,"FFFFFF","FFFFFF")
shade.Transparency=NumberSequence.new({
    NumberSequenceKeypoint.new(0,.02),NumberSequenceKeypoint.new(.49,.28),NumberSequenceKeypoint.new(1,0)
})
local board=layer(menu,"Putevi",rel(.5,.51),off(950,566),ink,nil,1,middle)
local zoom=scale(board)
local header=layer(board,"Naslov",UDim2.new(.5,0,0,0),off(600,152),ink,nil,1,vec(.5,0))
local mark=layer(header,"Kruna",off(300,20),off(46,25),ink,nil,1,middle)
for j=-1,1 do
    local tip=layer(mark,"Vrh",off(23+j*15,j==0 and 5 or 11),off(12,12),gold,2,0,middle)
    tip.Rotation=45
    local tooth=layer(mark,"Zub",off(23+j*13,17),off(10,14),gold,2,0,middle)
    tooth.Rotation=-j*22
end
layer(mark,"Rub",off(6,21),off(34,5),gold,2)
local title=label(header,"DIVLJA KRUNA",0,38,600,74,63,cream,heavy)
title.TextStrokeColor3=rgb("173246")
title.TextStrokeTransparency=.33
gradient(title,"FFFBEA","FFD571")
label(header,"IZABERI PUT EVOLUCIJE",0,114,600,25,19,cream,heavy)
for _,x in {97,431} do layer(header,"Linija",off(x,126),off(72,2),gold,2,.32) end

local cards,portraits={},{}
for i,path in R.paths do
    local card=button(board,"Put"..i,"",0,0,222,306,"FFFFFF")
    card.AutoButtonColor=false
    card.AnchorPoint=middle
    local cardScale=scale(card)
    local edge=outline(card,path.color,.22,2)
    local bg=gradient(card,({"684036","3C5545","205575","6F4A35"})[i],"102338")
    bg.Offset=vec(0,-.1)
    local num=layer(card,"RedniBroj",off(13,13),off(29,29),ink,9,.32)
    label(num,tostring(i),0,0,29,29,15,path.color,heavy)
    local circle=layer(card,"Mjesec",off(111,97),off(133,133),path.color,90,.88,middle)
    outline(circle,path.color,.8,1.3)
    for j=1,7 do
        local angle=j*2.4
        local d=j%2==0 and 4 or 6
        local spark=layer(card,"Sjaj",off(110+83*math.cos(angle),98+69*math.sin(angle)),off(d,d),path.color,1,.27)
        spark.Rotation=45
    end
    local vp=new("ViewportFrame",card,"Lik",{Size=off(220,186),Position=off(1,4),BackgroundTransparency=1})
    portraits[i]=View.portrait(vp,i,6)
    label(card,path.title,0,187,222,33,23,cream,heavy)
    label(card,path.forms[1].."  →  "..path.forms[6],0,218,222,25,16,path.color)
    local cta=layer(card,"Izbor",off(15,254),off(192,37),path.color,10)
    label(cta,"IZABERI",0,0,192,37,16,ink,heavy)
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
end
local tip=label(board,touch and "Dodirni put kojim želiš krenuti." or "Klikni na kartu ili pritisni broj od 1 do 4.",0,0,650,32,17,cream)
tip.AnchorPoint=vec(.5,0)
tip.TextStrokeTransparency=.5

local hud=layer(overlay,"Status",off(14,9),off(286,122),ink,16,.055)
local hudScale=scale(hud)
outline(hud,"93B6C9",.62)
local badge=layer(hud,"Broj",off(13,14),off(36,36),gold,12)
local rank=label(badge,"1",0,0,36,36,22,ink,heavy)
local name=label(hud,"",60,8,214,25,20,cream,heavy,true)
local nextForm=label(hud,"",60,33,209,18,15,muted,bold,true)
local hp=meter(hud,"HP",15,63,170,10,"64E4AF")
local xp=meter(hud,"XP",15,85,170,9,gold)
local energy=meter(hud,"Energija",15,106,170,5,"6AD6FF")
local hpText=label(hud,"",193,56,85,20,15,"86EFBD",bold,true)
local xpText=label(hud,"",193,79,87,19,15,gold,bold,true)
label(hud,"Energija",193,99,88,17,14,"8CDBFE",bold,true)

local info=layer(overlay,"Opcije",UDim2.new(1,-14,0,10),off(146,83),ink,nil,1,vec(1,0))
local infoScale=scale(info)
local swap=button(info,"Put","Promijeni put",0,0,146,39,ink)
outline(swap,muted,.55)
local score=label(info,"",0,44,146,26,15,cream)
score.TextStrokeTransparency=.17
local confirm=layer(overlay,"Potvrda",rel(.5,.48),off(388,169),ink,20,.02,middle)
local confirmScale=scale(confirm)
confirm.ZIndex=8
outline(confirm,gold,.4)
confirm.Visible=false
label(confirm,"Promijeniti put?",0,15,388,34,23,gold,heavy)
label(confirm,"Krećeš od prvog stadija. Nadogradnje ostaju.",0,57,388,30,15,cream)
local cancel=button(confirm,"Ostani","Ostani",20,102,167,45,"385265")
local go=button(confirm,"Odlazak","Promijeni",201,102,167,45,"A84D3D")
swap.Activated:Connect(function() confirm.Visible=not confirm.Visible end)
cancel.Activated:Connect(function() confirm.Visible=false end)
go.Activated:Connect(function() confirm.Visible=false UI.send("menu") end)

local toast=layer(overlay,"Vijest",UDim2.new(.5,0,0,17),off(420,64),ink,16,.08,vec(.5,0))
local toastScale=scale(toast)
local notice=label(toast,"",0,5,420,31,20,gold,heavy)
local note=label(toast,"",0,35,420,22,14,cream)
toast.ZIndex=5
local toastEnd=0
function UI.message(main,small,duration)
    notice.Text,note.Text=main,small or ""
    toast.Visible=true
    toastEnd=os.clock()+(duration or 2.4)
end

local actions=layer(overlay,"Komande",UDim2.new(.5,0,1,-16),off(710,53),ink,16,.10,vec(.5,1))
local actionsScale=scale(actions)
local control=label(actions,"",0,0,710,31,17,cream)
local skill=label(actions,"",0,28,710,19,15,gold)
actions.Visible=not touch

local panel=layer(overlay,"Bodovi",UDim2.new(1,-14,.5,10),off(196,184),ink,14,.07,vec(1,.5))
local panelScale=scale(panel)
panel.Visible=false
local points=label(panel,"",0,5,196,32,16,gold,heavy)
local upgrades={}
for i,text in {"Život","Snaga","Brzina"} do
    local b=button(panel,"Stat"..i,"",10,38+(i-1)*44,176,37)
    b.TextSize=15
    b.Activated:Connect(function() UI.send("up",i) end)
    upgrades[i]={b,text}
end

local touchPad=layer(overlay,"Dodir",UDim2.new(1,-16,1,-22),off(223,153),ink,nil,1,vec(1,1))
local touchScale=scale(touchPad)
touchPad.Visible=touch
local pad=layer(overlay,"Kretanje",UDim2.new(0,27,1,-27),off(140,140),ink,80,.38,vec(0,1))
local padScale=scale(pad)
pad.Visible=touch
pad.Active=true
local knob=layer(pad,"Smjer",rel(.5,.5),off(51,51),"F6E9BC",55,.14,middle)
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
            if key=="attack" or key=="jump" or key=="skill" then UI.send(key) end
        end
    end)
    b.InputEnded:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.Touch then UI.keys[key]=false end
    end)
    return b
end
touchKey("attack","Napad",127,81,93,70,"AA5538")
touchKey("run","Sprint",31,98,87,53,ink)
local high=touchKey("jump","Skok",139,20,81,53,ink)
local low=touchKey("down","Dolje",51,35,78,52,ink)
local magic=touchKey("skill","Moć",15,-31,110,52,"634393")
local respawn=layer(overlay,"Povratak",rel(.5,.49),off(397,95),ink,16,.06,middle)
local respawnScale=scale(respawn)
local returned=label(respawn,"",0,11,397,38,21,gold,heavy)
local cause=label(respawn,"",0,49,397,30,15,cream)
respawn.Visible=false

local lastSize
function UI.resize()
    local size=workspace.CurrentCamera.ViewportSize
    if size==lastSize then return end
    lastSize=size
    local narrow=size.X/size.Y<1.19
    local w,h=narrow and 490 or 960,narrow and 886 or 536
    board.Size=off(w,h)
    for i,card in cards do
        local row=narrow and math.floor((i-1)/2) or 0
        local col=narrow and (i-1)%2 or (i-1)
        card.Position=off(w/2+(col-(narrow and .5 or 1.5))*238,318+row*323)
    end
    tip.Position=UDim2.new(.5,0,1,-44)
    zoom.Scale=math.min((size.X-18)/w,(size.Y-34)/h,1.65)
    local unit=math.clamp(math.min(size.X/975,size.Y/480),.62,1.34)
    for _,s in {hudScale,infoScale,panelScale} do s.Scale=unit end
    actionsScale.Scale=math.min((size.X-20)/710,unit*1.065)
    toastScale.Scale=math.min(size.X/462,math.max(.7,unit))
    confirmScale.Scale=math.min(size.X/428,math.max(.8,unit))
    respawnScale.Scale=confirmScale.Scale
    local space=size.X-432*unit-50
    if space<420*toastScale.Scale then
        toast.Position=UDim2.new(.5,0,0,125*unit+13)
    else
        toast.Position=UDim2.new(.5,70*unit,0,14)
    end
    touchScale.Scale=math.clamp(math.min(size.X/640,size.Y/483),.65,1.33)
    padScale.Scale=touchScale.Scale
end

function UI.inMenu(active)
    top.Enabled=active
    overlay.Enabled=not active
    confirm.Visible=false
    toast.Visible=false
    UI.keys={}
    UI.stick=vec(0,0)
    drag=nil
    knob.Position=rel(.5,.5)
end

function UI.event(me,event,x)
    if event=="evolve" then
        UI.message(R.paths[me.path].forms[x],x==6 and "Završni oblik! Izaberi nadogradnju." or "Novi stadij  •  Zdravlje je obnovljeno",2.5)
    elseif event=="point" then UI.message("Novi bod","Odaberi nadogradnju za svog bossa.")
    elseif event=="kill" and os.clock()>toastEnd then UI.message("Uspješan lov","+"..x.." XP",1.45)
    elseif event=="down" then cause.Text="Poražen od  •  "..x
    elseif event=="wait" then UI.message("U borbi si","Pričekaj tri sekunde nakon udarca.")
    end
end

function UI.update(s)
    local path=R.paths[s.path]
    local boss=s.rank==6
    local fly=s.path>=3
    local full=s.mods[1]+s.mods[2]+s.mods[3]+s.points>=3*R.bonusLimit
    name.Text=path.forms[s.rank]
    rank.Text=tostring(s.rank)
    badge.BackgroundColor3=rgb(path.color)
    nextForm.Text=boss and "Završni oblik" or "Slijedi  •  "..path.forms[s.rank+1]
    hp.Size=rel(s.health/s.max,1)
    hpText.Text=s.health.." / "..s.max
    xp.Size=rel((boss and full) and 1 or s.xp/R.costs[s.rank],1)
    xpText.Text=(boss and full) and "MAX" or s.xp.."/"..R.costs[s.rank].." XP"
    energy.Size=rel(s.energy/100,1)
    score.Text="Ulov  "..s.kills..(s.shield>0 and "  •  Štit "..math.ceil(s.shield) or "")
    control.Text="WASD   Kretanje    •    Shift   Sprint    •    F   Napad    •    "..(fly and "Space / Ctrl   Visina" or "Space   Skok")
    skill.Text=boss and ("E   "..path.skill..(s.cooldown>0 and "   •   "..math.ceil(s.cooldown).." s" or "   •   Spremno"))
        or "Skupi zlatne iskre i lovi životinje za XP"
    panel.Visible=boss and s.points>0 and s.respawn<=0
    if panel.Visible then
        points.Text="Bodovi  •  "..s.points
        for i,row in upgrades do
            row[1].Text=i.."    "..row[2].."   "..s.mods[i].."/"..R.bonusLimit..(s.mods[i]<R.bonusLimit and "   +" or "")
        end
    end
    high.Text=fly and "Gore" or "Skok"
    low.Visible=fly
    magic.Visible=boss
    magic.Text=s.cooldown>0 and math.ceil(s.cooldown).." s" or "Moć"
    respawn.Visible=s.respawn>0
    if respawn.Visible then
        returned.Text="Povratak za "..math.ceil(s.respawn).." s"
        confirm.Visible=false
    end
end

function UI.frame(t)
    UI.resize()
    if top.Enabled then
        for _,turn in portraits do turn(t) end
    elseif t>=toastEnd then toast.Visible=false end
end
return UI
