return function(Sim,R,A,M,V)
    local v=V.new
    local min,max,abs,ceil,floor=math.min,math.max,math.abs,math.ceil,math.floor
    -- The same boundaries drive combat, the health bar and the encounter.
    local function inArena(p,k,r)
        local g=A.guardians[k]
        local y=p.Y
        return ((k==1 and y<24 and y>3) or (k==2 and y>=56 and y<=75) or (k==3 and y<9))
            and (p-v(g.x,g.y,g.z)).Magnitude<=r
    end
    function Sim:truce(a)
        if a.truceUntil and a.truceUntil>self.time then return true end
        for k,g in A.guardians do
            local gate=self.gates[k]
            if gate and gate.boss and inArena(a.pos,k,g.range) then return true end
        end
        return false
    end
    local function eligible(self,a,b)
        if a==b or a.dead or b.dead or b.safe>self.time then return false end
        if not a.bot and not b.bot and (self:truce(a) or self:truce(b)) then return false end
        if b.hidden and (a.pos-b.pos).Magnitude>3 then return false end
        if a.bot and b.bot then return false end
        return true
    end
    local function loot(self,b)
        local g=b.guard
        for _,p in self.players do
            if inArena(p.pos,g,A.guardians[g].range) then
                p.truceUntil=self.time+5
            end
        end
        self.gates[g]={cool=self.time+95}
        for id,d in b.contributors do
            local p=self.players[id]
            if p and not p.dead and inArena(p.pos,g,A.guardians[g].range+12) and d>=1 then
                local first=not R.maskHas(p.book.medals,g)
                p.book.medals=R.maskAdd(p.book.medals,g)
                p.kills+=1
                p.hp=R.health(p)
                p.food,p.water=100,100
                local n=first and 390 or 165
                self:award(p,n)
                self.events(p,"trophy",g,n)
            end
        end
        self:remove(b.id)
    end
    local function harm(self,a,b,n)
        if not eligible(self,a,b) then return false end
        n*=R.matchup(a,b)
        if R.boost(a,"fury",self.time) then n*=1.35 end
        if b.armor>self.time then n*=.34 end
        if b.guard then
            b.contributors[a.id]=(b.contributors[a.id] or 0)+n
            if b.charging>self.time then n*=.45
            elseif b.openUntil>self.time then n*=1.3
            elseif b.enraged then n*=.9 end
        end
        n=max(1,math.round(n))
        b.hp=max(0,b.hp-n)
        b.lastHit,b.lastFight=self.time,self.time
        b.hits+=1
        a.lastFight=self.time
        a.hidden,b.hidden=false,false
        a.reveal,b.reveal=self.time+1.2,self.time+1.2
        if not b.bot then a.safe=0 end
        if b.bot and not b.guard then b.target=a b.think=0 end
        if not a.bot then self.events(a,"hit",b.id,n) end
        if b.hp>0 then return true end
        if b.revive>self.time then
            b.hp=math.ceil(R.health(b)*.57)
            b.safe=self.time+2.3
            b.revive=0
            b.casts+=1
            self.events(b,"reborn")
            return true
        end
        if b.guard then
            self:fallen(b,"")
            loot(self,b)
        else
            self:fallen(b,a.guard and A.guardians[a.guard].name or (a.bot and R.paths[a.path].forms[a.rank] or a.name))
            if not a.bot then
                a.kills+=1
                local xp=b.bot and (8+8*b.rank+math.max(0,b.rank-2)^2*2) or 48
                a.hp=min(R.health(a),a.hp+13)
                if a.path~=2 then a.food=min(100,a.food+39) end
                self:lesson(a,3)
                self:award(a,xp)
                self.events(a,"kill",xp)
            end
        end
        return true
    end
    local function nearest(self,a,r)
        local best,score=nil,math.huge
        for _,b in self.units do
            local delta=b.pos-a.pos
            local d=delta.Magnitude
            if d>r+(b.guard and 3 or R.size(b.rank)*.67) then continue end
            if not eligible(self,a,b) then continue end
            local dot=M.unit(M.flat(delta)):Dot(a.dir)
            if a.aim and dot<-.18 and M.flat(delta).Magnitude>2.1 then continue end
            local priority=d-3*dot-(b.drinking and 3 or 0)
            if priority<score and M.visible(a,b) then best,score=b,priority end
        end
        return best
    end
    function Sim:botStrike(a,w)
        local b=w.target
        a.swings+=1
        if not b or b.startPos or self.units[b.id]~=b or not eligible(self,a,b) then return end
        local delta=b.pos-a.pos
        if delta.Magnitude>7 or not M.visible(a,b) then return end
        -- A committed strike can be dodged by moving behind the attacker.
        if M.flat(delta).Magnitude>1.2 and M.unit(M.flat(delta)):Dot(w.dir)<.46 then return end
        local heavy=a.rank>=4 and a.swings%3==0
        harm(self,a,b,R.power(a)*(heavy and 1.46 or .99))
    end
    function Sim:snap(a)
        local b=nearest(self,a,3.55)
        if not b then return end
        a.dash=0
        a.swings+=1
        local wet=a.chargingFromWater
        local multiplier=wet and (b.drinking and 3.2 or 2.55) or 1.48
        if harm(self,a,b,R.power(a)*multiplier) then
            if wet then
                self:lesson(a,5)
                self.events(a,"catch",b.id)
                a.ambush=0
            end
            if not b.guard and not b.dead then
                b.stun=self.time+(wet and 1.26 or .45)
                M.push(b,M.flat(a.pos-b.pos)*.48)
            end
        end
    end
    function Sim:attack(a)
        local now=self.time
        if a.bot or a.dead or a.stun>now or a.attackAt>now or a.drinking or a.dash>now then return end
        a.attackAt=now+.53
        a.hidden=false a.reveal=now+1
        a.swings+=1
        local b=nearest(self,a,4.2+R.size(a.rank)*1.95)
        if not b then return end
        local ambush=a.ambush>now
        local n=R.power(a)
        local delta=M.flat(b.pos-a.pos)
        local charge=a.runDist>=8 and now<=a.runUntil and a.runDir:Dot(a.dir)>.8 and
            (delta.Magnitude<1 or M.unit(delta):Dot(a.dir)>.46)
        local dive=a.path==4 and a.drop>=6 and now<=a.diveUntil and a.pos.Y>=b.pos.Y-3.1
        if (charge or dive) and now>=a.burstAt then
            local boost=(charge and min(.76,.26+a.runDist*.022) or 0)+(dive and min(1.48,.43+a.drop*.039) or 0)
            n*=1+min(1.85,boost)
            a.drop,a.runDist,a.burstAt=0,0,now+1.9
            self.events(a,dive and "dive" or "charge",b.id)
        end
        if ambush then
            n*=b.drinking and 2.65 or 1.85
            a.ambush=0
        end
        if not a.aim then a.dir=M.unit(M.flat(b.pos-a.pos)) end
        if harm(self,a,b,n) and ambush and not a.bot then
            self:lesson(a,5)
            self.events(a,"ambush")
        end
    end
    function Sim:rushHit(a)
        for _,b in self.units do
            if not a.rushHit[b.id] and (a.pos-b.pos).Magnitude<7 and eligible(self,a,b) and M.visible(a,b) then
                a.rushHit[b.id]=true
                harm(self,a,b,R.power(a)*2.4)
            end
        end
    end
    local function field(self,a,kind,center,radius,count,period,delay,inner)
        self.serial+=1
        self.fields[self.serial]={
            id=self.serial,owner=a,kind=kind,pos=center,r=radius,inner=inner or 0,
            next=self.time+delay,period=period,left=count,started=self.time,duration=delay+period*(count-1),
        }
    end
    function Sim:cast(a,secondary)
        local t=self.time
        if a.bot or a.dead or a.drinking or a.stun>t or a.rank<3 then return end
        if secondary and (a.rank<R.maxRank or t<a.otherAt) or not secondary and t<a.skillAt then return end
        local full=a.rank==R.maxRank
        local target=nearest(self,a,27)
        local p=a.path
        if not secondary and p==1 and not target then self.events(a,"closer") return end
        if p==5 and not secondary and (a.swimming or a.diving) and not M.canSurface(a) then
            self.events(a,"surface")
            return
        end
        a.casts+=1
        a.safe=0
        a.lastFight=t
        a.hidden=false a.reveal=t+1
        if secondary then
            a.otherAt=t+(p==4 and 30 or 15)
            if p==1 then
                a.rush=t+1.9
                a.rushHit={}
                a.energy=R.energy(a)
            elseif p==2 then
                for _,ally in self.players do
                    if not ally.dead and (ally.pos-a.pos).Magnitude<21 and M.visible(a,ally) then
                        ally.armor=t+6
                        ally.hp=min(R.health(ally),ally.hp+22)
                    end
                end
            elseif p==3 then
                field(self,a,"tide",a.pos,22,1,0,.23)
                a.hp=min(R.health(a),a.hp+55)
            elseif p==5 then field(self,a,"roll",a.pos,15,3,.27,.2)
            else a.revive=t+8 end
        else
            a.skillAt=t+(full and 8 or 11)
            local focus=target and target.pos or a.pos
            if p==1 then
                field(self,a,"wolves",focus,30,full and 3 or 1,.55,.4)
                self.fields[self.serial].prey=target
            elseif p==2 then
                field(self,a,"quake",a.pos,full and 19 or 12,1,0,.34)
            elseif p==3 then
                field(self,a,"vortex",a.pos,full and 19 or 13,full and 6 or 3,.32,.21)
            elseif p==5 then
                a.dashDir=a.aim or a.dir
                a.chargingFromWater=a.swimming or a.diving
                a.dash=t+(a.chargingFromWater and .53 or .32)
                a.diving=false
                a.vertical=0
                if a.chargingFromWater then a.pos=v(a.pos.X,-.78,a.pos.Z) end
            else
                field(self,a,"flame",focus,full and 15 or 10,full and 3 or 1,.68,.41)
            end
        end
        self.events(a,"power",secondary and 2 or 1)
    end

    local function strike(self,f)
        local a=f.owner
        if f.kind=="wolves" then
            local b=f.prey
            if b and eligible(self,a,b) and (a.pos-b.pos).Magnitude<38 and M.visible(a,b) then
                harm(self,a,b,R.power(a)*1.37)
            end
            return
        end
        local enemy=a.guard~=nil
        local power=enemy and 0 or R.power(a)
        for _,b in enemy and self.players or self.units do
            if not eligible(self,a,b) then continue end
            local delta=b.pos-f.pos
            local horizontal=M.flat(delta)
            local d=horizontal.Magnitude
            if d>f.r or d<f.inner then continue end
            local kind=f.kind
            if kind=="line" then
                local offset=b.pos-f.origin
                local length=M.flat(offset):Dot(f.dir)
                if length<0 or length>f.r or (M.flat(offset)-f.dir*length).Magnitude>4.75 then continue end
            end
            if abs(delta.Y)>(enemy and 18 or 10) then continue end
            if not enemy and not M.visible(a,b) then continue end
            if enemy then
                local n=(a.enraged and 55 or 37)
                if kind=="surge" then
                    M.push(b,-horizontal*.28)
                    n*=.42
                elseif kind=="line" then
                    M.push(b,f.dir*6)
                    n*=1.3
                elseif kind=="frost" then
                    b.slow=self.time+1.7
                elseif kind=="impact" then
                    M.push(b,M.unit(horizontal)*5)
                end
                harm(self,a,b,n)
            elseif kind=="quake" then
                b.stun=self.time+(b.guard and .72 or 2.2)
                harm(self,a,b,power*(a.rank==R.maxRank and 2.32 or 1.32))
            elseif kind=="tide" then
                if not b.guard then M.push(b,M.unit(horizontal)*10) end
                harm(self,a,b,power*1.65)
            elseif kind=="vortex" then
                if not b.guard then M.push(b,-horizontal*.35) end
                b.slow=self.time+1.2
                harm(self,a,b,power*.53)
            elseif kind=="roll" then
                if not b.guard then
                    M.push(b,-horizontal*.44)
                    b.stun=self.time+.63
                end
                harm(self,a,b,power*1.12)
            elseif kind=="flame" then
                harm(self,a,b,power*1.11)
            end
        end
    end
    function Sim:updateFields()
        for id,f in self.fields do
            if f.owner.dead or self.units[f.owner.id]~=f.owner then self.fields[id]=nil continue end
            if f.prey then f.pos=f.prey.pos end
            if self.time>=f.next then
                strike(self,f)
                f.left-=1
                if f.left<=0 then self.fields[id]=nil else f.next+=f.period end
            end
        end
    end

    local function awaken(self,k,num)
        local g=A.guardians[k]
        local pos=v(g.x,g.y,g.z)
        local boss=self:add(-1000-k,({2,4,3})[k],g.name,R.maxRank,pos)
        boss.guard=k
        boss.pos=pos
        boss.life=floor(g.life*(1+.5*math.min(4,num-1)))
        boss.hp=boss.life
        boss.contributors={}
        boss.attackAt=self.time+2.6
        boss.cycle=0
        boss.charging,boss.openUntil=0,0
        boss.saw=self.time
        boss.awake=self.time
        self.gates[k]={boss=boss}
        for _,p in self.players do
            if inArena(p.pos,k,g.range) then self.events(p,"boss",k) end
        end
        return boss
    end

    local function pattern(self,a,enemy)
        local k=a.guard
        a.cycle+=1
        a.swings+=1
        local late=a.enraged
        local waitTime=late and 1.06 or 1.38
        a.charging=self.time+waitTime+(a.cycle%3==2 and .17 or k==3 and a.cycle%3==1 and 1.14 or 0)
        a.openUntil=a.charging+1.05
        a.attackAt=self.time+waitTime+(late and 1.23 or 1.83)
        if a.cycle%3==2 then
            field(self,a,"ring",a.pos,late and 32 or 26,1,0,waitTime+.17,9)
        elseif k==1 and a.cycle%3==0 then
            field(self,a,"line",a.pos,34,1,0,waitTime)
            local f=self.fields[self.serial]
            f.origin=a.pos
            f.dir=M.unit(M.flat(enemy.pos-a.pos))
        elseif k==3 and a.cycle%3==1 then
            field(self,a,"surge",enemy.pos,17,4,.38,waitTime)
        else
            local kind=k==2 and "frost" or "impact"
            field(self,a,kind,enemy.pos,late and 13 or 10,1,0,waitTime)
            if late or k==2 then
                local n=0
                for id,p in self.players do
                    if not p.dead and (p.pos-a.home).Magnitude<48 and n<4 then
                        if p~=enemy then field(self,a,kind,p.pos,8,1,0,waitTime) end
                        n+=1
                    end
                end
                local side=v(-a.dir.Z,0,a.dir.X)
                field(self,a,kind,enemy.pos+side*18,8,1,0,waitTime+.4)
                field(self,a,kind,enemy.pos-side*18,8,1,0,waitTime+.4)
            end
        end
    end

    function Sim:encounters(dt)
        for i,g in A.guardians do
            local gate=self.gates[i]
            if gate and gate.cool and gate.cool>self.time then continue end
            local boss=gate and gate.boss
            local home=v(g.x,g.y,g.z)
            local target,num,best=nil,0,math.huge
            for _,p in self.players do
                if p.dead or not inArena(p.pos,i,boss and g.range or g.trigger) then continue end
                local d=(p.pos-(boss and boss.pos or home)).Magnitude
                num+=1
                if d<best then best,target=d,p end
            end
            if not boss and target then boss=awaken(self,i,num) end
            if not boss then continue end
            if not target then
                if self.time-boss.saw>8 then self:remove(boss.id) self.gates[i]=nil end
                continue
            end
            boss.saw=self.time
            if boss.hp<=boss.life*.5 and not boss.enraged then
                boss.enraged=true
                boss.casts+=1
                for _,p in self.players do if (p.pos-home).Magnitude<g.range then self.events(p,"phase",i) end end
            end
            if boss.stun>self.time then continue end
            boss.dir=M.unit(M.flat(target.pos-boss.pos))
            local windup=self.time<boss.attackAt-(boss.enraged and 1.23 or 1.83)
            boss.moving=best>7 and not windup
            if boss.moving then
                local nextPos=boss.pos+boss.dir*dt*(boss.enraged and 9 or 6)
                if (nextPos-home).Magnitude<({30,23,27})[i] and M.visible(boss,target) then
                    boss.pos=nextPos
                end
            end
            if self.time>=boss.attackAt then pattern(self,boss,target) end
        end
    end
    function Sim:bossInfo(a)
        for k,g in A.guardians do
            local gate=self.gates[k]
            local b=gate and gate.boss
            if b and inArena(a.pos,k,g.range) then
                return {id=k,hp=ceil(b.hp),max=b.life,rage=b.enraged,
                    open=b.charging<=self.time and self.time<b.openUntil}
            end
        end
    end
    function Sim:canSee(a,b)
        return not b.dead and (a.pos-b.pos).Magnitude<112 and
            (not b.hidden or a==b or (a.pos-b.pos).Magnitude<3)
    end
end
