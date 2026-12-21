-- Token prices and exact Creator Hub product names. Live Robux prices
-- come from Roblox. Leaving an ID at zero uses discovery by product name.
local C={
    tabs={"Elixirs","Skins","Trails","Store"},
    order={
        {"regen","wisdom","fury"},
        {"silver","gold","tide","ember"},
        {"frost","aurora","fire","stellar"},
        {"pouch","chest","vault","sunset"},
    },
    items={
        regen={title="Lifebloom",group="elixir",price=12,color="78EDAA",duration=10,
            desc="Restore 5% of your maximum health each second for 10 seconds."},
        wisdom={title="Insight",group="elixir",price=18,color="76C7FF",duration=90,
            desc="Earn double XP from food, hunts, discoveries and quests for 90 seconds."},
        fury={title="Fury",group="elixir",price=15,color="FF8368",duration=20,
            desc="Deal 35% more damage with attacks and abilities for 20 seconds."},
        silver={title="Moon Silver",group="skin",price=45,color="D6EAFF",shade="637E9B",
            desc="Polished silver with cool blue shadows."},
        gold={title="Royal Gold",group="skin",price=75,color="FFCF56",shade="AD591B",
            desc="A hammered gold coat with amber accents."},
        tide={title="Tidal Stripes",group="skin",price=60,color="51E5E3",shade="195489",pattern="stripe",
            desc="Turquoise on deep blue with dark bands."},
        ember={title="Sun Spots",group="skin",price=60,color="FFA269",shade="773C58",pattern="spot",
            desc="Warm coral fur with plum rosettes."},
        frost={title="Frost",group="trail",price=35,color="97EEFF",shade="4986FF",
            desc="A cool ribbon of ice fades behind you."},
        aurora={title="Aurora",group="trail",price=50,color="73F8BD",shade="AC60FB",
            desc="A mint green wake that fades to violet."},
        fire={title="Wildfire",group="trail",price=50,color="FFD064",shade="FF402C",
            desc="An amber trail with a flame-red tip."},
        stellar={title="Starlight",group="trail",price=65,color="FFF1BC",shade="CD76FE",
            desc="A golden ribbon fading into amethyst."},
        pouch={title="Token Pouch",group="pack",amount=30,color="6DF4D8",
            desc="30 Crown Tokens to spend on any item."},
        chest={title="Token Chest",group="pack",amount=100,color="7EC4FF",
            desc="100 Crown Tokens to spend on any item."},
        vault={title="Token Vault",group="pack",amount=250,color="FFC854",
            desc="250 Crown Tokens to spend on any item."},
        sunset={title="Sunset Set",group="bundle",price=90,color="FFAF6C",includes={"gold","fire"},
            desc="Unlock Royal Gold and Wildfire together. Both are visible only to you."},
    },
    -- Optional explicit IDs for a renamed product, keyed by the item names above.
    productIds={},
    tokensPerPickup=5,
}
for key,item in C.items do
    item.product="Wild Crown - "..item.title
end
function C.cost(data,key)
    local item=C.items[key]
    if not item then return nil end
    if item.group~="bundle" then return item.price end
    local missing=0
    for _,part in item.includes do
        if not data.owned[part] then missing+=C.items[part].price end
    end
    return math.min(missing,item.price)
end
function C.owns(data,key)
    local item=C.items[key]
    return data.owned[key]==true or item and item.includes~=nil and C.cost(data,key)==0
end
-- Only accept products returned by this universe. Duplicate names require
-- an explicit ID. Unrelated Creator Hub products cannot award items here.
function C.resolve(products)
    local result,reverse={},{}
    for key,item in C.items do
        local explicit=C.productIds[key] or 0
        local id
        for _,p in products do
            local n=tonumber(p.ProductId)
            if n and n>0 and (n==explicit or explicit==0 and p.Name==item.product) then
                if id and id~=n then id=nil break end
                id=n
            end
        end
        if id then
            if reverse[id]~=nil then
                if reverse[id] then result[reverse[id]]=nil end
                reverse[id]=false
            else
                result[key]=id
                reverse[id]=key
            end
        end
    end
    return result,reverse
end
return C
