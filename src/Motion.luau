-- The server tracks feet on land and the center of the body in air or water.
return function(A,R,V)
    local v=V.new
    local M={}
    local min,max,abs,clamp=math.min,math.max,math.abs,math.clamp
    local zero=v()
    function M.flat(p) return v(p.X,0,p.Z) end
    function M.unit(p)
        return p.Magnitude>.0001 and p.Unit or v(0,0,-1)
    end
    function M.center(a)
        return a.pos+v(0,a.guard and 2 or (a.path<=2 and 1.25*R.size(a.rank) or 0),0)
    end
    function M.visible(a,b)
        local p,q=M.center(a),M.center(b)
        return A.clear(p.X,p.Y,p.Z,q.X,q.Y,q.Z)
    end
    function M.birth(path,x,z)
        local y=A.ground(x,z)
        if path==3 then return v(x,math.max(y+.72,-2.5),z)
        elseif path==4 then return v(x,math.max(0,y)+3.85,z) end
        return v(x,math.max(-.75,y),z)
    end
    -- Resolve both horizontal axes against real oriented solids. Ledges
    -- can be mounted from above, while water remains open below bridges.
    local function body(a)
        local scale=R.size(a.rank)
        if a.guard then return 2.6,4.8,0 end
        if a.path>2 then return .75*scale,1.18*scale,.59*scale end
        return .78*scale,2.03*scale,0
    end
    local function clearBody(x,y,z,r,h,offset)
        if A.ground(x,z)>y-offset+.02 then return false end
        for _,o in A.near(x,z) do
            if o.top>y-offset+.02 and o.low<y+h-offset-.02 and A.inside(o,x,z,r) then return false end
        end
        return true
    end
    function M.push(a,delta)
        local p=a.pos
        local r,h,offset=body(a)
        local count=math.ceil(delta.Magnitude/.65)
        for _=1,count do
            local q=p+delta/count
            if math.abs(q.X)>A.X-12 or abs(q.Z)>A.Z-12 then break end
            local floor=A.ground(q.X,q.Z)
            if a.path==3 and (floor> -1.78 or a.leap) then break end
            q=v(q.X,max(q.Y,floor+offset),q.Z)
            if not clearBody(q.X,q.Y,q.Z,r,h,offset) then break end
            p=q
        end
        a.pos=p
    end
    function M.jump(a,now)
        if a.guard or a.stun>now or a.tired or a.energy<5 then return end
        if a.path<=2 and a.grounded and not a.swimming then
            a.vertical=35.2
            a.grounded=false
            a.energy-=5
        elseif a.path==3 and not a.leap and a.pos.Y>=-4.2 and now>=a.leapAt and a.energy>=12 then
            local dir=a.move.Magnitude>.1 and a.move.Unit or a.dir
            local start=a.pos
            local dist=a.rank==6 and 18 or 14
            -- Check the entire path including the return. No jumping through
            -- bridge beams, banks, fallen trees or cave roofs.
            for i=1,dist*2 do
                local t=i/(dist*2)
                local q=start+dir*(i*.5)
                if abs(q.X)>A.X-12 or abs(q.Z)>A.Z-12 or
                    not clearBody(q.X,start.Y+7.5*t,q.Z,.74*R.size(a.rank),1.2*R.size(a.rank),.6*R.size(a.rank)) then
                    dist=math.max(0,i*.5-1)
                    break
                end
            end
            if dist<1.5 then return end
            a.leap={start=start,dir=dir,at=now,dist=dist}
            a.dir=dir
            a.leapAt=now+2.7
            a.energy-=12
            a.breachCount+=1
            a.ambush=now+1.2
        end
    end

    local function resolve(a,dt,now,speed)
        local old=a.pos
        local x,y,z=old.X,old.Y,old.Z
        local flying=a.path==4
        local fish=a.path==3
        local land=not flying and not fish
        local r,h,off=body(a)
        local m=a.move*speed*dt
        local dx,dz=m.X,m.Z
        local initialGround=A.ground(x,z)
        if land then
            if a.vertical<0 and a.grounded then a.vertical=0 end
            a.vertical=max(-62,a.vertical-78*dt)
            local vel=a.vertical*dt
            if vel>0 and not clearBody(x,y+vel,z,r,h,0) then vel=0 a.vertical=0 end
            y+=vel
        elseif fish then
            y=clamp(y+a.lift*speed*dt*.63,initialGround+off,-.68)
        else
            local base=max(initialGround,0)
            y=clamp(y+a.lift*speed*dt*.82,base+1.36,88)
        end
        local oldFeet=old.Y-off
        local climbing=false
        local function try(xx,zz)
            if abs(xx)>A.X-12 or abs(zz)>A.Z-12 then return false end
            local floor=A.ground(xx,zz)
            if fish and floor> -1.78 then return false end
            local raised=max(y, floor+off)
            if flying then raised=max(raised,floor+1.35) end
            for _,o in A.near(xx,zz) do
                if not A.inside(o,xx,zz,r) then continue end
                if oldFeet>=o.top-.06 and raised-off<o.top then raised=o.top+off end
                if oldFeet+h<=o.low+.06 and raised-off+h>o.low then raised=o.low-h+off end
                if raised-off>=o.top-.015 or raised-off+h<=o.low+.015 then continue end
                local diff=o.top-oldFeet
                if land and diff<=1.42 and diff>=-.05 and (a.grounded or a.vertical<0) then
                    raised=o.top
                elseif land and a.lift>.2 and a.moving and not a.tired and a.energy>0 and
                    o.kind~="roof" and o.kind~="crown" and o.kind~="blossom" and o.kind~="pine"
                    and o.kind~="wall" and o.top>y and diff<14 then
                    climbing=true
                    return false
                else
                    return false
                end
            end
            if not clearBody(xx,raised,zz,r,h,off) then return false end
            x,z,y=xx,zz,raised
            return true
        end
        if not try(x+dx,z+dz) then
            -- Stay on the face being climbed even at a diagonal corner.
            -- Axis sliding here would push the player off a narrow ledge.
            if not climbing and abs(dx)>.0001 then try(x+dx,z) end
            if not climbing and abs(dz)>.0001 then try(x,z+dz) end
            -- Always check the original column as well when moving vertically.
            if x==old.X and z==old.Z then try(x,z) end
        end
        a.climbing=climbing
        if land then
            local floor=A.support(x,z,max(y,old.Y)+.1,r)
            if climbing and clearBody(x,math.max(old.Y,y)+dt*8.8,z,r,h,0) then
                y=math.max(old.Y,y)+dt*8.8
                a.vertical=0
                a.grounded=false
            end
            a.swimming=floor<-.76 and y<.13 and not climbing
            local base=max(floor,-.78)
            if y<=base+.029 then
                y=base
                a.vertical=0
                a.grounded=true
            else a.grounded=false end
        else
            if not clearBody(x,y,z,r,h,off) then
                y=old.Y
                if not clearBody(x,y,z,r,h,off) then x,z=old.X,old.Z end
            end
            a.swimming=fish
        end
        a.pos=v(x,y,z)
    end

    function M.step(a,dt,now,baseSpeed)
        if a.leap then
            local leap=a.leap
            local t=clamp((now-leap.at)/1.14,0,1)
            local k=math.sin(t*math.pi)
            a.pos=leap.start+leap.dir*(k*leap.dist)+v(0,7.5*k,0)
            a.moving,a.swimming=true,false
            if t>=1 then a.leap=nil a.pos=leap.start a.swimming=true end
            return
        end
        local sprint=a.running and not a.tired and a.energy>0
        local speed=baseSpeed
        local striding=a.move.Magnitude>.03 and a.stun<=now
        a.moving=striding or (a.path>=3 and abs(a.lift)>.03 and a.stun<=now)
        if striding then a.dir=a.move.Unit end
        if a.rush>now then speed*=2.07
        elseif a.tired then speed*=.66
        elseif sprint then speed*=1.65 end
        if a.stun>now then speed=0 elseif a.slow>now then speed*=.44 end
        if a.swimming and a.path<=2 then speed*=.61 end
        resolve(a,dt,now,speed)
        if a.bot then return end
        local energy=R.energy(a)
        local cost
        if a.climbing then cost=13
        elseif a.moving and sprint then cost=17.5
        elseif a.tired then cost=a.moving and -8 or -22
        elseif a.moving then cost=a.swimming and a.path<=2 and 2.25 or .56
        else cost=-20 end
        a.energy=clamp(a.energy-cost*dt,0,energy)
        if a.energy<=0 then a.tired=true
        elseif a.energy>=energy*.32 then a.tired=false end
    end

    function M.drinkable(a)
        local p=a.pos
        return p.Y>=-1.4 and p.Y<=2.8 and A.ground(p.X,p.Z)<=1.62 and not a.leap
    end
    function M.cover(a)
        local p=a.pos
        if p.Y>12 then return false end
        for _,c in A.cover do
            if math.abs(c.y-p.Y)<5.9 and (p.X-c.x)^2+(p.Z-c.z)^2<c.r^2 then return true end
        end
        return false
    end
    return M
end
