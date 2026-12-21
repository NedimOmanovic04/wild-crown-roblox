-- The server owns quantities, equipment, payment history and expiry times.
-- Changes commit against the current value of one DataStore key. Never
-- overwrite a paid purchase from a stale PlayerRemoving snapshot.
return function(C)
    local I={}
    local function natural(n)
        if type(n)~="number" or n~=n or n<0 or n==math.huge then return 0 end
        return math.floor(n)
    end
    local function fields(t) return type(t)=="table" and t or {} end
    function I.read(raw)
        raw=fields(raw)
        local d={tokens=natural(raw.tokens),rev=natural(raw.rev),owned={},counts={},expires={},
            receipts=table.clone(fields(raw.receipts))}
        for key,item in C.items do
            if item.group=="elixir" then
                d.counts[key]=natural(fields(raw.counts)[key])
                d.expires[key]=natural(fields(raw.expires)[key])
            elseif item.group=="skin" or item.group=="trail" then
                d.owned[key]=fields(raw.owned)[key]==true
                if d.owned[key] and raw[item.group]==key then d[item.group]=key end
            end
        end
        return d
    end
    function I.public(d)
        return {tokens=d.tokens,rev=d.rev,counts=table.clone(d.counts),owned=table.clone(d.owned),
            expires=table.clone(d.expires),skin=d.skin,trail=d.trail}
    end
    local function grant(d,key,paid)
        local item=C.items[key]
        if item.group=="pack" then d.tokens+=item.amount
        elseif item.group=="elixir" then d.counts[key]+=1
        elseif item.includes then
            local remaining=C.cost(d,key)
            if paid then d.tokens+=item.price-remaining end
            for _,part in item.includes do d.owned[part]=true end
        elseif d.owned[key] then
            -- A second independent payment for an already owned cosmetic
            -- returns the listed token value. Receipt retries never get here.
            if paid then d.tokens+=item.price end
        else d.owned[key]=true end
    end
    function I.apply(d,op,key,now,receiptId)
        if type(key)~="string" then return false,"Invalid item" end
        local item=C.items[key]
        local message
        if op=="pickup" and key=="token" then
            d.tokens+=C.tokensPerPickup
            message="+"..C.tokensPerPickup.." Crown Tokens"
        elseif not item then return false,"Invalid item"
        elseif op=="receipt" then
            if type(receiptId)~="string" or #receiptId==0 then return false,"Invalid receipt" end
            if d.receipts[receiptId] then return true,"Already delivered" end
            grant(d,key,true)
            d.receipts[receiptId]=true
            message=item.title.." received"
        elseif op=="pickup" and item.group=="elixir" then
            grant(d,key,false)
            message="+1 "..item.title
        elseif op=="buy" and item.price then
            if C.owns(d,key) then return false,"Already owned" end
            local price=C.cost(d,key)
            if d.tokens<price then return false,"Not enough tokens" end
            d.tokens-=price
            grant(d,key,false)
            message=item.title.." purchased"
        elseif op=="equip" and d.owned[key] then
            local slot=item.group
            if d[slot]==key then
                d[slot]=nil
                message="Unequipped"
            else
                d[slot]=key
                message=item.title.." equipped"
            end
        elseif op=="use" and item.group=="elixir" then
            if d.counts[key]<1 then return false,"No elixirs left" end
            if d.expires[key]>now then return false,"Already active" end
            d.counts[key]-=1
            d.expires[key]=now+item.duration
            message=item.title.." active"
        else return false,"Action unavailable" end
        d.rev+=1
        return true,message
    end
    function I.load(store,userId)
        if not store then
            -- Disposable Studio balance. No prompt and no cloud writes.
            return I.read({tokens=200,counts={regen=1,wisdom=1,fury=1}})
        end
        local ok,value=pcall(function() return store:GetAsync("bag_"..userId) end)
        if ok then return I.read(value) end
        return nil
    end
    function I.commit(store,userId,localData,op,key,now,receiptId)
        local success,message
        local function update(raw)
            local d=I.read(raw)
            success,message=I.apply(d,op,key,now,receiptId)
            if success then return d end
            return nil
        end
        if not store then
            local d=update(localData)
            return d,message
        end
        local ok,value=pcall(function() return store:UpdateAsync("bag_"..userId,update) end)
        if not ok then return nil,"Store unavailable. Try again." end
        if not success or not value then return nil,message end
        return I.read(value),message
    end
    return I
end
