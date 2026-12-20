-- Authoritative simulation shared by the server and headless tests.
return function(R,V,A,Motion,Combat)
    local M=Motion(A,R,V)
    local v,zero=V.new,V.new()
    local min,max,floor=math.min,math.max,math.floor
    local Sim={}
    Sim.__index=Sim
    local function blank()
        return {mods={0,0,0,0},points=0,best=1}
    end
    function Sim.new(notify)
        local self=setmetatable({time=0,units={},events=notify or function() end,ready={},fields={},gates={},
            tick=0,serial=0,fx={},foodGrid={},players={},sleeps={}},Sim)
        for i,p in A.items do
            self.ready[i]=0
            local key=floor(p.x/24)*100+floor(p.z/24)
            self.foodGrid[key]=self.foodGrid[key] or {}
            table.insert(self.foodGrid[key],i)
        end
        return self
    end

    local function spawn(self,a)
        local p=A.starts[a.path]
        local x,z=p[1],p[2]
        if a.home then x,z=a.home.X,a.home.Z
        else
            for _=1,8 do
                local open=true
                for _,b in self.players do
                    if a~=b and not b.dead and A.distance(x,z,b.pos.X,b.pos.Z)<3 then open=false break end
                end
                if open then break end
                z+=3
            end
        end
        a.pos=M.birth(a.path,x,z)
        if a.guard then a.pos=a.home end
        a.move,a.dir,a.lift=zero,v(0,0,-1),0
        a.hp,a.energy=R.health(a),R.energy(a)
        a.food,a.water=100,100
        a.grounded,a.swimming,a.climbing=a.path<=2,a.path==3,false
        a.vertical,a.drinkTime,a.seconds=0,0,0
        a.dead,a.target,a.leap,a.cause,a.cast=nil,nil,nil,nil,nil
        a.safe=self.time+(a.bot and 0 or R.shieldTime)
        a.moving,a.running,a.tired,a.holdDrink,a.drinking,a.attackHeld=false,false,false,false,false,false
        a.slow,a.stun,a.attackAt,a.skillAt,a.otherAt,a.leapAt,a.lastInput=0,0,0,0,0,0,self.time
        a.revive,a.armor,a.fire,a.rush,a.ambush,a.hideAt=0,0,0,0,0,0
        a.hidden,a.inCover,a.touched,a.thirstWarn,a.foodWarn=false,false,{},false,false
        a.lastHit,a.lastFight,a.think,a.foodAt=self.time,-100,0,0
        a.rushHit={}
    end
    function Sim:add(id,path,name,rank,home,record,journal)
        local save=record or blank()
        local a={
            id=id,path=path,name=name,rank=rank or 1,bot=home~=nil,home=home,xp=0,mods=save.mods,
            points=save.points,best=save.best,book=journal or {marks=0,medals=0,forms=0,trails=0},
            trail=0,
            seen=0,missions=0,kills=0,swings=0,casts=0,hits=0,breachCount=0,started=self.time,
        }
        spawn(self,a)
        self.units[id]=a
        if not a.bot then self.players[id]=a end
        return a
    end
    function Sim:remove(id)
        self.units[id],self.players[id]=nil,nil
    end
    function Sim:populate()
        for i,b in A.beasts do
            local a=self:add(-i,b.path,"",b.rank,v(b.x,0,b.z))
            a.drinkSite=b.drink
        end
    end
    function Sim:record(a)
        return {mods=table.clone(a.mods),points=a.points,best=a.best}
    end

    function Sim:award(a,n)
        if a.bot or a.dead or n<=0 then return end
        a.xp+=n
        while a.xp>=R.costs[a.rank] do
            a.xp-=R.costs[a.rank]
            local event
            if a.rank<6 then
                a.rank+=1
                a.hp=R.health(a)
                event="evolve"
                if a.rank==6 then a.book.forms=R.maskAdd(a.book.forms,a.path) end
                if a.best<a.rank then
                    a.best=a.rank
                    if a.rank==2 or a.rank==4 or a.rank==6 then a.points+=1 end
                end
            elseif R.progress(a)<4*R.bonusLimit then
                a.points+=1
                event="point"
            else a.xp=R.costs[6]-1 end
            if event then self.events(a,event,a.rank) end
        end
    end
    function Sim:upgrade(a,k)
        if a.dead or a.points<1 or not (k==1 or k==2 or k==3 or k==4) then return end
        if a.mods[k]>=R.bonusLimit then return end
        a.mods[k]+=1
        a.points-=1
        if k==1 then a.hp+=16 elseif k==4 then a.energy+=22 end
        self.events(a,"stat",k)
    end

    local lessonXP={14,18,25,30,35,40}
    function Sim:lesson(a,n)
        if a.bot or R.maskHas(a.missions,n) then return end
        a.missions=R.maskAdd(a.missions,n)
        self.events(a,"lesson",n,lessonXP[n])
        self:award(a,lessonXP[n])
    end
    function Sim:fallen(a,reason)
        if a.dead then return end
        a.dead=self.time+(a.bot and (a.drinkSite and 18 or 26) or R.recoverTime)
        a.hp,a.attackHeld,a.hidden,a.cause=0,false,false,reason
        a.leap=nil
        if a.bot then return end
        if reason=="Hunger" or reason=="Thirst" then
            a.rank=1
            a.seen,a.missions=0,0
        else
            a.rank=max(1,a.rank-1)
        end
        a.xp=0
        self.events(a,"down",reason)
    end
    function Sim:action(a,action,value)
        if not a or a.dead then return end
        if action=="attack" then self:attack(a)
        elseif action=="skill" then self:cast(a,false)
        elseif action=="second" then self:cast(a,true)
        elseif action=="up" then self:upgrade(a,value)
        elseif action=="jump" then M.jump(a,self.time) end
    end
    function Sim:input(a,move,lift,sprint,held,drink)
        if a.dead then return end
        a.move=move.Magnitude>1 and move.Unit or move
        a.lift=math.clamp(lift,-1,1)
        a.running=sprint
        a.attackHeld=held
        a.holdDrink=drink==true
        a.lastInput=self.time
    end
    local none={}
    local function collect(self,a)
        local p=a.pos
        local ix,iz=floor(p.X/24),floor(p.Z/24)
        for dx=ix-1,ix+1 do
            for dz=iz-1,iz+1 do
                for _,i in self.foodGrid[dx*100+dz] or none do
                    if self.ready[i]>self.time then continue end
                    local s=A.items[i]
                    local d=(p.X-s.x)^2+(p.Z-s.z)^2
                    if d>16 or math.abs(p.Y-s.y)>4.25 then continue end
                    local edible=R.edible(a.path,s.kind)
                    if not edible and s.kind~="spark" and s.kind~="crown" then continue end
                    local h=R.food[s.kind]
                    if s.kind=="crown" and (p.Y<32 or a.path==4) then continue end
                    local center=M.center(a)
                    if not A.clear(center.X,center.Y,center.Z,s.x,s.y,s.z) then continue end
                    self.ready[i]=self.time+(s.kind=="crown" and 120 or 35)
                    if edible then
                        a.food=min(100,a.food+h.food)
                        a.foodWarn=false
                        self:lesson(a,1)
                    end
                    if s.kind=="crown" then self:lesson(a,6) end
                    a.hp=min(R.health(a),a.hp+(edible and 9 or 2))
                    self.events(a,"spark",h.xp,i)
                    self:award(a,h.xp)
                end
            end
        end
        for i,m in A.marks do
            if R.maskHas(a.seen,i) then continue end
            local dx,dz=p.X-m.x,p.Z-m.z
            if dx*dx+dz*dz>14^2 then continue end
            if m.wet and p.Y>10 or i==4 and p.Y<12 then continue end
            a.seen=R.maskAdd(a.seen,i)
            a.book.marks=R.maskAdd(a.book.marks,i)
            self.events(a,"mark",i,48)
            self:award(a,48)
            self:lesson(a,4)
        end
        local route=A.trails[a.path]
        local gate=route.gates[a.trail+1]
        if gate then
            local center=M.center(a)
            local q=v(gate.x,gate.y,gate.z)
            if (q-center).Magnitude<=5 and A.clear(center.X,center.Y,center.Z,q.X,q.Y,q.Z) then
                a.trail+=1
                local last=a.trail==#route.gates
                local gain=last and 95 or 16
                if last then a.book.trails=R.maskAdd(a.book.trails or 0,a.path) end
                a.energy=math.min(R.energy(a),a.energy+21)
                self:award(a,gain)
                self.events(a,"trail",a.trail,gain)
            end
        end
        a.inCover=M.cover(a)
        if a.inCover and not a.moving and not a.leap and not a.drinking and self.time-a.lastFight>1.8 then
            if a.hideAt==0 then a.hideAt=self.time+.45 end
            if self.time>=a.hideAt then
                a.hidden=true
                a.ambush=self.time+1.45
            end
        else a.hidden=false a.hideAt=0 end
    end

    local function survival(self,a,dt)
        a.seconds+=dt
        local exert=a.moving and a.running and not a.tired
        a.food=max(0,a.food-dt*(exert and .69 or .355))
        a.canDrink=M.drinkable(a)
        a.drinking=a.holdDrink and a.canDrink and not a.moving and a.path~=3 and a.stun<=self.time
        if a.path==3 and not a.leap then
            a.water=min(100,a.water+dt*12)
            if a.pos.Y< -5 then self:lesson(a,2) end
        else
            a.water=max(0,a.water-dt*(exert and .94 or .49))
        end
        if a.drinking then
            a.drinkTime+=dt
            if a.drinkTime>=1.2 then
                a.water=100
                a.drinkTime=0
                a.thirstWarn=false
                self:lesson(a,2)
                self.events(a,"water")
            end
        else a.drinkTime=0 end
        if a.food<=0 then self:fallen(a,"Hunger") return end
        if a.water<=0 then self:fallen(a,"Thirst") return end
        if a.water<26 and not a.thirstWarn then
            a.thirstWarn=true
            self.events(a,"need","water")
        end
        if a.food<26 and not a.foodWarn then
            a.foodWarn=true
            self.events(a,"need","food")
        end
        if a.foodAt<=self.time then
            collect(self,a)
            a.foodAt=self.time+.11
        end
    end

    local function brain(self,a)
        if self.time<a.think then return end
        a.think=self.time+.24
        local enemy=a.target
        if enemy and (enemy.dead or enemy.hidden or self.units[enemy.id]~=enemy or (enemy.pos-a.pos).Magnitude>26) then
            a.target=nil enemy=nil
        end
        local hostile=a.rank>=3 and a.path~=2 and not a.drinkSite
        if not enemy and hostile then
            local best=17
            for _,b in self.players do
                if b.dead or b.safe>self.time or b.hidden then continue end
                local dist=(b.pos-a.pos).Magnitude
                if dist<best and M.visible(a,b) then best,enemy=dist,b end
            end
        end
        if enemy and (M.flat(a.pos)-a.home).Magnitude<33 then
            a.drinking=false
            local d=enemy.pos-a.pos
            if hostile or a.rank>=2 and not a.drinkSite then
                a.move=d.Magnitude<3 and zero or M.unit(M.flat(d))
                if d.Magnitude<5.1 then self:attack(a) end
            else a.move=-M.unit(M.flat(d))*.9 end
            return
        end
        a.target=nil
        local theta=self.time*.26+a.id*1.43
        local target=a.home+v(math.cos(theta)*9,0,math.sin(theta)*9)
        if a.drinkSite then
            local drinking=(self.time+a.drinkSite*3)%21<13
            target=a.home+(drinking and zero or v(1,0,9))
            a.drinking=drinking and (target-M.flat(a.pos)).Magnitude<1.1
        end
        local steering=target-M.flat(a.pos)
        a.move=steering.Magnitude<.41 and zero or M.unit(steering)*math.clamp(steering.Magnitude*.23,0,.64)
    end
    local function update(self,a,dt)
        if a.dead then
            if a.dead<=self.time then spawn(self,a) end
            return
        end
        if a.bot then brain(self,a)
        elseif self.time-a.lastInput>.65 then self:input(a,zero,0,false,false,false) end
        M.step(a,dt,self.time,a.bot and 6+a.rank*1.35 or R.speed(a))
        if self.time-a.lastHit>7 and a.food>15 then a.hp=min(R.health(a),a.hp+dt*2.5) end
        if not a.bot then
            survival(self,a,dt)
            if a.dead then return end
            if a.attackHeld then self:attack(a) end
            if a.rush>self.time then self:rushHit(a) end
        end
    end
    function Sim:step(dt)
        self.time+=dt
        self.tick+=1
        if not next(self.players) then return end
        for _,a in self.players do update(self,a,dt) end
        for id,a in self.units do
            if a.bot and not a.guard and (self.tick+id)%3==0 then
                local active=false
                for _,p in self.players do
                    if (p.pos-a.pos).Magnitude<150 then active=true break end
                end
                if active then update(self,a,dt*3) end
            end
        end
        self:encounters(dt)
        self:updateFields()
    end
    Combat(Sim,R,A,M,V)
    return Sim
end
