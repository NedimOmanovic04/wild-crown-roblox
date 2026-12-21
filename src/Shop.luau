-- Server adapter for persistent inventory, pickups and Roblox receipts.
local Players=game:GetService("Players")
local Market=game:GetService("MarketplaceService")
local C=require(game:GetService("ReplicatedStorage").Catalog)
local I=require(script.Parent.Inventory)(C)

return function(sim,wire,sessions,byId,online)
    local store=online and game:GetService("DataStoreService"):GetDataStore("WildCrownInventory_1") or nil
    local shop={pending=0}
    local ids,byProduct={},{}
    local listing=false
    local function publish(p,s,d,message)
        if sessions[p]~=s then return end
        if d and (not s.bag or d.rev>=s.bag.rev) then s.bag=d end
        if not s.bag then return end
        local now=os.time()
        local a=sim.players[s.id]
        if a then
            a.boosts={}
            for k,expiry in s.bag.expires do
                if expiry>now then a.boosts[k]=sim.time+expiry-now end
            end
        end
        local state=I.public(s.bag)
        state.products=ids
        state.preview=not online
        state.serverTime=now
        wire:FireClient(p,"inventory",state,message)
    end
    function shop.sync(p,s)
        if s.bag then publish(p,s) else wire:FireClient(p,"loading") end
    end
    function shop.join(p,s)
        s.nextItem=0
        task.spawn(function()
            while sessions[p]==s do
                local d=I.load(store,p.UserId)
                if d then publish(p,s,d) return end
                wire:FireClient(p,"loading")
                task.wait(12)
            end
        end)
    end

    local function update(p,s,op,key,index)
        if s.saving or not s.bag then return false end
        s.saving=true
        shop.pending+=1
        task.defer(function()
            local d,msg=I.commit(store,p.UserId,s.bag,op,key,os.time())
            s.saving=false
            shop.pending-=1
            if index and not d then sim.ready[index]=sim.time+3 end
            publish(p,s,d,msg)
        end)
        return true
    end
    function shop.act(p,s,a,op,key)
        if not a or a.dead or not s.bag or type(key)~="string" or not C.items[key] then return end
        if op~="buy" and op~="use" and op~="equip" then return end
        if sim.time<s.nextItem or s.saving then return end
        s.nextItem=sim.time+.42
        -- Cheap preflight keeps invalid requests off the DataStore budget.
        local ok,msg=I.apply(I.read(s.bag),op,key,os.time())
        if not ok then publish(p,s,nil,msg) return end
        update(p,s,op,key)
    end
    sim.pickup=function(a,key,index)
        local p=byId[a.id]
        local s=p and sessions[p]
        if not s then return false end
        return update(p,s,"pickup",key,index)
    end

    local function discover()
        if listing then return end
        listing=true
        local ok,products=pcall(function()
            local pages=Market:GetDeveloperProductsAsync()
            local rows={}
            while true do
                for _,p in pages:GetCurrentPage() do table.insert(rows,p) end
                if pages.IsFinished then break end
                pages:AdvanceToNextPageAsync()
            end
            return rows
        end)
        listing=false
        if not ok then return end
        ids,byProduct=C.resolve(products)
        for p,s in sessions do if s.bag then publish(p,s) end end
    end
    if online then
        -- Acknowledgement follows the atomic grant, including the PurchaseId.
        -- A callback may arrive before the player or product list is ready.
        Market.ProcessReceipt=function(receipt)
            local later=Enum.ProductPurchaseDecision.NotProcessedYet
            local p=Players:GetPlayerByUserId(receipt.PlayerId)
            if not p or not sessions[p] then return later end
            if not byProduct[receipt.ProductId] then
                if listing then
                    repeat task.wait(.25) until not listing
                else discover() end
            end
            local key=byProduct[receipt.ProductId]
            local s=sessions[p]
            if not key or not s then return later end
            shop.pending+=1
            local d,msg=I.commit(store,receipt.PlayerId,nil,"receipt",key,os.time(),receipt.PurchaseId)
            shop.pending-=1
            if not d then return later end
            publish(p,s,d,msg)
            return Enum.ProductPurchaseDecision.PurchaseGranted
        end
        task.spawn(function()
            while true do
                discover()
                task.wait(next(ids) and 600 or 90)
            end
        end)
    end
    return shop
end
