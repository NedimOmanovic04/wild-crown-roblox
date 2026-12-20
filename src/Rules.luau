-- Zajedničke vrijednosti za server, prikaz igre i izradu mape.
local R = {
    radius = 148, lakeX = 63, lakeZ = -9, lakeRadius = 51,
    costs = {15, 25, 40, 55, 70, 45},
    bonusLimit = 5, shieldTime = 6, recoverTime = 3,
    paths = {
        {title = "Mesojedi", color = "FF985B", skill = "Vatreni urlik",
            forms = {"Miš", "Mačka", "Lisica", "Pas", "Vuk", "Pakleni vuk"}},
        {title = "Biljojedi", color = "B2E469", skill = "Zemljotres",
            forms = {"Zec", "Srna", "Jelen", "Los", "Slon", "Drevni mamut"}},
        {title = "Vodeni svijet", color = "62DFEF", skill = "Vrtlog",
            forms = {"Sardina", "Pirana", "Sabljarka", "Morski pas", "Orka", "Leviatan"}},
        {title = "Ptice", color = "FFCD5E", skill = "Vatreni krug",
            forms = {"Vrabac", "Šojka", "Sova", "Sokol", "Orao", "Feniks"}},
    },
    -- Horizontalni položaji. Krugovi oko stabala služe i za koliziju.
    trees = {
        {-47,-21,5.3}, {-94,-67,1.9}, {-75,14,1.7}, {-90,62,2.2},
        {-62,97,1.5}, {-22,68,1.7}, {-27,-83,1.6}, {-8,-55,1.9},
        {-3,21,1.8}, {17,94,1.7}, {44,64,1.6}, {84,81,2.1},
        {63,-91,1.8}, {14,-92,1.5}, {-119,-13,1.9}, {-50,-78,1.4},
        {113,47,1.6}, {-104,20,1.7}, {21,57,1.5},
    },
    starts = {{-55,53}, {-96,-25}, {61,22}, {2,74}},
}

function R.health(a)
    local base = 50 + a.rank * 14 + (a.path == 2 and 18 or 0)
    if a.bot then return math.floor(base * 0.39) end
    return base + (a.rank == 6 and a.mods[1] * 15 or 0)
end

function R.power(a)
    return 8 + 4*a.rank + (a.path == 1 and 2 or 0) + (a.rank == 6 and a.mods[2] * 3 or 0)
end

function R.speed(a)
    return 16 + (a.path == 4 and 2 or 0) + a.rank*0.55 + (a.rank == 6 and a.mods[3] or 0)
end

function R.size(rank)
    return ({0.74, 0.86, 1.00, 1.1, 1.23, 1.5})[rank]
end

-- Stabilno isti raspored za izradu mape i za server, bez mrežnog učitavanja.
function R.spots()
    local spots = {}
    local function add(x,z,water)
        table.insert(spots, {x=x,z=z,water=water})
    end
    local function dry(x,z)
        if x*x+z*z > (R.radius-6)^2 or (x-R.lakeX)^2+(z-R.lakeZ)^2 < (R.lakeRadius+4)^2 then return false end
        for _,p in R.starts do
            if (x-p[1])^2+(z-p[2])^2 < 9^2 then return false end
        end
        for _,tree in R.trees do
            if (x-tree[1])^2+(z-tree[2])^2 < (tree[3]+4)^2 then return false end
        end
        for _,s in spots do
            if (s.x-x)^2+(s.z-z)^2 < 7^2 then return false end
        end
        return true
    end
    for i,p in R.starts do
        for k=1,3 do add(p[1],p[2]-k*8,i==3) end
    end
    for iz=-7,7 do
        for ix=-7,7 do
            local x = ix*18+4*math.sin(iz*13+ix)
            local z = iz*18+5*math.cos(ix*7-iz)
            if dry(x,z) then add(x,z,false) end
        end
    end
    for ring=1,3 do
        for k=1,ring*6 do
            local angle = k*math.pi/(ring*3)+ring*0.4
            local x,z = R.lakeX+ring*14*math.cos(angle),R.lakeZ+ring*14*math.sin(angle)
            if (math.abs(x-61)>6 or z < -10) and (x-61)^2+(z-22)^2>=9^2 then add(x,z,true) end
        end
    end
    return spots
end

return R
