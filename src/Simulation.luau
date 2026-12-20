-- Sva pravila borbe i napretka izvršavaju se na serveru.
-- Simulacija nema zavisnosti od prikaza pa se može testirati i bez Studija.
return function(R, V)
    local zero, north = V.new(), V.new(0,0,-1)
    local lake = V.new(R.lakeX,0,R.lakeZ)
    local Sim = {}
    Sim.__index = Sim
    local function flat(v) return V.new(v.X,0,v.Z) end
    local function normal(v)
        if v.Magnitude < 0.0001 then return north end
        return v.Unit
    end

    function Sim.new(notify)
        local self=setmetatable({
            units={}, time=0, sparks={}, events=notify or function() end,
        },Sim)
        for i,s in R.spots() do
            self.sparks[i]={pos=V.new(s.x,s.water and -2.4 or 1.65,s.z),water=s.water,ready=0}
        end
        return self
    end

    local function limitPoint(path,p)
        local f=flat(p)
        local delta=f-lake
        if path==3 then
            if delta.Magnitude > R.lakeRadius-2 then f=lake+normal(delta)*(R.lakeRadius-2) end
        else
            if f.Magnitude>R.radius then f=normal(f)*R.radius end
            if path~=4 and delta.Magnitude<R.lakeRadius+1.3 then
                f=lake+normal(delta)*(R.lakeRadius+1.3)
            end
            for _,t in R.trees do
                local base=V.new(t[1],0,t[2])
                local d=f-base
                if d.Magnitude<t[3]+1 then f=base+normal(d)*(t[3]+1) end
            end
        end
        return f + V.new(0,p.Y,0)
    end

    local function spawn(self,a)
        local point=R.starts[a.path]
        local x,z=point[1],point[2]
        local y = a.path==3 and -2.4 or (a.path==4 and 4 or 0)
        if a.bot then
            x,z=a.home.X,a.home.Z
            if a.path==4 then y=3 end
        else
            -- Izbjegni preklapanje igrača koji se istovremeno pojave.
            for _=1,5 do
                local clear=true
                for _,b in self.units do
                    if b~=a and not b.dead and (flat(b.pos)-V.new(x,0,z)).Magnitude<4 then
                        clear=false
                        break
                    end
                end
                if clear then break end
                x+=4
            end
        end
        a.pos=limitPoint(a.path,V.new(x,y,z))
        a.move,a.dir,a.lift=zero,north,0
        a.hp,a.energy=R.health(a),100
        a.dead,a.moving,a.running,a.jump=nil,false,false,0
        a.safe=self.time+(a.bot and 0 or R.shieldTime)
        a.lastHit=self.time
        a.slow,a.stun,a.attackAt,a.skillAt=0,0,0,0
        a.target,a.think=nil,0
    end

    function Sim:add(id,path,name,rank,home,record)
        local a={
            id=id,path=path,name=name,rank=rank or 1,bot=home~=nil,home=home,
            xp=0,mods=record and record.mods or {0,0,0},points=record and record.points or 0,
            kills=0,swings=0,casts=0,hits=0,lastInput=0,attackHeld=false,
        }
        spawn(self,a)
        self.units[id]=a
        return a
    end

    function Sim:populate()
        local list = {
            {2,1,-54,20},{1,1,-39,34},{2,1,-80,44},{2,1,-100,-52},
            {1,1,-75,-40},{2,2,-66,-7},{1,2,-17,5},{2,1,5,43},
            {1,2,-69,80},{2,2,-24,90},{1,3,-101,3},{2,3,-52,-60},
            {1,4,-34,-106},{1,3,38,80},{2,2,79,67},{2,2,13,-67},
            {3,1,50,6},{3,1,68,-10},{3,1,85,18},{3,2,36,-27},
            {3,2,88,-28},{3,3,53,-44},{3,4,100,0},
            {4,1,-6,46},{4,2,-90,10},{4,2,-45,-46},{4,2,2,-41},
            {4,3,84,-74},{4,2,-20,111},{1,4,15,-110},
        }
        for i,row in list do
            self:add(-i,row[1],"",row[2],V.new(row[3],0,row[4]))
        end
    end

    function Sim:award(a,amount)
        if a.bot or a.dead then return end
        a.xp+=amount
        while a.xp>=R.costs[a.rank] do
            a.xp-=R.costs[a.rank]
            if a.rank<6 then
                a.rank+=1
                if a.rank==6 and a.mods[1]+a.mods[2]+a.mods[3]+a.points==0 then a.points=1 end
                a.hp=R.health(a)
                self.events(a,"evolve",a.rank)
            elseif a.points+a.mods[1]+a.mods[2]+a.mods[3]<3*R.bonusLimit then
                a.points+=1
                self.events(a,"point")
            else
                a.xp=R.costs[6]-1
            end
        end
    end

    function Sim:upgrade(a,stat)
        if a.dead or a.rank~=6 or a.points<=0 or not (stat==1 or stat==2 or stat==3) then return end
        if a.mods[stat]>=R.bonusLimit then return end
        a.points-=1
        a.mods[stat]+=1
        if stat==1 then a.hp+=15 end
        self.events(a,"stat",stat)
    end

    local function canHit(self,a,b)
        return a~=b and not b.dead and b.safe<=self.time and not (a.bot and b.bot)
    end

    local function damage(self,a,victim,n)
        victim.hp=math.max(victim.hp-n,0)
        victim.hits+=1
        victim.lastHit=self.time
        if victim.bot then
            victim.think=0
            victim.target=a
        end
        self.events(a,"hit",victim.id,n)
        if victim.hp>0 then return end

        victim.dead=self.time+(victim.bot and 10 or R.recoverTime)
        victim.moving=false
        victim.attackHeld=false
        if not victim.bot then
            victim.rank=math.max(1,victim.rank-1)
            victim.xp=0
            self.events(victim,"down",a.bot and R.paths[a.path].forms[a.rank] or a.name)
        end
        if not a.bot then
            a.kills+=1
            local xp = victim.bot and (10+victim.rank*5) or 30
            a.hp=math.min(R.health(a),a.hp+15)
            self:award(a,xp)
            self.events(a,"kill",xp)
        end
    end

    local function attack(self,a,special)
        if a.dead or self.time<a.stun then return end
        local radius = 4.2+R.size(a.rank)*1.9
        if special then
            if a.rank~=6 or self.time<a.skillAt then return end
            a.skillAt=self.time+8
            a.casts+=1
            radius=17
        else
            if self.time<a.attackAt then return end
            a.attackAt=self.time+(a.bot and 1.6 or 0.51)
            a.swings+=1
        end

        local best,score=nil,math.huge
        for _,b in self.units do
            if not canHit(self,a,b) then continue end
            local delta=b.pos-a.pos
            local d=delta.Magnitude
            if d>radius+R.size(b.rank)*0.67 then continue end
            if special then
                if not b.bot then a.safe=0 end
                if a.path==2 then
                    b.stun=self.time+1.6
                elseif a.path==3 then
                    b.pos=limitPoint(b.path,b.pos+flat(a.pos-b.pos)*0.7)
                    b.slow=self.time+3
                elseif a.path==1 then
                    b.slow=self.time+4
                end
                damage(self,a,b,math.floor(R.power(a)*(a.path==1 and 1.8 or 1.4)))
            else
                local priority=d-2.1*normal(flat(delta)):Dot(a.dir)
                if priority<score then best,score=b,priority end
            end
        end
        if special and a.path==4 then a.hp=math.min(R.health(a),a.hp+45) end
        if best then
            if not best.bot then a.safe=0 end
            a.dir=normal(flat(best.pos-a.pos))
            damage(self,a,best,a.bot and 3+a.rank*2 or R.power(a))
        end
    end

    function Sim:action(a,action,value)
        if not a or a.dead then return end
        if action=="attack" then attack(self,a,false)
        elseif action=="skill" then attack(self,a,true)
        elseif action=="up" then self:upgrade(a,value)
        elseif action=="jump" and a.path<=2 and a.pos.Y<=0.01 and self.time>=a.stun then
            a.jump=28
        end
    end

    function Sim:input(a,move,lift,sprint,held)
        if a.dead then return end
        a.move=move.Magnitude>1 and move.Unit or move
        a.lift=math.clamp(lift,-1,1)
        a.running=sprint
        a.attackHeld=held
        a.lastInput=self.time
    end

    local function brain(self,a)
        if a.think>self.time then return end
        a.think=self.time+0.2
        local enemy=a.target
        if enemy and (enemy.dead or self.units[enemy.id]~=enemy or (enemy.pos-a.pos).Magnitude>22) then
            enemy=nil
            a.target=nil
        end
        local hostile=a.rank>=3 and a.path~=2
        if not enemy and hostile then
            local best=15
            for _,b in self.units do
                if not b.bot and canHit(self,a,b) then
                    local dist=(b.pos-a.pos).Magnitude
                    if dist<best then best,enemy=dist,b end
                end
            end
        end
        if enemy and (flat(a.pos)-a.home).Magnitude<28 then
            local d=enemy.pos-a.pos
            if hostile or a.rank>=2 then
                a.move=d.Magnitude<4 and zero or normal(flat(d))
                if d.Magnitude<5 and enemy.safe<=self.time then attack(self,a,false) end
            else
                a.move=-normal(flat(d))*0.85
            end
            return
        end
        a.target=nil
        local theta=self.time*0.43+a.id*1.43
        local steering=a.home+V.new(math.cos(theta)*6,0,math.sin(theta)*6)-flat(a.pos)
        a.move=normal(steering)*math.clamp(steering.Magnitude*0.09,0,0.6)
    end

    local function update(self,a,dt)
        if a.dead then
            if a.dead<=self.time then spawn(self,a) end
            return
        end
        if a.bot then brain(self,a)
        elseif self.time-a.lastInput>0.65 then self:input(a,zero,0,false,false) end

        local speed=a.bot and (6+a.rank*1.35) or R.speed(a)
        a.moving=a.move.Magnitude>0.02 and a.stun<=self.time
        if a.moving then a.dir=a.move.Unit end
        if a.energy<=0 then a.tired=true end
        if a.energy>24 then a.tired=false end
        if a.running and not a.tired and a.moving then
            speed*=1.53
            a.energy=math.max(0,a.energy-25*dt)
        else
            a.energy=math.min(100,a.energy+17*dt)
        end
        if a.stun>self.time then speed=0 elseif a.slow>self.time then speed*=0.42 end
        local p=a.pos+a.move*dt*speed
        local y=p.Y
        if a.path<=2 then
            a.jump-=80*dt
            y=math.max(0,y+a.jump*dt)
            if y==0 then a.jump=0 end
        elseif a.path==3 then
            y=math.clamp(y+a.lift*dt*speed*0.45,-6.7,-0.8)
        else
            y=math.clamp(y+a.lift*dt*speed*0.66,2.4,24)
        end
        a.pos=limitPoint(a.path,V.new(p.X,y,p.Z))
        if self.time-a.lastHit>5 then a.hp=math.min(R.health(a),a.hp+dt*3) end
        if a.bot then return end
        if a.attackHeld then attack(self,a,false) end
        for i,s in self.sparks do
            if s.ready<=self.time and (s.pos-a.pos).Magnitude<4.65 then
                s.ready=self.time+11
                a.hp=math.min(R.health(a),a.hp+4)
                local xp=a.path==2 and 7 or 5
                self:award(a,xp)
                self.events(a,"spark",xp,i)
            end
        end
    end

    function Sim:step(dt)
        self.time+=dt
        for _,a in self.units do update(self,a,dt) end
    end

    return Sim
end
