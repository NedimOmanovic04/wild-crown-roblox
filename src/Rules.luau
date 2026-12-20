-- Guardians of the Vale
local R={
    costs={55,170,350,620,950,220},bonusLimit=5,shieldTime=7,recoverTime=3,
    paths={
        {title="Carnivores",color="FF985B",skill="Pack Call",second="Blazing Rush",
            forms={"Mouse","Cat","Fox","Dog","Wolf","Hellwolf"}},
        {title="Herbivores",color="B2E469",skill="Earthbreaker",second="Herd Shield",
            forms={"Rabbit","Doe","Stag","Moose","Elephant","Elder Mammoth"}},
        {title="Aquatics",color="62DFEF",skill="Whirlpool",second="Tidal Wave",
            forms={"Sardine","Piranha","Swordfish","Shark","Orca","Leviathan"}},
        {title="Birds",color="FFCD5E",skill="Fire Rain",second="Rebirth",
            forms={"Sparrow","Jay","Owl","Falcon","Eagle","Phoenix"}},
    },
    abilities={
        {"Three spirit wolves strike your prey.","Sprint through enemies to deal fire damage."},
        {"Stun nearby enemies with a ground slam.","Heal and shield nearby players for 6 seconds."},
        {"Pull nearby prey into your whirlpool.","Knock prey back and restore your health."},
        {"Call down three waves of fire.","Survive a fatal hit in the next 8 seconds."},
    },
    food={
        spark={name="Spark",xp=5,color="FFBA2F"},
        fruit={name="Berries",xp=8,color="FF5265",food=36},
        insect={name="Glowbug",xp=8,color="AFFF56",food=32},
        krill={name="Krill",xp=9,color="FF8B77",food=38},
        crown={name="Jumper's Crown",xp=95,color="FFDD69"},
    },
    skills={"Health","Power","Speed","Stamina"},
}
function R.edible(path,k)
    if k=="fruit" then return path==2 or path==4 end
    if k=="krill" then return path==3 or path==4 end
    return k=="insect" and path~=3
end
function R.health(a)
    if a.guard then return a.life end
    local base=68+17*a.rank+(a.path==2 and 26 or 0)
    if a.bot then return math.floor(base*(.29+.04*a.rank)) end
    return base+a.mods[1]*16
end
function R.power(a)
    return 8+4*a.rank+(a.path==1 and 3 or 0)+(a.mods and a.mods[2] or 0)*3
end
function R.speed(a)
    return 15.5+(a.path==4 and 2 or 0)+a.rank*.55+(a.mods and a.mods[3] or 0)*1.1
end
function R.energy(a) return 100+(a.mods and a.mods[4] or 0)*22 end
function R.size(n) return ({.76,.89,1,1.12,1.25,1.52})[n] end
function R.progress(a) return a.mods[1]+a.mods[2]+a.mods[3]+a.mods[4]+a.points end
function R.maskHas(mask,index) return bit32.band(mask,bit32.lshift(1,index-1))~=0 end
function R.maskAdd(mask,index) return bit32.bor(mask,bit32.lshift(1,index-1)) end
return R
