local G=require("./Geometry")
local R=require("../src/Rules")
local v,cf,rot=G.v,G.cf,G.rot
local part,link,block,group=G.part,G.segment,G.chamfer,G.model
local pi=math.pi
local cream,black,gold="FFF1C9","172032","FFCE61"

-- Coat, underside, secondary colour, eye.
local palettes={
    {
        {"98899D","F7E4DC","F8A3AA","39283D"},{"E99A47",cream,"B85634","5AD29A"},
        {"E85E2D",cream,"44313C","62DDCC"},{"BD7646","FFE7B6","563537","75C9F4"},
        {"596C83","EBF3F8","293852","64EFFF"},{"302942","FFD390","A23B34","FFF287"},
    },{
        {"FAE8D9","FFFFF3","F0A5AD","775169"},{"D68F4F",cream,"774734","44272B"},
        {"B96B39","FFE7B7","5B3934","423540"},{"80513C","DCB675","4E3431","FFC467"},
        {"8293A4","C9D1D7","606482","32364D"},{"694536","F5D491","342D38","74FFDA"},
    },{
        {"5D98CF","CAFAFF","3C5599","233348"},{"E75247","FFD298","6B3252","FFF491"},
        {"2E6DA0","B9EDFE","21416A","F4E565"},{"497894","D7EEF6","355674","142535"},
        {"192E45","FCFBFA","263A5C","60ECF2"},{"193A5B","58DAD7","3059A1","ADFFFF"},
    },{
        {"AB7151","FFE6BB","704737","281B33"},{"518EE6","D6F2FF","283D77","18233F"},
        {"906048","FFE1AE","573647","F9A835"},{"526578","F7D6A6","2B3144","FFD752"},
        {"774735","FFF3CC","472C30","FFD460"},{"DA392C","FFCE4A","7D253A","FFFBB7"},
    },
}

local function eyes(head,x,y,z,iris,scale,glow)
    local s=scale or 1
    for _,side in {-1,1} do
        local t=cf(x*side,y,z)
        part(head,t,v(.255,.325,.099)*s,black)
        part(head,t*cf(0,0,-.053*s),v(.18,.215,.045)*s,iris,nil,glow and "Neon" or nil)
        part(head,t*cf(-.045*s,.07*s,-.082*s),v(.072,.082,.033)*s,"FFFFFF","Block","Neon")
    end
end

local function gem(m,x,y,z,sz,color)
    part(m,cf(x,y,z)*rot(0,0,pi/4),v(sz,sz,sz*0.54),color,nil,"Neon")
end

local function land(m,path,n,p)
    local coat,chest,dark,iris=table.unpack(p)
    local herb=path==2
    local boss=n==6
    local small=n==1
    local elephant=herb and n>=5
    local deer=herb and n>=2 and n<=4
    local tall=deer and .4 or 0
    local wide=elephant and 1.32 or 1
    local earless=deer or elephant
    local head=group(m,"Head",v(0,1.77+tall,-1.06))
    local tail=group(m,"Tail",v(0,1.53+tall,1.07))
    block(m,cf(0,1.34+tall,.12),v(1.52*wide,elephant and 1.67 or 1.25,2.43),coat)
    block(m,cf(0,1+tall,-.25),v(1.27*wide,.63,1.88),chest)
    part(m,cf(0,1.25+tall,-1.02)*rot(-.21,0,0),v(1.24,.99,.39),chest)
    local y=2.04+tall
    block(head,cf(0,y,-1.18),v(1.88*wide,1.52,1.57),coat,.19)
    block(head,cf(0,y-.34,-1.61),v(1.65*wide,.62,.83),chest,.23)
    eyes(head,.485*wide,y+.06,-1.99,iris,small and 1.24 or 1.05,boss)

    local foot=small and (herb and chest or dark) or dark
    for _,side in {-1,1} do
        for _,front in {-1,1} do
            local x,z=side*.5*wide,front*.76+.13
            local leg=group(m,(front<0 and "Front" or "Back")..(side<0 and "L" or "R"),v(x,1.15+tall,z))
            local w=deer and .34 or (elephant and .69 or .47)
            part(leg,v(x,.85+tall/2,z),v(w,.99+tall,w+.06),coat)
            part(leg,v(x,.29,z),v(w*.95,.45,w*.96),foot)
            part(leg,v(x,.17,z-.083),v(w*1.05,.31,w+.22),deer and black or (boss and dark or chest))
            if boss then part(leg,v(x,.47,z),v(w+.033,.13,w+.11),herb and "5BFDCD" or "FF7922",nil,"Neon") end
        end

        if elephant then
            block(head,cf(1.21*side,y,-1.14)*rot(0,.26*side,.18*side),v(1.10,1.63,.46),dark,.25)
            part(head,cf(1.33*side,y,-1.35)*rot(0,.26*side,.18*side),v(.72,1.18,.12),boss and "A56942" or "DD96A5")
            local a,b,c=v(.71*side,y-.41,-2.09),v(1.08*side,y-.77,-2.87),v(1.32*side,y-.61,-3.4)
            link(head,a,b,.28,.28,cream)
            link(head,b,c,.21,.21,cream)
            link(head,c,v(1.42*side,y+(boss and .34 or -.2),-3.52),.13,.13,cream)
            if boss then
                link(head,v(side*.42,2.64,-1.31),v(.7*side,3.33,-1.16),.26,.26,gold)
                gem(head,.7*side,3.34,-1.17,.28,"68FFE3")
            end
        elseif deer then
            link(head,v(.62*side,y+.53,-1.29),v(1.12*side,y+.9,-1.32),.29,.43,coat)
            if n>=3 then
                local a,b,c=v(.41*side,y+.68,-1.08),v(.70*side,y+1.18,-1.01),v(1.24*side,y+1.63,-.87)
                link(head,a,b,.19,.2,dark)
                link(head,b,c,n==4 and .42 or .14,.2,n==4 and chest or dark)
                link(head,b,v(.61*side,y+1.73,-1),.14,.15,dark)
                link(head,c,v(1.36*side,y+2.11,-.82),.12,.12,dark)
            end
        elseif small and not herb then
            local t=cf(.8*side,y+.68,-1.20)*rot(0,.17*side,0)*rot(0,pi/2,0)
            part(head,t,v(.38,1.15,1.15),coat,"Cylinder")
            part(head,t*cf(.19,0,0),v(.07,.86,.86),dark,"Cylinder")
        elseif small and herb then
            local t=cf(.49*side,y+1.21,-1.01)*rot(.21,0,-.23*side)
            block(head,t,v(.49,1.86,.4),coat)
            part(head,t*cf(0,0,-.214),v(.28,1.54,.06),dark)
        elseif n==4 then
            block(head,cf(.97*side,y+.08,-1.14)*rot(.12,0,.29*side),v(.45,1.26,.88),dark)
        else
            local e=cf(.66*side,y+.95,-1.21)*rot(.04,0,-side*.17)
            -- Triangular upright ears.
            part(head,e*rot(0,side*pi/2,0),v(.58,.89,.61),boss and dark or coat,"Wedge")
            part(head,e*cf(.06*side,-.07,-.301)*rot(0,side*pi/2,0),v(.04,.59,.36),boss and "FF9F31" or "F09587","Wedge",boss and "Neon" or nil)
            if n>=5 then
                part(head,cf(.48*side,y+.32,-1.98)*rot(0,0,side*.27),v(.56,.14,.1),dark)
                for k=0,2 do
                    local c=boss and (k==1 and "FF7025" or dark) or chest
                    part(head,cf((.91+k*.055)*side,y+.14-.2*k,-1.05+k*.2)*rot(.37,0,side*.55),v(.38,.53,.83),c,"Wedge",boss and k==1 and "Neon" or nil)
                end
            end
        end
        if not earless and n<=3 then
            for q=0,1 do
                local a=v(.56*side,y-.25-q*.13,-2.055)
                link(head,a,a+v(.55*side,.11-q*.2,-.08),.031,.034,black)
            end
        end
    end

    if elephant then
        link(head,v(0,y+.11,-2),v(0,.74,-2.4),.56,.51,coat)
        link(head,v(0,.76,-2.4),v(0,.58,-2.98),.45,.45,coat)
        link(head,v(0,.56,-2.92),v(0,.94,-3.24),.36,.36,dark)
    else
        local length=(small or n==2) and .41 or .77
        block(head,cf(0,y-.32,-1.89-length*.42),v(.91,.54,length),chest)
        part(head,v(0,y-.17,-1.92-length*.95),v(.34,.22,.17),small and "E77B8D" or black)
        part(head,v(0,y-.44,-1.9-length*.95),v(.31,.047,.056),black)
    end
    if small and not herb then
        link(tail,v(0,1.42,1),v(.29,1.06,2.19),.115,.115,dark)
        link(tail,v(.29,1.06,2.19),v(.83,1.41,2.93),.10,.10,dark)
        link(tail,v(.83,1.41,2.93),v(.91,1.89,2.75),.08,.08,dark)
    elseif herb then
        if small then part(tail,v(0,1.54,1.44),v(.7,.7,.7),"FFFFFF","Ball")
        else link(tail,v(0,1.66+tall,1.1),v(0,1.13+tall,1.69),.18,.21,chest) end
    else
        local w=n==3 and .7 or (n==2 and .25 or .48)
        link(tail,v(0,1.44,1.04),v(0,1.92,2.12),w,w,coat)
        link(tail,v(0,1.9,2.05),v(.18,2.52,2.73),w*1.12,w*1.11,n==3 and coat or dark)
        link(tail,v(.18,2.48,2.69),v(.26,2.91,2.91),w*.9,w*.93,boss and "FF862A" or chest,boss and "Neon" or nil)
    end
    if boss then
        local bright=herb and "43FFD1" or "FF8025"
        gem(head,0,y+.43,-1.995,.34,gold)
        gem(head,0,y+.43,-2.09,.20,bright)
        for k=1,4 do
            local z=-1.09+k*.49
            part(m,cf(0,2.21,z)*rot(.19,0,0),v(.4,1.44-k*.19,.55),k%2==1 and bright or gold,"Wedge","Neon")
        end
        for _,x in {-1,1} do
            block(m,cf(.74*x,1.78,-.49)*rot(.2,0,x*.33),v(.57,.68,1.22),gold)
            gem(m,.95*x,1.81,-1.1,.29,bright)
        end
    end
end

local function fish(m,n,p)
    local coat,belly,fin,iris=table.unpack(p)
    local boss=n==6
    local head=group(m,"Head",v(0,0,-.9))
    local tail=group(m,"Tail",v(0,0,1))
    block(m,cf(0,0,.1),v(1.61,1.48,2.65),coat,.29)
    block(m,cf(0,-.45,.04),v(1.48,.64,2.46),belly)
    block(head,cf(0,.025,-1.12),v(1.79,1.51,1.68),coat,.27)
    block(head,cf(0,-.38,-1.44),v(1.51,.65,1.27),belly,.18)
    eyes(head,.51,.101,-1.965,iris,1.14,boss)
    part(head,v(0,-.25,-2.09),v(1.07,.12,.04),black)
    if n>=2 then
        for k=-2,2 do
            part(head,cf(k*.18,-.25,-2.128)*rot(0,0,pi/4),v(.11,.11,.04),cream)
        end
    end
    if n==3 then link(head,v(0,-.02,-1.93),v(0,.09,-3.86),.14,.16,belly) end
    part(m,cf(0,1,.1)*rot(0,pi,0),v(.25,n==4 and 1.28 or .77,1.13),fin,"Wedge")
    link(tail,v(0,0,1.04),v(0,0,2.08),.84,.91,coat)
    for _,s in {-1,1} do
        link(m,v(s*.68,-.07,-.29),v(s*1.71,-.33,.72),.65,.16,fin)
        if n==5 then
            link(tail,v(0,0,1.86),v(s*1.19,0,2.71),.61,.18,fin)
            part(head,v(.875*s,.18,-1.14),v(.08,.4,.64),cream)
        else
            link(tail,v(0,0,1.86),v(0,s*1.04,2.74),.25,.63,fin)
        end
        if boss then
            link(head,v(.54*s,.51,-1.47),v(1.25*s,1.38,.18),.27,.27,gold)
            link(head,v(.54*s,-.19,-1.98),v(1.7*s,-.72,-2.34),.09,.1,belly,"Neon")
            for k=1,3 do
                link(m,v(s*.48,.58,k*.63-1.21),v(s*1.12,1.14,k*.63-.39),.19,.35,belly,"Neon")
            end
            for j=1,2 do
                link(tail,v(0,0,1.93),v(s*.38,s*(.57+j*.22),3+j*.35),.18,.33,belly,"Neon")
            end
        end
    end
    if boss then gem(head,0,.48,-1.99,.36,"A6FFFF") end
end

local function bird(m,n,p)
    local coat,belly,dark,iris=table.unpack(p)
    local boss=n==6
    local head=group(m,"Head",v(0,.29,-.88))
    local tail=group(m,"Tail",v(0,0,.79))
    block(m,cf(0,0,0),v(1.43,1.21,2.2),coat)
    block(m,cf(0,-.32,-.16),v(1.23,.84,1.92),belly,.22)
    block(head,cf(0,.45,-1.06),v(n==3 and 1.77 or 1.51,1.31,1.32),n==5 and belly or coat)
    if n==3 then
        for _,s in {-1,1} do
            part(head,cf(.39*s,.51,-1.75)*rot(0,pi/2,0),v(.13,.73,.73),belly,"Cylinder")
        end
    end
    eyes(head,.393,.51,-1.81,iris,n==3 and 1.57 or 1,boss)
    part(head,cf(0,.25,-1.99)*rot(pi,pi,0),v(.45,.37,.78),gold,"Wedge")
    part(head,v(0,.09,-1.95),v(.35,.14,.53),"E7772A")
    for _,s in {-1,1} do
        local wing=group(m,s<0 and "WingL" or "WingR",v(.53*s,.22,-.24))
        link(wing,v(.45*s,.18,-.29),v(1.7*s,.48,-.48),.27,1.46,coat)
        for k=0,4 do
            local tip=(boss and 3.71 or 3.05)-k*.238
            local from=v(s*(1.05-.09*k),.29,-.83+k*.26)
            local to=v(s*tip,.39-.059*k,-.47+k*.58)
            local tone=k==0 and coat or (boss and (k%2==1 and "FF7D22" or "FA4A1F") or dark)
            link(wing,from,to,.19,.47,tone)
            if boss or k<3 then link(wing,to,to+v(.46*s,-.04,.27),.15,.31,boss and "FFBD27" or belly,boss and "Neon" or nil) end
        end
        link(tail,v(.1*s,0,.73),v(.69*s,.08,boss and 3.4 or 1.94),.4,.16,dark)
        if n>=3 then
            part(head,cf(.4*s,.74,-1.76)*rot(0,0,s*.33),v(.56,.12,.17),boss and gold or dark)
        end
        if boss or n==2 or n==3 then
            link(head,v(.33*s,.99,-1.14),v(.58*s,1.46,-.59),.18,.22,boss and gold or dark)
        end
    end
    if boss then
        gem(head,0,.82,-1.79,.26,"FFFFA1")
        link(head,v(0,1,-1.19),v(0,1.84,-.44),.19,.31,"FF8F1F","Neon")
        for k=-2,2 do
            local tone=k%2==0 and "FF9522" or "FFEA45"
            link(tail,v(k*.19,0,.88),v(k*.55,-.57,4.43-math.abs(k)*.66),.22,.14,tone,"Neon")
        end
    end
end

return function(parent)
    for path,data in R.paths do
        for n,title in data.forms do
            local m=group(parent,"Form"..path.."_"..n)
            local palette=palettes[path][n]
            if path<=2 then land(m,path,n,palette)
            elseif path==3 then fish(m,n,palette)
            else bird(m,n,palette) end
            local scale=R.size(n)
            for _,p in m:GetDescendants() do
                if p:IsA("BasePart") then
                    p.CanQuery=false
                    p.CFrame=p.CFrame.Rotation+ p.CFrame.Position*scale
                    p.Size=p.Size*scale
                end
            end
        end
    end
end
