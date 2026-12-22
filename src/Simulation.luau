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
        -- Roaming predators ignore a player still choosing their first move.
        -- This is separate from the timed shield against other players.
        a.startPos=not a.bot and a.pos or nil
        a.move,a.dir,a.lift=zero,v(0,0,-1),0
        a.hp,a.energy=R.health(a),R.energy(a)
        a.food,a.water=100,100
        a.grounded,a.swimming,a.climbing=R.feet(a.path) and a.pos.Y>=0,a.path==3 or a.path==5 and a.pos.Y<0,false
        a.vertical,a.seconds=0,0
        a.dead,a.target,a.leap,a.cause,a.cast=nil,nil,nil,nil,nil
        a.safe=self.time+(a.bot and 0 or R.shieldTime)
        a.moving,a.running,a.tired,a.holdDrink,a.drinking,a.attackHeld=false,false,false,false,false,false
        a.slow,a.stun,a.attackAt,a.skillAt,a.otherAt,a.leapAt,a.lastInput=0,0,0,0,0,0,self.time
        a.revive,a.armor,a.fire,a.rush,a.ambush=0,0,0,0,0
        a.hidden,a.inCover,a.touched,a.thirstWarn,a.foodWarn=false,false,{},false,false
        a.lastHit,a.lastFight,a.think,a.foodAt=self.time,-100,0,0
        a.rushHit={}
        a.aim,a.runDir,a.windup,a.bush,a.coverType,a.fleeFrom=nil,nil,nil,nil,nil,nil
        a.runDist,a.runUntil,a.drop,a.diveUntil,a.dash,a.reveal,a.burstAt=0,0,0,0,0,0,0
        a.diving,a.chargingFromWater=false,false
        a.intent="Roam"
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
        a.xp+=R.boost(a,"wisdom",self.time) and n*2 or n
        while a.xp>=R.costs[a.rank] do
            a.xp-=R.costs[a.rank]
            local event
            if a.rank<R.maxRank then
                a.rank+=1
                a.hp=R.health(a)
                event="evolve"
                if a.rank==R.maxRank then a.book.forms=R.maskAdd(a.book.forms,a.path) end
                if a.best<a.rank then
                    a.best=a.rank
                    if a.rank%2==0 then a.points+=1 end
                end
            elseif R.progress(a)<4*R.bonusLimit then
                a.points+=1
                event="point"
            else a.xp=R.costs[R.maxRank]-1 end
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
        if action=="attack" or action=="skill" or action=="second" or action=="jump" then a.startPos=nil end
        if action=="attack" then self:attack(a)
        elseif action=="skill" then self:cast(a,false)
        elseif action=="second" then self:cast(a,true)
        elseif action=="up" then self:upgrade(a,value)
        elseif action=="jump" then M.jump(a,self.time) end
    end
    function Sim:input(a,move,lift,sprint,held,drink,aim)
        if a.dead then return end
        if held or move.Magnitude>.03 or math.abs(lift)>.03 then a.startPos=nil end
        if aim then a.aim=aim a.dir=aim end
        a.move=move.Magnitude>1 and move.Unit or move
        a.lift=math.clamp(lift,-1,1)
        if a.path==4 then
            local length=math.max(1,math.sqrt(a.move.Magnitude^2+a.lift^2))
            a.move,a.lift=a.move/length,a.lift/length
        end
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
                    if not R.food[s.kind].loot and not edible and s.kind~="spark" and s.kind~="crown" and s.kind~="rune" then continue end
                    local h=R.food[s.kind]
                    if s.kind=="crown" and (p.Y<32 or a.path==4) then continue end
                    local center=M.center(a)
                    if not A.clear(center.X,center.Y,center.Z,s.x,s.y,s.z) then continue end
                    if h.loot then
                        if self.pickup and self.pickup(a,s.kind,i) then
                            self.ready[i]=self.time+(s.kind=="token" and 105 or 240)
                            self.events(a,"loot",s.kind,i)
                        end
                        continue
                    end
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
            if m.depth and p.Y>m.depth+6 then continue end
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
    end
    local function stealth(self,a)
        local mode,idx=M.cover(a)
        a.inCover=mode~=nil
        a.coverType,a.bush=mode,idx
        local quiet=not (a.running and a.moving) and not a.leap and not a.drinking and
            not a.attackHeld and a.dash<=self.time and a.reveal<=self.time and self.time-a.lastFight>.95
        a.hidden=quiet and (mode=="bush" or mode=="submerged" or mode=="timber" and not a.moving)
        if a.hidden then a.ambush=self.time+1.25 end
    end
    local function survival(self,a,dt)
        a.seconds+=dt
        local exert=a.moving and a.running and not a.tired
        a.food=max(0,a.food-dt*(exert and .69 or .355))
        a.canDrink=a.path~=3 and M.drinkable(a)
        local atBank=a.holdDrink and a.canDrink and not a.moving and a.stun<=self.time
        local swimming=(a.path==3 or a.path==5 and a.swimming) and not a.leap
        a.drinking=atBank and a.water<100
        if atBank then
            -- Credit each sip immediately. Holding the control at full water is idle.
            if a.drinking then
                a.water=min(100,a.water+R.drinkRate*dt)
                if a.water>=100 then
                    a.drinking=false
                    self:lesson(a,2)
                    self.events(a,"water")
                end
            end
        elseif swimming then
            a.water=min(100,a.water+dt*12)
        else
            a.water=max(0,a.water-dt*(exert and .94 or .49))
        end
        if swimming and a.pos.Y< -5 then self:lesson(a,2) end
        if a.food<=0 then self:fallen(a,"Hunger") return end
        if a.water<=0 then self:fallen(a,"Thirst") return end
        if a.water>R.lowNeed then
            a.thirstWarn=false
        elseif not a.thirstWarn and not a.drinking and not swimming then
            a.thirstWarn=true
            self.events(a,"need","water")
        end
        if a.food<=R.lowNeed and not a.foodWarn then
            a.foodWarn=true
            self.events(a,"need","food")
        end
        stealth(self,a)
        if a.foodAt<=self.time then
            collect(self,a)
            a.foodAt=self.time+.11
        end
    end

    local function steer(a,dir)
        -- Test a few headings to avoid running into tree trunks or onto a beach.
        local p=a.pos
        for _,angle in {0,.69,-.69,1.38,-1.38,2.1,-2.1} do
            local c,s=math.cos(angle),math.sin(angle)
            local d=v(dir.X*c-dir.Z*s,0,dir.Z*c+dir.X*s)
            local q=p+d*4.6
            if math.abs(q.X)>A.X-13 or math.abs(q.Z)>A.Z-13 then continue end
            local y=A.ground(q.X,q.Z)
            if a.path==3 and y> -2.4 or a.path<=2 and y< -1.7 then continue end
            local solid=false
            for _,o in A.near(q.X,q.Z) do
                if o.top>p.Y+1 and o.low<p.Y+2 and A.inside(o,q.X,q.Z,1.45) then solid=true break end
            end
            if not solid then return d end
        end
        return zero
    end
    local function threat(a,b)
        if a==b or b.dead or b.guard or b.hidden or not R.predator(b.path,b.rank) then return false end
        if b.path==3 and a.path~=3 and not a.swimming and not b.leap then return false end
        if a.path==3 and b.path~=3 and b.path~=5 and not b.swimming then return false end
        return b.rank>a.rank or (b.rank==a.rank and not R.predator(a.path,a.rank))
    end
    local function brain(self,a)
        local t=self.time
        if a.stun>t then a.windup=nil a.move=zero a.lift=0 return end
        if a.windup then
            local w=a.windup
            a.move=zero a.lift=0
            if t<w.at then return end
            a.windup=nil
            self:botStrike(a,w)
            a.think=t+.15
            return
        end
        if t<a.think then return end
        a.think=t+.16
        local hostile=R.predator(a.path,a.rank)
        local enemy=a.target
        if enemy and (enemy.dead or enemy.hidden or enemy.startPos or self.units[enemy.id]~=enemy or (enemy.pos-a.pos).Magnitude>36 or t-a.lastHit>7) then
            a.target=nil enemy=nil
        end
        local danger,alarm=nil,20+a.rank*.7
        local range=hostile and 21+2*a.rank or 0
        for _,b in self.players do
            if b.dead or b.hidden then continue end
            local d=(b.pos-a.pos).Magnitude
            if d<alarm and threat(a,b) and M.visible(a,b) then danger,alarm=b,d end
            if d<range and not b.startPos and b.safe<=t and b.rank<=a.rank and not a.drinkSite and M.visible(a,b) then
                if a.path==3 and not b.swimming and b.path~=3 then continue end
                range,enemy=d,b
            end
        end
        -- Nearby wild predators also scare smaller animals, even without a player attack.
        if not enemy and not danger then
            for _,b in self.awake or none do
                if (b.pos-a.pos).Magnitude<alarm and threat(a,b) and M.visible(a,b) then
                    danger,alarm=b,(b.pos-a.pos).Magnitude
                end
            end
        end
        a.fleeFrom=nil
        a.intent="Roam"
        a.lift=0
        local leash=(M.flat(a.pos)-a.home).Magnitude
        if enemy and enemy.rank>a.rank and not hostile and a.path~=2 then danger=enemy end
        if danger and leash<54 then
            a.intent="Flee"
            a.fleeFrom=danger.id
            a.drinking=false
            a.move=steer(a,M.unit(M.flat(a.pos-danger.pos)))
            if a.path==4 then a.lift=.72 elseif a.path==3 and a.pos.Y> -8 then a.lift=-.42 end
            return
        end
        if enemy and leash<57 then
            a.drinking=false
            local d=enemy.pos-a.pos
            if a.drinkSite or a.rank==1 and not hostile then
                a.intent="Flee"
                a.move=steer(a,-M.unit(M.flat(d)))
                return
            end
            a.intent="Hunt"
            a.dir=M.unit(M.flat(d))
            if a.path==3 or a.path==4 then a.lift=math.clamp(d.Y*.28,-1,1) end
            a.move=d.Magnitude<3.1 and zero or steer(a,a.dir)
            if d.Magnitude<6.4 and t>=a.attackAt and M.visible(a,enemy) then
                a.move=zero
                a.windup={at=t+(.48-.025*a.rank),target=enemy,dir=a.dir}
                a.attackAt=t+1.09-a.rank*.036
            end
            return
        end
        a.target=nil
        local theta=t*.26+a.id*1.43
        local target=a.home+v(math.cos(theta)*9,0,math.sin(theta)*9)
        if a.path==4 then a.lift=math.clamp((A.ground(a.home.X,a.home.Z)+4-a.pos.Y)*.17,-1,1)
        elseif a.path==3 then
            local depth=math.max(A.ground(a.pos.X,a.pos.Z)+2,-3-(a.rank>=4 and 12 or 0))
            a.lift=math.clamp((depth-a.pos.Y)*.22,-.55,.55)
        end
        if a.drinkSite then
            local drinking=(t+a.drinkSite*3)%21<13
            target=a.home+(drinking and zero or v(1,0,9))
            a.drinking=drinking and (target-M.flat(a.pos)).Magnitude<1.1
        end
        local delta=target-M.flat(a.pos)
        a.move=delta.Magnitude<.41 and zero or steer(a,M.unit(delta))*math.clamp(delta.Magnitude*.23,0,.64)
    end
    local function update(self,a,dt)
        if a.dead then
            if a.dead<=self.time then spawn(self,a) end
            return
        end
        if a.startPos and (a.pos-a.startPos).Magnitude>1 then a.startPos=nil end
        if a.bot then brain(self,a)
        elseif self.time-a.lastInput>.65 then self:input(a,zero,0,false,false,false) end
        local speed=R.speed(a)
        if a.bot then
            speed=11.5+a.rank*1.09
            if a.intent=="Hunt" and a.rank>=3 then speed*=1.16 end
        end
        if a.hidden and not a.running then speed*=.56 end
        M.step(a,dt,self.time,speed)
        if self.time-a.lastHit>7 and a.food>15 then a.hp=min(R.health(a),a.hp+dt*2.5) end
        if not a.bot then
            if R.boost(a,"regen",self.time) then
                local maxHP=R.health(a)
                a.hp=min(maxHP,a.hp+maxHP*.05*dt)
            end
            survival(self,a,dt)
            if a.dead then return end
            if a.dash>self.time then self:snap(a)
            elseif a.attackHeld then self:attack(a) end
            if a.rush>self.time then self:rushHit(a) end
        end
    end
    function Sim:step(dt)
        self.time+=dt
        self.tick+=1
        if not next(self.players) then return end
        for _,a in self.players do update(self,a,dt) end
        if not self.awake or self.tick%6==1 then
            self.awake={}
            for _,a in self.units do
                if not a.bot or a.guard then continue end
                for _,p in self.players do
                    if (p.pos-a.pos).Magnitude<160 then table.insert(self.awake,a) break end
                end
            end
        end
        for _,a in self.awake do
            if (self.tick+a.id)%3==0 then update(self,a,dt*3) end
        end
        self:encounters(dt)
        self:updateFields()
    end
    Combat(Sim,R,A,M,V)
    return Sim
end
