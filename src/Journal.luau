-- Only collection flags are stored. No inventory, XP or combat data.
local Journal={}
local function safeMask(value,limit)
    if type(value)~="number" or value~=value or value<0 or value>limit then return 0 end
    return math.floor(value)
end
function Journal.merge(a,b)
    a=type(a)=="table" and a or {}
    b=type(b)=="table" and b or {}
    local function combine(key,limit)
        return bit32.bor(safeMask(a[key],limit),safeMask(b[key],limit))
    end
    return {marks=combine("marks",65535),medals=combine("medals",7),forms=combine("forms",31),trails=combine("trails",31)}
end
function Journal.read(store,id)
    if not store then return Journal.merge() end
    local ok,old=pcall(function() return store:GetAsync("album_"..id) end)
    if not ok then warn("Collection unavailable. Continuing offline.") end
    return Journal.merge(ok and old or nil)
end
function Journal.save(store,id,book)
    if not store or (book.marks==0 and book.medals==0 and book.forms==0 and (book.trails or 0)==0) then return end
    for i=1,3 do
        local ok=pcall(function()
            store:UpdateAsync("album_"..id,function(old) return Journal.merge(old,book) end)
        end)
        if ok then return end
        if i<3 then task.wait(i) end
    end
    warn("Could not save the collection.")
end
return Journal
