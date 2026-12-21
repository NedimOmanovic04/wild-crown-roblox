-- One local inventory panel. Prices and prompts come from Roblox. Only
-- server snapshots change the player's balance, inventory or equipment.
local Store=game:GetService("ReplicatedStorage")
local C=require(Store:WaitForChild("Catalog"))
local Market=game:GetService("MarketplaceService")
local player=game:GetService("Players").LocalPlayer
local off,rel,rgb=UDim2.fromOffset,UDim2.fromScale,Color3.fromHex
local ink,sea,gold,cream,muted="101F30","74EEE0","FFDB79","FFFAEB","BDD3DB"
local heavy=Enum.Font.GothamBlack

return function(overlay,layer,button,label,scale,outline,UI,View)
    local bag={}
    local shade=layer(overlay,"Inventory",rel(0,0),rel(1,1),"04111D",nil,.32)
    shade.Active=true
    shade.Visible=false
    shade.ZIndex=16
    local panel=layer(shade,"Panel",rel(.5,.5),off(668,414),ink,21,0,Vector2.new(.5,.5))
    local zoom=scale(panel)
    outline(panel,"78C6D4",.34)
    local heading=label(panel,"Inventory",19,9,149,41,24,cream,heavy,true)
    local balance=label(panel,"",0,11,162,36,16,gold,heavy)
    balance.Name="Balance"
    local close=button(panel,"Close","×",0,10,38,38,"284657")
    close.TextSize=23
    close.Activated:Connect(function() UI.bag() end)
    local data,received,noticeUntil=nil,0,0
    local tab,key=1,"regen"
    local tabs,rows,prices={},{},{}
    local current,spin,previewId,lastSecond
    local nextAction,prompt=0,nil
    local draw,refresh
    local function tell(message)
        noticeUntil=os.clock()+3
        bag.note.Text=message
        bag.note.TextColor3=rgb(gold)
    end
    local function selectTab(i)
        tab,key=i,C.order[i][1]
        noticeUntil=0
        draw()
    end
    for i,name in C.tabs do
        local b=button(panel,name,name,0,55,148,44)
        b.Activated:Connect(function() selectTab(i) end)
        tabs[i]=b
        local row=button(panel,"Item"..i,"",0,0,245,59,"203A4B")
        local gem=layer(row,"Swatch",off(12,13),off(11,33),sea,5)
        local title=label(row,"",32,6,202,26,17,cream,heavy,true)
        local state=label(row,"",32,31,202,21,14,muted,nil,true)
        rows[i]={row,gem,title,state,outline(row,sea,.4)}
        row.Activated:Connect(function()
            key=C.order[tab][i]
            noticeUntil=0
            draw()
        end)
    end
    local detail=layer(panel,"Details",off(0,0),off(364,254),"193547",16)
    local art=layer(detail,"Preview",off(12,11),off(105,103),"0C2333",15)
    local title=label(detail,"",126,13,227,28,21,cream,heavy,true)
    local desc=label(detail,"",126,41,227,72,15,muted,nil,true)
    desc.TextWrapped=true
    local context=label(detail,"",9,118,346,28,15,sea)
    local use=button(detail,"Apply","",12,150,340,43,"266E64")
    local buy=button(detail,"Tokens","",12,200,166,43,gold)
    buy.TextColor3=rgb(ink)
    local paid=button(detail,"Robux","",186,200,166,43,"405983")
    local note=label(panel,"",10,378,648,27,14,muted)
    bag.note=note
    local function preview(item,form)
        local id=key.."/"..form.path.."/"..form.rank
        if previewId==id then return end
        previewId=id
        spin=nil
        local old=art:FindFirstChild("Display")
        if old then old:Destroy() end
        local box=layer(art,"Display",off(0,0),rel(1,1),ink,nil,1)
        local function piece(x,y,w,h,c,r,angle)
            local p=layer(box,"Shape",off(x,y),off(w,h),c,r or 3,0,Vector2.new(.5,.5))
            p.Rotation=angle or 0
            return p
        end
        local c=item.color
        piece(53,52,78,78,c,50).BackgroundTransparency=.88
        if item.group=="skin" or item.includes then
            local vp=Instance.new("ViewportFrame")
            vp.Size=rel(1,1)
            vp.BackgroundTransparency=1
            vp.Parent=box
            spin=View.portrait(vp,form.path,form.rank,item.includes and item.includes[1] or key)
        elseif item.group=="trail" then
            for i=0,12 do
                local s=3+i*1.04
                local dot=piece(15+6*i,54+math.sin(i*.44)*15,s,s,cream,6,45)
                dot.BackgroundColor3=rgb(item.shade):Lerp(rgb(c),i/12)
            end
            piece(89,26,7,7,cream,1,45)
            piece(63,64,6,6,c,1,45)
        elseif item.group=="elixir" then
            piece(53,26,19,23,"BCF4F0")
            piece(53,60,50,51,"BCF4F0",25)
            piece(53,61,43,42,c,23)
            piece(53,17,15,10,"CA8759")
            piece(53,25,26,6,gold)
            piece(44,53,7,13,"FCFFF2",6,28)
            piece(79,36,9,9,c,1,45)
            piece(29,28,5,5,cream,1,45)
        else
            for j=-1,1 do piece(53+j*14,40,13,j==0 and 35 or 26,gold,3,-j*23) end
            piece(53,56,43,6,c)
            label(box,tostring(item.amount),2,62,101,30,21,gold,heavy)
        end
    end
    local function timeLeft(k)
        return math.max(0,math.ceil((data.expires[k] or 0)-data.serverTime-(os.clock()-received)))
    end
    local fetching={}
    local function price(id)
        if prices[id]~=nil then return prices[id] end
        if fetching[id] then return nil end
        fetching[id]=true
        task.defer(function()
            local ok,p=pcall(function() return Market:GetProductInfoAsync(id,Enum.InfoType.Product) end)
            fetching[id]=nil
            if ok and p and p.IsForSale and type(p.PriceInRobux)=="number" and p.PriceInRobux>0 then
                prices[id]=p.PriceInRobux
            else
                prices[id]=false
                task.delay(30,function()
                    prices[id]=nil
                    if shade.Visible and data and data.products[key]==id then draw() end
                end)
            end
            if shade.Visible and data and data.products[key]==id then draw() end
        end)
        return nil
    end
    local function idleNote()
        if os.clock()<noticeUntil then return end
        note.TextColor3=rgb(muted)
        note.Text=not data and "Loading inventory…" or data.preview and "Studio preview  ·  No Robux purchases or saves" or
            (tab==4 and "Roblox confirms the price before purchase." or "Collect Crown Tokens around the world.")
    end
    refresh=function()
        idleNote()
        if not data then return end
        local item=C.items[key]
        if item.group=="elixir" then
            local left=timeLeft(key)
            context.Text="In bag  ×"..data.counts[key]..(left>0 and "     ·     Active for "..left.." s" or "")
            use.Text=left>0 and "Active" or data.counts[key]>0 and "Use elixir" or "Find or buy an elixir"
            use.BackgroundColor3=rgb(left==0 and data.counts[key]>0 and "266E64" or "284657")
        end
    end
    draw=function()
        if not shade.Visible then return end
        for i,b in tabs do
            b.BackgroundColor3=rgb(i==tab and sea or "253E51")
            b.TextColor3=rgb(i==tab and ink or cream)
        end
        for i,row in rows do
            local k=C.order[tab][i]
            row[1].Visible=k~=nil
            if not k then continue end
            local item=C.items[k]
            row[1].BackgroundColor3=rgb(k==key and "30556A" or "1D3546")
            row[5].Enabled=k==key
            row[2].BackgroundColor3=rgb(item.color)
            row[3].Text=item.title
            row[4].Text=not data and "…" or (data[item.group]==k and "Equipped") or
                (C.owns(data,k) and "Owned") or (item.amount and item.amount.." tokens") or
                (item.group=="elixir" and "In bag  ×"..data.counts[k]) or C.cost(data,k).." tokens"
        end
        local item=C.items[key]
        balance.Text=data and data.tokens.." tokens" or "…"
        title.Text,title.TextColor3,desc.Text=item.title,rgb(item.color),item.desc
        if current then preview(item,current) end
        local owned=data and C.owns(data,key)
        local cost=data and C.cost(data,key)
        local id=data and not data.preview and data.products[key]
        local pack=item.group=="pack"
        local single=item.group=="trail" or item.group=="skin"
        local canEquip=owned and single
        use.Visible=data~=nil and (item.group=="elixir" or canEquip)
        if canEquip then
            use.BackgroundColor3=rgb("266E64")
            use.Text=data[item.group]==key and "Unequip" or "Equip"
        end
        context.Text=single and "Only you can see this look." or (owned and "Set unlocked  ·  Equip in Skins and Trails" or
            (pack and "Choose a token pack" or "Two permanent unlocks"))
        buy.Visible=cost~=nil and not owned
        buy.Text=cost and cost.." tokens" or ""
        paid.Visible=data~=nil and not owned
        paid.Position=pack and off(12,192) or off(186,200)
        paid.Size=pack and off(340,51) or off(166,43)
        local amount=id and price(id)
        paid.Text=amount and amount.." Robux" or id and (fetching[id] and "Loading price…" or "Price unavailable") or
            (pack and (data and data.preview and "Studio preview" or "Unavailable") or "Get tokens")
        paid.BackgroundColor3=rgb((amount or not pack and not id) and "405983" or "284657")
        refresh()
    end
    local function act(op)
        if not data or os.clock()<nextAction then return end
        nextAction=os.clock()+.5
        UI.send(op,key)
    end
    buy.Activated:Connect(function()
        if not data then return end
        local n=C.cost(data,key)
        if not n then return end
        if data.tokens<n then tell("You need "..(n-data.tokens).." more tokens.") else act("buy") end
    end)
    use.Activated:Connect(function()
        if not data then return end
        if C.items[key].group=="elixir" then
            if data.counts[key]>0 and timeLeft(key)==0 then act("use") end
        else act("equip") end
    end)
    paid.Activated:Connect(function()
        if not data or prompt or C.owns(data,key) then return end
        local id=not data.preview and data.products[key]
        if not id then
            if C.items[key].amount then tell(data.preview and "Robux purchases are disabled in Studio." or "Pack unavailable.")
            else selectTab(4) end
            return
        end
        if fetching[id] then return end
        if not price(id) then tell("Price unavailable. Try again later.") return end
        prompt=id
        local ok=pcall(function() Market:PromptProductPurchase(player,id) end)
        if not ok then prompt=nil tell("Purchase prompt unavailable.") end
    end)
    -- Closing the prompt only re-enables the button. The server grants items.
    Market.PromptProductPurchaseFinished:Connect(function(userId,id)
        if userId==player.UserId and prompt==id then prompt=nil end
    end)
    function bag.visible() return shade.Visible end
    function bag.show(on,form)
        shade.Visible=on
        if on then current=form draw() end
    end
    function bag.update(d,message)
        data,received=d,os.clock()
        if message then tell(message) end
        draw()
    end
    function bag.frame(t,form)
        if shade.Visible and spin then spin(t) end
        if lastSecond and t-lastSecond<.2 then return end
        lastSecond=t
        if shade.Visible then
            if form and (form.rank~=current.rank or form.path~=current.path) then current=form draw() end
            refresh()
        end
        local times={}
        if data then
            for i,k in C.order[1] do
                local left=timeLeft(k)
                if left>0 then table.insert(times,({"HP","XP","ATK"})[i].." "..left.."s") end
            end
        end
        return table.concat(times,"    ")
    end
    function bag.resize(size)
        local tall=size.X/size.Y<1.04
        local w,h=tall and 406 or 668,tall and 564 or 414
        panel.Size=off(w,h)
        zoom.Scale=math.min((size.X-22)/w,(size.Y-70)/h,1.35)
        close.Position=off(w-54,10)
        balance.Position=off(w-222,11)
        local tw=(w-50)/4
        for i,b in tabs do
            b.Position=off(16+(i-1)*(tw+6),56)
            b.Size=off(tw,43)
            b.TextSize=tall and 15 or 17
            local row=rows[i]
            local rw=tall and 183 or 250
            row[1].Position=tall and off(16+(i-1)%2*191,111+math.floor((i-1)/2)*74) or off(16,111+(i-1)*66)
            row[1].Size=off(rw,tall and 67 or 57)
            row[3].Size=off(rw-37,26)
            row[4].Size=off(rw-37,21)
            row[3].TextSize=tall and 15 or 17
        end
        detail.Position=tall and off(21,266) or off(284,111)
        note.Size=off(w-20,28)
        note.Position=off(10,h-37)
    end
    return bag
end
