-- Model pivots are also the joints animated by the client.
local G=require("./Geometry")
local v,cf,rot=G.v,G.cf,G.rot
local box,model,link,block=G.part,G.model,G.segment,G.chamfer
local pi=math.pi
local function crystal(m,p,w,c)
    box(m,cf(p)*rot(.42,.61,.75),v(w,w,w),c,nil,"Neon")
end
local function mask(h,level,depth,tone,eye)
    for _,side in {-1,1} do
        local t=cf(side*1.03,level,-depth)*rot(0,0,side*.27)
        box(h,t,v(1.65,1.07,.4),"15182F")
        box(h,t*cf(0,0,-.24),v(1.22,.54,.21),eye,nil,"Neon")
        box(h,t*cf(0,.66,.08),v(2.15,.47,.83),tone)
    end
    crystal(h,v(0,level+1.2,-depth-.1),.83,eye)
end
local function giant(m)
    local basalt,rock,hot,gold="322B40","604457","FF7329","FFBE4C"
    local core=cf(0,5,0)
    block(m,core,v(5.75,5.3,3.8),basalt)
    block(m,core*cf(0,.88,0),v(7.36,2.63,4.26),rock)
    block(m,core*cf(0,-1.48,0),v(5.89,.44,4.16),hot,.14,"Neon")
    crystal(m,v(0,5,-2.07),2.28,"FF4D22")
    crystal(m,v(0,5,-2.86),1.19,"FFF194")
    local head=model(m,"Head",v(0,7.03,-.61))
    block(head,cf(0,8.4,-.95),v(4.68,3.58,3.73),basalt)
    block(head,cf(0,7.3,-1.63),v(4.21,1.38,2.94),rock)
    mask(head,8.58,2.89,rock,"FFCB47")
    for i=-2,2 do
        box(head,v(i*.59,7.32,-3.13),v(.32,.51,.13),hot,nil,"Neon")
    end
    for _,s in {-1,1} do
        local knee=model(m,s==1 and "FrontR" or "FrontL",v(s*1.93,3,0))
        block(knee,cf(s*1.93,1.98,0),v(2.58,3.56,2.74),rock)
        block(knee,cf(s*1.93,.79,-.55),v(3.15,1.52,4.21),basalt)
        block(knee,cf(s*1.93,1.51,-.45),v(3.15,.26,3.41),hot,.13,"Neon")
        local arm=model(m,s==1 and "ArmR" or "ArmL",v(3.52*s,6.84,0))
        block(arm,cf(4.17*s,6.83,0)*rot(.2,.14,.24*s),v(3.64,3.12,4.44),rock)
        link(arm,v(4.51*s,6.53,0),v(5.31*s,3.66,-1.07),2.55,2.59,basalt)
        block(arm,cf(5.38*s,3.25,-1.45)*rot(.24,0,.12*s),v(3.33,3.75,3.53),rock)
        for j=-1,1 do
            box(arm,v(5.37*s+j*.89,2.64,-3.08),v(.79,1.76,.86),basalt)
            box(arm,v(5.37*s+j*.89,3.32,-3.53),v(.63,.24,.13),hot,nil,"Neon")
            crystal(arm,v(s*(4.63+.55*j),8.36,-.33),1.08,gold)
        end
        local a,b,c=v(1.49*s,9.65,-.37),v(3.02*s,10.77,.12),v(3.71*s,12.49,.42)
        link(head,a,b,1.16,1.04,gold)
        link(head,b,c,.64,.78,hot,"Neon")
        for j=1,3 do
            box(m,cf(s*(1.34+.38*j),5.66,-2.13)*rot(0,0,s*.43),v(.18,1.35,.18),hot,nil,"Neon")
        end
    end
end
local function wyrm(m)
    local fur,icy,slate,gold="C9E9FC","58EEFF","325278","FFDB87"
    block(m,cf(0,3.7,.6),v(4.34,4.36,7.51),slate)
    block(m,cf(0,3.25,-.16),v(4.51,3.66,5.99),fur)
    link(m,v(0,4.42,-1.76),v(0,6.28,-3.3),3.75,3.62,slate)
    local head=model(m,"Head",v(0,6,-2.64))
    block(head,cf(0,7.01,-3.89),v(4.33,3.68,4.86),fur)
    block(head,cf(0,6.45,-6.29),v(3.44,1.84,3.31),slate)
    block(head,cf(0,5.64,-6.03),v(3.21,.75,3.46),icy,.23,"Neon")
    mask(head,7.59,6.42,slate,icy)
    local tail=model(m,"Tail",v(0,3.9,3.12))
    local a=v(0,3.71,2.77)
    for k=1,6 do
        local b=a+v(math.sin(k*.9),-.38+.23*k,1.52)
        link(tail,a,b,2.18-k*.25,2.29-k*.26,slate)
        crystal(tail,b+v(0,.98,0),1.21-k*.115,icy)
        a=b
    end
    crystal(tail,a,1.55,icy)
    for _,s in {-1,1} do
        link(head,v(1.38*s,8.15,-4.72),v(2.58*s,10.6,-1.86),.92,.91,gold)
        link(head,v(2.58*s,10.6,-1.86),v(2.64*s,10.84,.32),.61,.52,icy,"Neon")
        for j=0,2 do
            local a1=v(s*(1.55+.23*j),6.47+j*.33,-4.7)
            link(head,a1,a1+v(1.9*s,j*.47-.26,2.76),.64,.72,slate)
        end
        for j=0,1 do
            local offset=j*4.4-1.9
            local leg=model(m,(j==1 and "Back" or "Front")..(s>0 and "R" or "L"),v(s*1.53,3.6,offset))
            link(leg,v(s*1.53,3.6,offset),v(s*2.14,1.1,offset+.4),1.34,1.22,slate)
            block(leg,cf(s*2.14,.82,offset-.34),v(1.78,1.24,2.67),fur)
            for k=-1,1 do box(leg,cf(s*2.14+k*.57,.34,offset-1.66),v(.36,.54,1.34),gold,"Wedge") end
        end
        local wing=model(m,s==1 and "WingR" or "WingL",v(s*1.55,5.4,-.59))
        local point=v(s*5.38,9.39,-1.68)
        link(wing,v(s*1.55,5.4,-.59),point,1.14,1,slate)
        for j=0,5 do
            local q=v(s*(11.31-1.14*j),10.31-.78*j,-2.88+2.06*j)
            local r=v(s*(10.17-1.14*j),9.53-.78*j,-.82+2.06*j)
            if j<5 then G.tri(wing,point,q,r,j%2==0 and "5586BF" or "79CAEB",nil,.3) end
            link(wing,point,q,.28,.28,icy,"Neon")
            crystal(wing,q,.47,icy)
        end
    end
end
local function kraken(m)
    local dark,accent,light="3F296C","885BCD","F69AFF"
    local head=model(m,"Head",v(0,1,0))
    for i=0,3 do
        local w=7.8-i*i*.47
        block(head,cf(0,i*1.5,.52*i),v(w,1.6,w),i%2==0 and dark or accent,.28)
    end
    mask(head,1.45,3.9,accent,"63FDF7")
    for _,s in {-1,1} do
        link(head,v(1.35*s,4.69,1.02),v(2.79*s,6.82,.05),.74,.84,"FFD380")
        crystal(head,v(2.79*s,6.82,.05),1.01,light)
    end
    for k=1,8 do
        local angle=k*.785398
        local out=v(math.cos(angle),0,math.sin(angle))
        local start=out*2.51-v(0,.37,0)
        local arm=model(m,"Tentacle"..k,start)
        local a=start
        for j=1,5 do
            local b=start+out*(j*1.73)+v(0,-2.32*math.sin(j*.76)+.16*j,0)
            link(arm,a,b,2.03-j*.27,1.97-j*.22,j%2==0 and accent or dark)
            crystal(arm,b+v(0,.77,0),.61-j*.05,j%2==0 and light or "5CFFF4")
            a=b
        end
    end
end
return function(parent)
    for i,f in {giant,wyrm,kraken} do
        local m=model(parent,"Guard"..i)
        f(m)
        for _,p in m:GetDescendants() do
            if p:IsA("BasePart") then p.CanQuery=false end
        end
    end
end
