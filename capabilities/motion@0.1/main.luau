-- Sampling is pure. State advances only through explicit host calls.
local M={}
local pi,tau,clamp,lerp=math.pi,2*math.pi,math.clamp,math.lerp
local empty=table.freeze({})
local function finite(v)
    return type(v)=="number" and math.abs(v)<math.huge
end
local function integer(v,minimum,maximum)
    return finite(v) and v%1==0 and v>=minimum and v<=maximum
end
local function smooth(u)
    return u*u*(3-2*u)
end
local function shortest(d)
    return (d+pi)%tau-pi
end

function M.ease(t,a,b)
    assert(a~=b,"ease needs a nonzero interval")
    return smooth(clamp((t-a)/(b-a),0,1))
end
function M.hold(t,a,b,c,d)
    return M.ease(t,a,b)*(1-M.ease(t,c,d))
end
function M.arc(t,a,b)
    assert(a~=b,"arc needs a nonzero interval")
    local u=clamp((t-a)/(b-a),0,1)
    return 4*u*(1-u)
end
function M.ring(t,k,cycle,decay)
    assert(cycle>0 and decay>0,"ring needs a positive period and decay")
    local u=math.max(0,t-k)
    return math.sin(tau*u/cycle)*math.exp(-u/decay)
end
function M.phase(current,distance,stride,offset)
    assert(finite(stride) and stride>0,"stride must be positive")
    return (current+distance/stride+(offset or 0))%1
end

-- Match the harmonic slopes and arithmetic of the original study curves.
local function slope(rows,i,j)
    if i==1 or i==#rows then return 0 end
    local l,m,r=rows[i-1],rows[i],rows[i+1]
    local s=(m[j]-l[j])/(m[1]-l[1])
    local q=(r[j]-m[j])/(r[1]-m[1])
    return if s*q<=0 then 0 else 2*s*q/(s+q)
end
local function cubic(a,b,u,d,p,q)
    return lerp(a,b,smooth(u))+d*u*(1-u)*((1-u)*p-u*q)
end
local function segment(rows,t)
    local lo,hi=1,#rows
    while lo<hi do
        local mid=math.ceil((lo+hi)/2)
        if rows[mid][1]<=t then lo=mid else hi=mid-1 end
    end
    return lo
end
-- Dynamic, authored rows. For constant rows track() precomputes the slopes.
function M.curve(t,rows)
    local n=#rows
    assert(n>0 and n<=4096 and finite(t),"curve needs 1–4096 keys and finite time")
    assert(#rows[1]>=2 and #rows[1]<=129,"curve needs 1–128 channels")
    if t<=rows[1][1] then return unpack(rows[1],2) end
    if t>=rows[n][1] then return unpack(rows[n],2) end
    local i=segment(rows,t)
    local a,b=rows[i],rows[i+1]
    local d=b[1]-a[1]
    assert(d>0 and #a==#b,"invalid curve interval, check the keys with track()")
    local u=(t-a[1])/d
    local out=table.create(#a-1)
    for j=2,#a do
        out[j-1]=cubic(a[j],b[j],u,d,slope(rows,i,j),slope(rows,i+1,j))
    end
    return unpack(out)
end

local modes={step=true,linear=true,smooth=true,["in"]=true,out=true,shape=true,hermite=true,angle=true}
local function sample(self,t,out)
    assert(finite(t),"track time must be finite")
    local rows=self.rows
    local i=segment(rows,t)
    local a,b=rows[i],rows[i+1]
    local d=if b then b[1]-a[1] else 1
    local u=(t-a[1])/d
    out=out or {}
    for j,name in self.names do
        local x=a[j+1]
        local mode=self.modes[j]
        if b and u>0 and mode~="step" then
            local y=b[j+1]
            if mode=="angle" then
                x+=shortest(y-x)*u
            elseif mode=="hermite" or mode=="shape" then
                x=cubic(x,y,u,d,self.slopes[i][j],self.slopes[i+1][j])
            else
                local f=if mode=="smooth" then smooth(u) elseif mode=="in" then u*u
                    elseif mode=="out" then u*(2-u) else u
                x=lerp(x,y,f)
            end
        end
        out[name]=x
    end
    return out
end
function M.track(input,options)
    local o=options or empty
    assert(#input>=1 and #input<=4096,"track needs 1–4096 keys")
    local width=#input[1]-1
    assert(width>=1 and width<=128 and #input*width<=65536,"invalid track channel count or sample budget")
    assert(not o.names or #o.names==width,"one name per channel required")
    assert(not o.modes or #o.modes==width,"one mode per channel required")
    local rows,names,curves,slopes,seen={},{},{},{},{}
    for j=1,width do
        local name=if o.names then o.names[j] else j
        local mode=if o.modes then o.modes[j] else o.mode or "shape"
        assert(not o.names or type(name)=="string" and name~="" and not seen[name],"duplicate or invalid channel "..j)
        assert(modes[mode],"unknown mode on channel "..j)
        names[j],curves[j],seen[name]=name,mode,true
    end
    for i=1,#input do
        local row=input[i]
        assert(#row==width+1,"wrong width at key "..i)
        local copy=table.create(width+1)
        for j=1,width+1 do
            assert(finite(row[j]),"nonfinite track sample at key "..i.." column "..j)
            copy[j]=row[j]
        end
        assert(i==1 or copy[1]>rows[i-1][1],"times must increase at key "..i)
        rows[i]=table.freeze(copy)
    end
    for i=1,#rows do
        local rates={}
        for j,mode in curves do
            if mode=="shape" then
                rates[j]=slope(rows,i,j+1)
                assert(finite(rates[j]),"nonfinite shape slope at key "..i)
            elseif mode=="hermite" then
                local v=o.slopes and o.slopes[i] and o.slopes[i][j]
                assert(finite(v),"missing Hermite slope at key "..i.." channel "..j)
                rates[j]=v
            end
        end
        slopes[i]=table.freeze(rates)
    end
    return table.freeze({sample=sample,rows=table.freeze(rows),names=table.freeze(names),
        modes=table.freeze(curves),slopes=table.freeze(slopes)})
end

-- Solve x'' + 2*z*w*x' + w^2*(x-goal) = 0 for a piecewise constant goal.
function M.spring(state,goal,w,z,dt)
    assert(finite(state.x) and finite(state.v) and finite(goal) and finite(w) and w>0 and
        finite(z) and z>=0 and finite(dt) and dt>=0,"invalid spring state, frequency, damping or step")
    if dt==0 then return state.x end
    local y,v=state.x-goal,state.v
    local a=w*z
    local c,s
    if z==1 then
        c=math.exp(-a*dt)
        s=c*dt
    elseif z<1 then
        local h=w*math.sqrt(1-z*z)
        local f=math.exp(-a*dt)
        c,s=f*math.cos(h*dt),f*math.sin(h*dt)/h
    else
        local h=w*math.sqrt(z*z-1)
        local fast,slow=math.exp(-(a+h)*dt),math.exp(-w*w*dt/(a+h))
        c,s=.5*(slow+fast),.5*(slow-fast)/h
    end
    local x=goal+c*y+s*(v+a*y)
    local nextV=c*v-s*(w*w*y+a*v)
    assert(finite(x) and finite(nextV),"spring exceeded numerical range")
    state.x,state.v=x,nextV
    return x
end

-- Scalar control layers. Signed mirror axes remain discrete in the host.
function M.layer(base,overlay,weight,options,out)
    local o=options or empty
    assert(finite(weight),"layer weight must be finite")
    local w=clamp(weight,0,1)
    out=out or {}
    if out~=base then
        assert(out~=overlay and out~=o.reference and out~=o.mask,"layer output aliases an input")
        table.clear(out)
        for k,v in base do out[k]=v end
    end
    for k,b in overlay do
        local m=if o.mask then o.mask[k] or 0 else 1
        assert(finite(m),"invalid mask for "..tostring(k))
        local u=w*clamp(m,0,1)
        if u==0 then continue end
        local a=base[k]
        local r=if o.reference then o.reference[k] else a
        assert(finite(a) and finite(b) and finite(r),"missing base, reference or value for "..tostring(k))
        if o.scales and o.scales[k] then
            assert(a>0 and b>0 and r>0,"scale layers need positive values")
            out[k]=a*(b/r)^u
        else
            local d=b-r
            if o.angles and o.angles[k] then d=shortest(d) end
            out[k]=a+d*u
        end
    end
    return out
end

local function unit(q)
    local d=math.sqrt(q[1]^2+q[2]^2+q[3]^2+q[4]^2)
    assert(finite(d) and d>0,"invalid quaternion")
    return {q[1]/d,q[2]/d,q[3]/d,q[4]/d}
end
function M.slerp(a,b,weight)
    assert(finite(weight),"rotation weight must be finite")
    local u=clamp(weight,0,1)
    local p,q=unit(a),unit(b)
    local dot=p[1]*q[1]+p[2]*q[2]+p[3]*q[3]+p[4]*q[4]
    local sign=if dot<0 then -1 else 1
    local c=math.abs(dot)
    local left,right=1-u,u
    if c<.9995 then
        local theta=math.acos(c)
        left,right=math.sin(left*theta)/math.sin(theta),math.sin(right*theta)/math.sin(theta)
    end
    for j=1,4 do p[j]=left*p[j]+sign*right*q[j] end
    return unit(p)
end

local Transition={}
Transition.__index=Transition
function M.transition(initial)
    return setmetatable({pose=table.clone(initial),age=0,duration=0},Transition)
end
function Transition:start(target,duration,options)
    assert(finite(duration) and duration>=0,"invalid transition duration")
    self.source,self.target=table.clone(self.pose),table.clone(target)
    self.age,self.duration,self.options=0,duration,options
    return self:advance(0)
end
function Transition:advance(dt,target)
    assert(finite(dt) and dt>=0 and self.source,"start a transition before advancing by a nonnegative step")
    if target then self.target=table.clone(target) end
    self.age=math.min(self.duration,self.age+dt)
    local w=if self.duration==0 then 1 else smooth(self.age/self.duration)
    return M.layer(self.source,self.target,w,self.options,self.pose)
end

-- Marker comparisons and wrapping use integer millionths of a local tick.
-- Retain rounding remainder across calls to support non-integral playback rates.
local scale,maxUnits=1000000,2^52
local function units(value)
    assert(finite(value) and value>=0 and value<=maxUnits/scale,"motion time outside clock range")
    return math.round(value*scale)
end
local function payload(value,depth,budget)
    if type(value)~="table" then
        assert(value==nil or type(value)=="string" or type(value)=="boolean" or finite(value),
            "marker payload requires plain data")
        return value
    end
    assert(depth<8,"marker payload too deep or cyclic")
    local copy={}
    for k,v in value do
        budget[1]-=1
        assert(budget[1]>=0 and (type(k)=="string" or finite(k)),"invalid payload key or marker budget exceeded")
        copy[k]=payload(v,depth+1,budget)
    end
    return table.freeze(copy)
end
local Clock={}
Clock.__index=Clock
function M.clock(duration,cues,options)
    local o=options or empty
    local period=units(duration)
    local limit=o.limit or 4096
    local markers,budget={},{65536}
    cues=cues or empty
    assert(period>0 and #cues<=4096 and integer(limit,1,16384),"invalid duration, marker count or event budget")
    assert(type(o.actor or "")=="string" and type(o.clip or "")=="string" and
        integer(o.generation or 1,0,maxUnits),"expected string actor and clip with integer generation")
    assert(o.rate==nil or finite(o.rate) and o.rate>=0,"invalid playback rate")
    for i=1,#cues do
        local row=cues[i]
        local at=units(row[1])
        assert(at<=period and type(row[2])=="string" and row[2]~="" and (row[3]==nil or finite(row[3]))
            and (row[4]==nil or type(row[4])=="string"),"invalid marker "..i)
        markers[i]=table.freeze({at=at,ordinal=i,name=row[2],gain=row[3] or 1,fx=row[4],
            payload=payload(row[5],0,budget)})
    end
    table.sort(markers,function(a,b)
        return if a.at==b.at then a.ordinal<b.ordinal else a.at<b.at
    end)
    return setmetatable({period=period,duration=period/scale,markers=table.freeze(markers),
        actor=o.actor or "",clip=o.clip or "",generation=o.generation or 1,rate=o.rate or 1,paused=o.paused==true,
        loop=o.loop==true,initial=o.includeZero==true,limit=limit,position=0,previous=0,elapsed=0,time=0,
        span=0,remainder=0,frozen=0,sequence=0,tick=0,events=empty,readers={}},Clock)
end
local function localTime(c,pos)
    return (if c.loop then pos%c.period else pos)/scale
end
function Clock:seek(elapsed)
    local pos=units(elapsed)
    if not self.loop then pos=math.min(pos,self.period) end
    self.position,self.previous,self.span,self.remainder,self.initial=pos,pos,0,0,false
    self.elapsed,self.time=pos/scale,localTime(self,pos)
    self.events=empty
    table.clear(self.readers)
    return self.time
end
function Clock:sample(alpha)
    assert(finite(alpha),"invalid interpolation fraction")
    local pos=math.min(self.position,self.previous+self.span*clamp(alpha,0,1))
    return localTime(self,pos)
end
function Clock:hitstop(steps)
    assert(integer(steps,0,maxUnits),"hitstop needs an integer step count")
    self.frozen=math.max(self.frozen,steps)
end

-- A batch publishes atomically. An oversize step can be retried in smaller slices.
local function collect(c,first,last,span,tick,sub)
    if last==first or #c.markers==0 then return empty end
    local p=c.period
    local from=if c.loop then math.floor(first/p) else 0
    local to=if c.loop then math.floor(last/p) else 0
    assert(to-from<=c.limit+1,"motion event budget exceeded, subdivide this advance")
    -- Skip preceding markers in the first cycle. Ordinals already break ties.
    local skip,hi=0,#c.markers
    local after=if c.initial then -1 else first-from*p
    while skip<hi do
        local mid=math.ceil((skip+hi)/2)
        if c.markers[mid].at<=after then skip=mid else hi=mid-1 end
    end
    local events
    for cycle=from,to do
        local offset=cycle*p
        for i=skip+1,#c.markers do
            local marker=c.markers[i]
            local at=offset+marker.at
            if at>last then break end
            events=events or {}
            local n=#events+1
            assert(n<=c.limit,"motion event budget exceeded, subdivide this advance")
            events[n]=table.freeze({actor=c.actor,clip=c.clip,generation=c.generation,
                tick=tick,substep=sub,fraction=(at-first)/span,loop=cycle,
                sequence=c.sequence+n,ordinal=marker.ordinal,time=marker.at/scale,elapsed=at/scale,
                name=marker.name,gain=marker.gain,fx=marker.fx,payload=marker.payload})
        end
        skip=0
    end
    return if events then table.freeze(events) else empty
end
local function advance(c,dt,tick,sub,manual)
    tick=tick or c.tick+1
    sub=sub or 0
    assert(integer(tick,0,maxUnits) and integer(sub,0,65535),"expected an integer tick and substep")
    assert(finite(dt) and dt>=0 and finite(c.rate) and c.rate>=0,"invalid clock step or playback rate")
    local running=manual or (not c.paused and c.frozen==0 and dt>0 and c.rate>0)
    local step=if manual then scale elseif running then dt*c.rate*scale+c.remainder else 0
    local delta=math.max(0,math.round(step))
    local start=c.position
    assert(finite(step) and delta<=maxUnits-start,"clock exceeded its numerical range")
    local finish=start+delta
    if not c.loop then finish=math.min(c.period,finish) end
    local events=collect(c,start,finish,delta,tick,sub)
    if running and not manual then c.remainder=step-delta end
    if not manual and c.frozen>0 then c.frozen-=1 end
    if finish>start then c.initial=false end
    c.previous,c.position,c.span=start,finish,delta
    c.time,c.elapsed=localTime(c,finish),finish/scale
    c.tick,c.events,c.sequence=tick,events,c.sequence+#events
    table.clear(c.readers)
    return events
end
function Clock:advance(dt,tick,substep)
    return advance(self,dt,tick,substep,false)
end
function Clock:step(tick,substep)
    return advance(self,1,tick,substep,true)
end
function Clock:read(consumer,emit)
    assert(type(consumer)=="string" and consumer~="" and type(emit)=="function","expected a reader name and callback")
    if #self.events==0 or self.readers[consumer] then return 0 end
    self.readers[consumer]=true
    local events=self.events
    for _,e in events do emit(e) end
    return #events
end

function M.merge(batches)
    local out,order={},{}
    for i=1,#batches do
        local batch=batches[i]
        assert(#out+#batch<=16384,"merged event budget exceeded")
        for j=1,#batch do
            local n=#out+1
            out[n],order[n]=batch[j],n
        end
    end
    table.sort(order,function(i,j)
        local a,b=out[i],out[j]
        if a.tick~=b.tick then return a.tick<b.tick end
        if a.substep~=b.substep then return a.substep<b.substep end
        if a.fraction~=b.fraction then return a.fraction<b.fraction end
        return i<j
    end)
    local events=table.create(#out)
    for i,index in order do events[i]=out[index] end
    return table.freeze(events)
end

-- Adapter for existing arrays of {id, title, ticks, cues}. Keep trusted row order.
function M.catalog(kit)
    local catalog={}
    for _,row in kit.moves do
        assert(not catalog[row[1]],"duplicate move "..row[1])
        catalog[row[1]]=row
    end
    function kit.get(id) return assert(catalog[id],id) end
    function kit.cues(id,from,to,emit)
        for _,cue in kit.get(id)[4] do
            if cue[1]>from and cue[1]<=to then emit(cue[2],cue[3],cue[1],cue[4]) end
        end
    end
    return kit
end

function M.bank(prefix,moves,runtime)
    -- A mounted asset may pass its own scoped vxl table.
    local host=runtime or vxl
    local paths,order={},{}
    if type(prefix)=="table" then
        for name,path in prefix do
            assert(type(name)=="string" and type(path)=="string","bank needs named paths")
            paths[name]=path
            table.insert(order,name)
        end
        table.sort(order)
    else
        assert(type(prefix)=="string" and moves,"bank needs an asset prefix and moves or a name map")
        for _,move in moves do
            for _,marker in move[4] do
                local name=marker[2]
                if paths[name] then continue end
                paths[name]=prefix..name..".wav"
                table.insert(order,name)
            end
        end
    end
    local function path(name)
        assert(paths[name],"unknown sound "..tostring(name))
        return paths[name]
    end
    local function play(name,gain,pan,loop,beat)
        return host.audio_play(path(name),gain or 1,pan or 0,loop or false,beat)
    end
    local function prepare()
        local prepared={}
        for _,name in order do
            local asset=paths[name]
            if not prepared[asset] then
                host.audio_prepare(asset)
                prepared[asset]=true
            end
        end
    end
    local function dispatch(event,pan)
        return play(event.name,event.gain,pan)
    end
    return table.freeze({prepare=prepare,path=path,play=play,dispatch=dispatch})
end

local Score={}
Score.__index=Score
function M.score(hz,capacity)
    capacity=capacity or 4096
    assert(integer(hz,1,10000) and integer(capacity,1,65536),"invalid score rate or event budget")
    return setmetatable({hz=hz,capacity=capacity,events={},active={}},Score)
end
local function append(score,row)
    local n=#score.events
    assert(n<score.capacity,"score overflow, increase the declared capture budget")
    local last=score.events[n]
    assert(integer(row.tick,1,maxUnits) and integer(row.substep,0,65535) and
        (not last or row.tick>last.tick or row.tick==last.tick and row.substep>=last.substep),
        "score requires chronological one-based ticks and zero-based substeps")
    score.events[n+1]=table.freeze(row)
    return n+1
end
function Score:add(event,path,pan,gain,loop)
    pan,gain=pan or 0,gain or event.gain or 1
    assert(finite(pan) and math.abs(pan)<=1 and finite(gain) and gain>=0 and gain<=1 and
        type(path)=="string" and path~="","invalid score path, gain or pan")
    local id=append(self,{tick=event.tick,substep=event.substep or 0,source=path,
        gain=gain,pan=pan,loop=loop==true,actor=event.actor,clip=event.clip,
        sequence=event.sequence,generation=event.generation,ordinal=event.ordinal,fraction=event.fraction})
    self.active[id]=true
    return id
end
function Score:stop(tick,id,substep)
    assert(self.active[id],"unknown or already stopped voice")
    append(self,{tick=tick,substep=substep or 0,stop=id})
    self.active[id]=nil
end
function Score:export(ticks)
    local n=#self.events
    assert(integer(ticks,1,maxUnits) and (n==0 or self.events[n].tick<=ticks),"invalid score duration")
    return table.freeze({hz=self.hz,ticks=ticks,events=table.freeze(table.clone(self.events))})
end

return table.freeze(M)
