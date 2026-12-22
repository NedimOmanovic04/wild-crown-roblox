-- Wild Crown · Wildlands
local R={
    maxRank=8, costs={65,170,340,535,770,1060,1460,260},bonusLimit=5,shieldTime=7,recoverTime=3,
    drinkRate=25, lowNeed=25, criticalNeed=10,
    paths={
        {title="Carnivores",color="FF985B",skill="Pack Call",second="Blazing Rush",
            forms={"Mouse","Cat","Fox","Dog","Wolf","Tiger","Lion","Hellwolf"}},
        {title="Herbivores",color="B2E469",skill="Earthbreaker",second="Herd Shield",
            forms={"Rabbit","Doe","Stag","Moose","Bison","Rhino","Elephant","Elder Mammoth"}},
        {title="Aquatics",color="62DFEF",skill="Whirlpool",second="Tidal Wave",
            forms={"Sardine","Piranha","Swordfish","Barracuda","Shark","Hammerhead","Orca","Leviathan"}},
        {title="Birds",color="FFCD5E",skill="Fire Rain",second="Rebirth",
            forms={"Sparrow","Jay","Owl","Falcon","Hawk","Raven","Eagle","Phoenix"}},
        {title="Wetlands",color="67F0AC",skill="Snap Lunge",second="Death Roll",
            forms={"Frog","Newt","Gecko","Water Monitor","Caiman","Alligator","Crocodile","Marsh Titan"}},
    },
    abilities={
        {"Three spirit wolves strike your prey.","Sprint through enemies to deal fire damage."},
        {"Stun nearby enemies with a ground slam.","Heal and shield nearby players for 6 seconds."},
        {"Pull nearby prey into your whirlpool.","Knock prey back and restore your health."},
        {"Call down three waves of fire.","Survive a fatal hit in the next 8 seconds."},
        {"Dash and bite. Launch from water to catch prey.","Spin, pull nearby prey in and stun them."},
    },
    food={
        spark={name="Spark",xp=5,color="FFBA2F"},
        fruit={name="Berries",xp=8,color="FF5265",food=36},
        insect={name="Glowbug",xp=8,color="AFFF56",food=32},
        krill={name="Krill",xp=9,color="FF8B77",food=38},
        crown={name="Jumper's Crown",xp=95,color="FFDD69"},
        rune={name="Wild Rune",xp=42,color="E396FF"},
        token={name="Crown Token",loot=true,color="5DF9DB"},
        regen={name="Lifebloom",loot=true,color="78EDAA"},
        wisdom={name="Insight",loot=true,color="76C7FF"},
        fury={name="Fury",loot=true,color="FF8368"},
    },
    skills={"Health","Power","Speed","Stamina"},
}
local lessons={"Find food","Drink at the riverbank","Hunt your first animal","Discover a landmark","Land an ambush attack","Reach the crown on the steps"}
function R.quest(s)
    for i,title in lessons do
        if not R.maskHas(s.quests,i) and (i~=6 or R.feet(s.path)) then
            return i==2 and s.path==3 and "Swim below the surface" or title,i
        end
    end
    return "Defeat a guardian for a trophy",7
end
function R.edible(path,k)
    if k=="fruit" then return path==2 or path==4 end
    if k=="krill" then return path>=3 end
    return k=="insect" and path~=3
end
function R.feet(path) return path<=2 or path==5 end
function R.predator(path,rank)
    if path==2 then return false end
    if path==1 or path==3 then return rank>=2 end
    return rank>=3
end
function R.boost(a,k,t)
    return a.boosts and (a.boosts[k] or 0)>t
end
function R.health(a)
    if a.guard then return a.life end
    local base=66+16*a.rank+(a.path==2 and 19 or 0)
    if a.bot then return math.floor(base*(a.rank==1 and .52 or .82+.022*a.rank)) end
    return base+a.mods[1]*16
end
function R.power(a)
    return 8+4*a.rank+(a.path==1 and 3 or 0)+(a.mods and a.mods[2] or 0)*3
end
function R.matchup(a,b)
    if a.guard or b.guard then return 1 end
    local diff=math.clamp(a.rank-b.rank,-4,4)
    if diff<0 then return .71/(1+.28*(-diff-1)) end
    return 1+.145*diff
end
function R.speed(a)
    return 15.5+(a.path==4 and 2 or 0)+a.rank*.5+(a.mods and a.mods[3] or 0)*1.1
end
function R.energy(a) return 100+(a.mods and a.mods[4] or 0)*22 end
local sizes={.76,.89,1,1.1,1.2,1.31,1.43,1.55}
function R.size(n) return sizes[n] end
function R.progress(a) return a.mods[1]+a.mods[2]+a.mods[3]+a.mods[4]+a.points end
function R.maskHas(mask,index) return bit32.band(mask,bit32.lshift(1,index-1))~=0 end
function R.maskAdd(mask,index) return bit32.bor(mask,bit32.lshift(1,index-1)) end
return R
