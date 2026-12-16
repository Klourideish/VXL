--!nonstrict

export type BehaviourTuning = {frequency: number?, intensity: number?, duration: number?, variation: number?, recovery: number?}
export type Personality = {
    boldness: number?, sensitivity: number?, expressiveness: number?,
    recovery: number?, empathy: number?, temperament: string?,
    frequency: number?, intensity: number?, duration: number?, variation: number?,
    behaviours: {[string]: BehaviourTuning}?,
}
export type RelativeSource = {id: (number | string)?, x: number?, y: number?, z: number?, perceived: boolean?}
export type AttentionTarget = {
    id: number | string, kind: string?, x: number, y: number, z: number,
    visible: boolean?, perceived: boolean?, interest: number?, distress: number?, excitement: number?,
}
export type Candidate = {
    id: (number | string)?, x: number, y: number, z: number, vx: number?, vy: number?, vz: number?,
    radius: number?, mass: number?, visible: boolean?, perceived: boolean?,
}
export type Observer = {
    x: number, y: number, z: number, vx: number?, vy: number?, vz: number?,
    fx: number?, fy: number?, fz: number?, radius: number?, minSpeed: number?,
    sight: number?, fov: number?, omniscient: boolean?, visible: ((Candidate) -> boolean)?,
}
export type Threat = {
    id: (number | string)?, time: number, closestTime: number, distance: number, separation: number,
    urgency: number, intersects: boolean, x: number, y: number, z: number,
}
export type EmotionContext = {
    observer: Observer?, candidates: {Candidate}?, load: number?, tension: number?,
    acceleration: number?, fall: number?, intensity: number?,
    targets: {AttentionTarget}?, moving: number?, uncertainty: number?, activity: boolean?, embodied: boolean?,
}
export type EmotionSample = {
    expression: string, from: string, blend: number, weight: number, weights: {[string]: number},
    age: number, event: string?, serial: number, variant: number,
    gazeX: number, gazeY: number, gazeZ: number, brace: number, flinch: number, recovery: number,
    blink: number, threat: Threat?,
    attention: {id: number | string, kind: string, x: number, y: number, z: number, weight: number,
        visible: boolean, age: number, distress: number, excitement: number}?,
    mood: {[string]:number}, actions: {[string]:number}, actionSides: {[string]:number},
    actionPhases: {[string]:number}, actionSerials: {[string]:number}, actionSerial: number, actionSide: number,
}

local Emotion = {}
local clamp, sqrt, exp, max, min = math.clamp, math.sqrt, math.exp, math.max, math.min
local EPSILON = 1e-7

Emotion.expressions = table.freeze({
    "neutral", "relaxed", "curious", "attentive", "happy", "excited", "confident", "smug",
    "concerned", "frightened", "surprised", "startled", "strained", "exhausted",
    "frustrated", "angry", "dazed", "confused", "relieved", "embarrassed",
})

local known = {}
for _, name in Emotion.expressions do known[name] = true end

local defaults = table.freeze({
    boldness = .56, sensitivity = .68, expressiveness = .78, recovery = .48, empathy = .69, temperament = "determined",
    frequency=1, intensity=1, duration=1, variation=.78,
})
local temperaments = {warm = true, wary = true, cocky = true, grumpy = true, determined = true}
-- Nominal interval between eligible spontaneous performances, then base duration.
-- A zero interval marks gestures started by a reaction, a mood or the author.
local rhythms = {
    glance={2.75,.61}, tilt={4.85,1.14}, listen={5.5,1.34}, shift={3.9,1.55},
    fidget={4.45,1.34}, inspect={4.25,1.44}, check={3.6,.98}, settle={6.1,1.72},
    celebrate={0,1.28}, startle={0,.59}, shiver={0,1.54}, exhale={0,1.33},
}
Emotion.gestures=table.freeze({"glance","tilt","listen","shift","fidget","inspect","check","settle",
    "celebrate","startle","shiver","exhale"})

-- Priority, duration, repeat interval, and expression sequence. Physical events use
-- a fast peak and a different expression during the settling phase.
local events = {
    impact      = {90, 1.04, .36, "startled", "dazed", "relieved"},
    near_miss   = {67,  .88, .75, "startled", "relieved"},
    land        = {29,  .64, .26, "strained", "relieved"},
    launch      = {72,  .91, .44, "surprised", "excited"},
    catch       = {61,  .91, .37, "surprised", "confident", "happy"},
    throw       = {37,  .55, .20, "strained", "confident"},
    explosion   = {76,  .90, .59, "startled", "concerned"},
    ally_impact = {58,  .84, .52, "surprised", "concerned"},
    cooperate   = {49,  .90, .52, "happy", "excited"},
    fail        = {54,  .87, .48, "confused", "embarrassed"},
    victory     = {77, 1.46, .69, "excited", "happy", "confident"},
    defeat      = {69, 1.28, .62, "confused", "frustrated", "exhausted"},
    jump        = {20,  .30, .18, "attentive", "happy"},
    lift        = {28,  .58, .22, "attentive", "strained"},
    surprise    = {52,  .63, .34, "surprised", "curious"},
    recovery    = {47,  .85, .45, "dazed", "relieved"},
}
local social = {ally_impact = true, cooperate = true}
local flinches = {impact = true, near_miss = true, explosion = true}

local function smooth(value, target, dt, rate)
    return target + (value - target) * exp(-rate * dt)
end

local function smoothstep(value)
    local t = clamp(value, 0, 1)
    return t*t*(3-2*t)
end

local function unit(x, y, z)
    local length = sqrt(x*x + y*y + z*z)
    if length <= EPSILON then return 0, 0, 0 end
    return x/length, y/length, z/length
end

local function nextVariant(actor)
    actor.seed = (actor.seed * 48271) % 2147483647
    return actor.seed / 2147483647
end

function Emotion.personality(actor, options)
    local p = actor.traits
    for _, key in {"boldness", "sensitivity", "expressiveness", "recovery", "empathy"} do
        local value = options[key]
        if type(value) == "number" and value == value then p[key] = clamp(value, 0, 1) end
    end
    if temperaments[options.temperament] then p.temperament = options.temperament end
    for _,key in {"frequency","intensity","duration","variation"} do
        local v=options[key]
        if type(v)=="number" and v==v then
            p[key]=clamp(v,if key=="duration" then .15 else 0,if key=="variation" then 1 else 2)
        end
    end
    if options.behaviours then
        for name,changes in options.behaviours do
            if rhythms[name] and type(changes)=="table" then
                local tuning=p.behaviours[name] or {}
                for _,key in {"frequency","intensity","duration","variation","recovery"} do
                    local v=changes[key]
                    if type(v)=="number" and v==v then
                        tuning[key]=clamp(v,if key=="duration" then .15 else 0,
                            if key=="variation" or key=="recovery" then 1 else 2)
                    end
                end
                p.behaviours[name]=tuning
            end
        end
    end
    return p
end

local function lifeDraw(actor)
    actor.lifeSeed=actor.lifeSeed*48271%2147483647
    return actor.lifeSeed/2147483647
end

local function restTime(actor,name,initial)
    local base=rhythms[name][1]
    local draw=lifeDraw(actor)
    local localTuning=actor.traits.behaviours[name]
    local v=if localTuning and localTuning.variation~=nil then localTuning.variation else actor.traits.variation
    return base*(if initial then .12+.74*draw else 1+v*(draw*1.64-.82))
end

function Emotion.new(personality, seed)
    local weights = {}
    for _, name in Emotion.expressions do weights[name] = 0 end
    weights.neutral = 1
    local start = seed or 1
    assert(start == start and math.abs(start) < math.huge, "expected a finite character emotion seed")
    local actor = {
        clock = 0, seed = math.floor(start) % 2147483646 + 1, traits = table.clone(defaults), cooldowns = {},
        load = 0, tension = 0, fall = 0, acceleration = 0, intensity = 1, fatigue = 0,
        loudestImpact = -1e20, impactId = false, queryAt = -1e20, serial = 0,
        lifeSeed=(math.floor(start)%2147483646*69621+257)%2147483646+1,
        embodied=true, moving=0, uncertainty=0, slots={}, stressUntil=0, alert=0,
        blinkAt = 2, idleAt = 2.8, idleChoice = "relaxed",
        view = {
            expression = "neutral", from = "neutral", blend = 1, weight = 0, weights = weights, age = 0,
            event = nil, serial = 0, variant = .5, gazeX = 0, gazeY = 0, gazeZ = 0,
            brace = 0, flinch = 0, recovery = 0, blink = 0, threat = nil,
            mood={stress=.10,fatigue=0,confidence=.52,interest=.10,excitement=0,embarrassment=0,relief=0},
            actions={},actionSides={},actionPhases={},actionSerials={},actionSerial=0,actionSide=1,
        },
    }
    actor.traits.behaviours={}
    if personality then Emotion.personality(actor, personality) end
    for _,name in Emotion.gestures do
        local side=if lifeDraw(actor)<.50 then -1 else 1
        actor.slots[name]={wait=restTime(actor,name,true),side=side,age=0,duration=0,amount=0,manual=false}
        actor.view.actions[name],actor.view.actionPhases[name],actor.view.actionSerials[name]=0,0,0
        actor.view.actionSides[name]=side
    end
    actor.blinkAt = 1.5 + nextVariant(actor) * 2.3
    actor.idleAt = 1.8 + nextVariant(actor) * 1.8
    return actor
end

local function withheld(candidate)
    return candidate.visible == false or candidate.perceived == false
end

local function seen(observer, candidate)
    return not withheld(candidate) and (not observer.visible or observer.visible(candidate))
end

local function relative(observer, candidate)
    return candidate.x-observer.x, candidate.y-observer.y, candidate.z-observer.z,
        (candidate.vx or 0)-(observer.vx or 0), (candidate.vy or 0)-(observer.vy or 0), (candidate.vz or 0)-(observer.vz or 0)
end

local function radius(observer, candidate)
    return (observer.radius or .46) + (candidate.radius or .30)
end

local function predict(observer, candidate, boldness, sensitivity, visibility)
    -- A host can withdraw a sampled body while retaining its stable id. Reject
    -- it before reading any world coordinates, even with all-direction sensing.
    if visibility == false or withheld(candidate) then return nil end
    local x, y, z, vx, vy, vz = relative(observer, candidate)
    local squaredDistance = x*x+y*y+z*z
    local sight = observer.sight or 14
    local minSpeed = observer.minSpeed or 2.1
    local speedSquared = vx*vx+vy*vy+vz*vz
    local dot = x*vx+y*vy+z*vz
    local sum = radius(observer, candidate)
    if squaredDistance > sight*sight or squaredDistance <= sum*sum
        or speedSquared < max(.05,minSpeed)^2 or dot >= 0 then return nil end

    local timeAtClosest = -dot/speedSquared
    local nearestSquared = max(0, squaredDistance + dot*timeAtClosest)
    local intersects = nearestSquared <= sum*sum
    local gap = sqrt(nearestSquared) - sum
    local horizon = .78 + sensitivity*.52 - boldness*.19
    local margin = .36 + sensitivity*.31
    local time = if intersects then max(0,timeAtClosest-sqrt((sum*sum-nearestSquared)/speedSquared)) else timeAtClosest
    if time > horizon or gap > margin then return nil end

    local distance = sqrt(squaredDistance)
    local nx, ny, nz = x/distance, y/distance, z/distance
    if not observer.omniscient then
        local fx, fy, fz = unit(observer.fx or 0, observer.fy or 0, observer.fz or 0)
        if fx == 0 and fy == 0 and fz == 0 then fz = 1 end
        local facing = nx*fx + ny*fy + nz*fz
        if facing < math.cos(clamp(observer.fov or math.rad(150), .01, 2*math.pi)*.5) then return nil end
    end
    if visibility == nil and observer.visible and not observer.visible(candidate) then return nil end

    local closeness = 1 - time/horizon
    local speedTerm = clamp(sqrt(speedSquared)/12, .15, 1)
    local massTerm = clamp(sqrt(max(.1,candidate.mass or 2))/3, .14, 1)
    local urgency = (.24 + .55*closeness + .15*speedTerm + .12*massTerm) * (.86 + .26*sensitivity)
    if not intersects then urgency *= .70-.26*gap/margin end
    return {
        id = candidate.id, time = time, closestTime = timeAtClosest, distance = distance, separation = gap,
        urgency = clamp(urgency, 0, 1), intersects = intersects, x = nx, y = ny, z = nz,
    }
end

function Emotion.predict(observer, candidate, personality)
    local p = personality or defaults
    return predict(observer, candidate, clamp(p.boldness or defaults.boldness, 0, 1), clamp(p.sensitivity or defaults.sensitivity, 0, 1))
end

local function visibleDistance(observer,target)
    if withheld(target) then return nil end
    local x,y,z=target.x-observer.x,target.y-observer.y,target.z-observer.z
    local d=sqrt(x*x+y*y+z*z)
    if d > (observer.sight or 14) or d<EPSILON then return nil end
    local fx,fy,fz=unit(observer.fx or 0,observer.fy or 0,observer.fz or 0)
    if fx==0 and fy==0 and fz==0 then fz=1 end
    if (fx*x+fy*y+fz*z)/d<math.cos(clamp(observer.fov or math.rad(150),.01,2*math.pi)*.5) then return nil end
    if observer.visible and not observer.visible(target) then return nil end
    return d
end

local function remember(actor,observer,target,salience)
    local focus=actor.focus
    if not focus or focus.id~=target.id then
        focus={id=target.id,since=actor.clock,view={}}
        actor.focus=focus
    end
    focus.x,focus.y,focus.z=target.x,target.y,target.z
    focus.dx,focus.dy,focus.dz=unit(target.x-observer.x,target.y-observer.y,target.z-observer.z)
    focus.last=actor.clock
    focus.visible=true
    focus.kind=target.kind or "object"
    focus.salience=salience
    focus.distress=if focus.kind=="companion" then clamp(target.distress or 0,0,1) else 0
    focus.excitement=if focus.kind=="companion" then clamp(target.excitement or 0,0,1) else 0
end

local function attend(actor,context)
    local observer=context and context.observer
    local targets=context and context.targets
    local previous=actor.focus
    if observer and targets then
        local winner,score,weight=nil,-1,0
        for _,target in targets do
            local distance=visibleDistance(observer,target)
            if distance and target.id~=nil then
                local near=1-clamp(distance/max(.01,observer.sight or 14),0,1)
                local salience=.18+.24*near+.36*clamp(target.interest or .38,0,1)
                if target.kind=="companion" then
                    salience+=actor.traits.empathy*(.10+.51*clamp(target.distress or 0,0,1)+.17*clamp(target.excitement or 0,0,1))
                elseif target.kind=="hazard" then salience+=.24*actor.traits.sensitivity end
                local priority=salience
                if previous and previous.id==target.id then
                    -- A little dwell prevents flicker, then interest can move on.
                    priority+=.23*math.exp(-(actor.clock-previous.since)*.85)-.04
                end
                if priority>score then winner,score,weight=target,priority,clamp(salience,0,1) end
            end
        end
        if winner then remember(actor,observer,winner,weight)
        elseif previous then previous.visible=false end
    end
    local f=actor.focus
    if not f then actor.view.attention=nil return end
    local unseenAge=actor.clock-f.last
    if unseenAge>.20 then f.visible=false end
    if unseenAge>.84 then actor.focus=nil actor.view.attention=nil return end
    -- While occluded, turn toward the last observed point. Never advance the
    -- hidden entity's location, state, speed or emotional expression.
    if observer then f.dx,f.dy,f.dz=unit(f.x-observer.x,f.y-observer.y,f.z-observer.z) end
    local a=f.view
    a.id,a.kind,a.x,a.y,a.z=f.id,f.kind,f.dx,f.dy,f.dz
    a.visible,a.age=f.visible,actor.clock-f.since
    a.weight=f.salience*(1-smoothstep(max(0,unseenAge-.10)/.74))
    a.distress,a.excitement=f.distress,f.excitement
    actor.view.attention=a
end

local function beginGesture(actor,name,amount,seconds,side,manual)
    local slot=actor.slots[name]
    if not slot or amount<=0 then return false end
    if slot.manual and slot.age<slot.duration and not manual then return false end
    local p=actor.traits
    local localTuning=p.behaviours[name]
    local variation=if localTuning and localTuning.variation~=nil then localTuning.variation else p.variation
    local duration=seconds or rhythms[name][2]*p.duration*(if localTuning then localTuning.duration or 1 else 1)
        *(1+variation*(lifeDraw(actor)*.78-.39))
    if duration<=0 then return false end
    -- Finger or paw idles alternate rather than repeating on the same side.
    local nextSide=if name=="fidget" or lifeDraw(actor)<.64 then -slot.side else slot.side
    slot.side=if side and side~=0 then math.sign(side) else nextSide
    slot.manual,slot.age,slot.duration,slot.amount=manual,0,duration,clamp(amount,0,1)
    slot.wait=restTime(actor,name,false)
    local v=actor.view
    v.actionSerial+=1
    v.actionSides[name],v.actionSerials[name]=slot.side,v.actionSerials[name]+1
    return true
end

function Emotion.gesture(actor,name,strength,seconds,side)
    if not actor.embodied then return false end
    return beginGesture(actor,name,strength or 1,seconds,side,true)
end

local function distress(actor,amount)
    local m=actor.view.mood
    m.stress=max(m.stress,amount)
    m.confidence=clamp(m.confidence-.16*amount,0,1)
    actor.alert=max(actor.alert,amount)
    actor.stressUntil=max(actor.stressUntil,actor.clock+(.66+1.32*amount)*actor.traits.duration)
end

local function appraiseEvent(actor,kind,amount)
    local m=actor.view.mood
    if kind=="impact" or kind=="explosion" then
        distress(actor,clamp(.33+.64*amount,0,1))
        beginGesture(actor,"startle",amount,nil,nil,false)
    elseif kind=="near_miss" then
        distress(actor,.28+.46*amount)
        m.relief=max(m.relief,.30+.57*amount)
        beginGesture(actor,"startle",amount*.85,nil,nil,false)
        actor.exhaleAt=actor.clock+.38*actor.traits.duration
    elseif kind=="ally_impact" then
        distress(actor,.21+.54*amount)
        beginGesture(actor,"check",amount,nil,nil,false)
    elseif kind=="land" or kind=="recovery" then
        m.relief=max(m.relief,.24+.67*amount)
        actor.exhaleAt=actor.clock+.22*actor.traits.duration
    elseif kind=="cooperate" or kind=="victory" or kind=="catch" then
        m.excitement=max(m.excitement,.24+.73*amount)
        m.confidence=clamp(m.confidence+.26*amount,0,1)
        beginGesture(actor,"celebrate",amount,nil,nil,false)
    elseif kind=="fail" or kind=="defeat" then
        m.embarrassment=max(m.embarrassment,.24+.68*amount)
        m.confidence=clamp(m.confidence-.20*amount,0,1)
        beginGesture(actor,"tilt",amount,nil,nil,false)
    elseif kind=="surprise" or kind=="launch" then
        m.interest=max(m.interest,.67*amount)
        beginGesture(actor,"startle",amount*.72,nil,nil,false)
    end
end

function Emotion.event(actor, kind, strength, source)
    if source and source.perceived==false then return false end
    local def = events[kind]
    if not def then return false end
    local amount = clamp(strength or .65, 0, 1)
    if amount <= .01 then return false end
    if kind == "impact" then
        actor.loudestImpact, actor.impactId = actor.clock, if source then source.id else nil
        if not actor.track or not actor.impactId or actor.track.id == actor.impactId then actor.track = nil end
        if actor.incoming and (not actor.impactId or actor.incoming.id == actor.impactId) then actor.incoming = nil end
    end

    local p, now = actor.traits, actor.clock
    if social[kind] then amount *= .45+.75*p.empathy end
    local previous = actor.reaction
    local score = def[1]+min(amount,1)*6
    if previous and previous.finish > now then
        local decay = max(0, (now-previous.start)/previous.duration - .50) * 26
        if score < previous.score - decay then return false end
    end
    if (actor.cooldowns[kind] or 0) > now then return false end
    local duration = def[2]*(1.27-.48*p.recovery)*(.84+min(amount,1)*.23)*(if actor.embodied then p.duration else 1)
    actor.cooldowns[kind] = now+def[3]
    actor.serial += 1
    local x, y, z = 0, 0, 0
    if source then x, y, z = unit(source.x or 0, source.y or 0, source.z or 0) end
    actor.reaction = {
        kind = kind, start = now, finish = now+duration, duration = duration, amount = min(amount,1),
        variant = nextVariant(actor), score = score, x = x, y = y, z = z,
    }
    if actor.embodied then appraiseEvent(actor,kind,min(amount,1)) end
    return true
end

function Emotion.notice(actor,observer,target,kind,strength)
    if not visibleDistance(observer,target) then return false end
    local accepted=Emotion.event(actor,kind,strength,{id=target.id,x=target.x-observer.x,
        y=target.y-observer.y,z=target.z-observer.z})
    if accepted and actor.embodied and target.id~=nil then remember(actor,observer,target,1) end
    return accepted
end

function Emotion.override(actor, expression, strength, seconds)
    if not expression then actor.preview = nil return true end
    if not known[expression] then return false end
    actor.preview = {
        expression = expression, amount = clamp(strength or 1, 0, 1),
        finish = if seconds then actor.clock+max(seconds,0) else 1e20,
    }
    return true
end

local function sweepSquared(ax, ay, az, bx, by, bz)
    local dx, dy, dz = bx-ax, by-ay, bz-az
    local span = dx*dx+dy*dy+dz*dz
    local t = if span <= EPSILON then 0 else clamp(-(ax*dx+ay*dy+az*dz)/span,0,1)
    local x, y, z = ax+t*dx, ay+t*dy, az+t*dz
    return x*x+y*y+z*z
end

local function watchPass(actor, observer, candidate, track)
    local x, y, z, vx, vy, vz = relative(observer, candidate)
    local dot = x*vx+y*vy+z*vz
    track.closest = min(track.closest, sweepSquared(track.x,track.y,track.z,x,y,z))
    track.x, track.y, track.z = x, y, z
    if dot < 0 then return end

    local sum = radius(observer,candidate)
    local gap = sqrt(track.closest) - sum
    local impacted = actor.clock-actor.loudestImpact < .18 and (not actor.impactId or actor.impactId == track.id)
    if gap >= -sum*.25 and gap <= .46+actor.traits.sensitivity*.20 and not impacted then
        Emotion.event(actor, "near_miss", clamp(.82-gap*.72,.32,.88), {id=candidate.id,x=x,y=y,z=z})
    end
    actor.track = nil
end

local function scan(actor, observer, candidates)
    local best, bestScore = nil, -1
    local active = actor.track
    local matched = false
    local p = actor.traits
    for _, candidate in candidates do
        local visibility
        if active and candidate.id == active.id then
            matched = true
            visibility = seen(observer,candidate)
            if visibility then
                watchPass(actor, observer, candidate, active)
            else
                actor.track = nil
            end
        end
        local incoming = predict(observer,candidate,p.boldness,p.sensitivity,visibility)
        if incoming then
            local sticky = if active and incoming.id == active.id then .075 else 0
            if incoming.urgency + sticky > bestScore then
                best, bestScore = incoming, incoming.urgency + sticky
            end
        end
    end
    if active and not matched then actor.track = nil end
    if best and best.id ~= nil and (not actor.track or actor.track.id ~= best.id) then
        local elapsed = best.closestTime + .24
        actor.track = {
            id = best.id, closest = best.distance^2, expire = actor.clock+elapsed,
            x = best.x*best.distance, y = best.y*best.distance, z = best.z*best.distance,
        }
    end
    actor.incoming, actor.queryAt = best, actor.clock
end

local function idle(actor)
    if actor.clock < actor.idleAt then return actor.idleChoice end
    local draw = nextVariant(actor)
    local p = actor.traits
    actor.idleAt = actor.clock+1.8+draw*1.9
    if draw < .19 then
        actor.idleChoice = "curious"
    elseif draw < .37 and (p.boldness > .63 or p.temperament == "cocky") then
        actor.idleChoice = if draw < .28 then "smug" else "confident"
    else
        actor.idleChoice = "relaxed"
    end
    return actor.idleChoice
end

local function temporal(actor, reaction)
    local age = actor.clock-reaction.start
    local phase = age/reaction.duration
    local def = events[reaction.kind]
    local p = actor.traits
    local name = def[4]
    if def[6] and phase > .62 then
        name = def[6]
    elseif def[5] and phase > .25 then
        name = def[5]
    end

    if reaction.kind == "impact" then
        if phase > .62 then
            if p.temperament == "grumpy" then name = if reaction.amount > .57 then "angry" else "frustrated" end
            if p.temperament == "cocky" and reaction.variant < .50 then name = "embarrassed" end
        elseif phase > .25 and reaction.amount < .37 then
            name = "confused"
        elseif phase <= .25 and reaction.amount < .45 then
            name = "surprised"
        end
    elseif reaction.kind == "catch" and phase > .25 and p.temperament == "cocky" then
        name = "smug"
    elseif reaction.kind == "fail" and phase > .25 and p.temperament == "grumpy" then
        name = "frustrated"
    end
    local envelope = smoothstep(age/(if flinches[reaction.kind] then .026 else .07)) * smoothstep((reaction.finish-actor.clock)/.20)
    return name, reaction.amount*envelope, phase
end

local function continuous(actor, threat)
    local p = actor.traits
    local effort = max(actor.load,actor.tension)
    if threat then
        local caution = if p.temperament == "wary" then .12 else 0
        local late = clamp(threat.urgency-p.boldness*.28+caution,0,1)
        local brace = if threat.intersects then smoothstep((late-.29)/.55) else smoothstep((late-.40)/.75)
        local name = "attentive"
        if late > .68 and p.temperament ~= "grumpy" then
            name = "frightened"
        elseif late > .40 then
            name = if p.temperament == "grumpy" then "frustrated" else "concerned"
        elseif p.temperament == "cocky" then
            name = "confident"
        end
        return name, min(1, .21+late), brace
    end
    if actor.fall > .28 then
        return if actor.fall > .73 and p.boldness < .66 then "frightened" else "concerned", actor.fall, 0
    end
    if effort > .18 then
        return if actor.fatigue > .63 then "exhausted" else "strained", effort, 0
    end
    if actor.acceleration > .32 then
        return if actor.acceleration > .77 then "surprised" else "attentive", actor.acceleration*.83, 0
    end
    if actor.embodied then
        local m,a=actor.view.mood,actor.view.attention
        if m.stress>.57 then return "frightened",m.stress,0 end
        if m.embarrassment>.43 then return "embarrassed",m.embarrassment,0 end
        if m.relief>.36 and m.stress<.50 then return "relieved",m.relief,0 end
        if m.excitement>.49 then return "excited",m.excitement,0 end
        if m.stress>.34 or (a and a.visible and a.distress>.32) then return "concerned",max(.40,m.stress),0 end
        if a and a.weight>.22 then
            return if a.kind=="companion" or a.kind=="hazard" then "attentive" else "curious",.30+.45*a.weight,0
        end
        if actor.uncertainty>.38 then return "confused",actor.uncertainty*.65,0 end
    end
    if actor.clock < .62 then return "neutral", 0, 0 end
    return idle(actor), .24, 0
end

local function renderSample(actor, dt)
    local view = actor.view
    local threat = if actor.clock-actor.queryAt <= .20 then actor.incoming else nil
    local reaction, preview = actor.reaction, actor.preview
    local target, amount, brace = continuous(actor, threat)
    local flinch, recovery, gx, gy, gz = 0, 0, 0, 0, 0
    local attention=view.attention
    if threat then gx, gy, gz = threat.x, threat.y, threat.z
    elseif actor.embodied and attention then
        gx,gy,gz=attention.x*attention.weight,attention.y*attention.weight,attention.z*attention.weight
    end

    if reaction then
        if reaction.finish <= actor.clock then
            actor.reaction, reaction = nil, nil
        else
            local name, weight, phase = temporal(actor, reaction)
            -- Early anticipation supersedes quiet effort and footfalls but preserves a fresh impact.
            if not threat or reaction.score >= 47 then
                target, amount = name, weight
            end
            if flinches[reaction.kind] then
                flinch = reaction.amount * (1-smoothstep(phase/.34))
                recovery = reaction.amount * smoothstep((phase-.19)/.22) * (1-smoothstep((phase-.60)/.40))
                if phase < .26 then gx, gy, gz = reaction.x, reaction.y, reaction.z end
            end
        end
    end
    if preview then
        if actor.clock >= preview.finish then
            actor.preview = nil
        else
            target, amount = preview.expression, preview.amount
        end
    end

    local gain = actor.intensity * (.57 + .68*actor.traits.expressiveness) * (if actor.embodied then actor.traits.intensity else 1)
    local strength = clamp(amount*gain,0,1)
    local fast = if flinch > .12 or brace > .65 then 22 else 10
    if view.expression ~= target then
        view.from, view.expression, view.blend, view.age = view.expression, target, 0, 0
    end
    view.age += dt
    view.blend = smooth(view.blend,1,dt,fast)
    view.weight = smooth(view.weight,strength,dt,fast)
    local memoryMix,fright,effort,shame,relax,joy=0,0,0,0,0,0
    if actor.embodied and not preview then
        local m=view.mood
        fright=clamp((m.stress-.32)*.42*gain,0,.27)
        effort=clamp(m.fatigue*.19*gain,0,.16)
        shame=clamp(m.embarrassment*.16*gain,0,.13)
        relax=clamp(m.relief*.16*(1-m.stress)*gain,0,.13)
        joy=clamp(m.excitement*.15*(1-m.stress)*gain,0,.13)
        memoryMix=fright+effort+shame+relax+joy
    end
    for _, name in Emotion.expressions do
        local goal = 0
        if name == "neutral" then goal = 1-strength end
        if name == target then goal += strength end
        if memoryMix>0 then
            goal*=1-memoryMix
            if name=="frightened" then goal+=fright elseif name=="strained" then goal+=effort
            elseif name=="embarrassed" then goal+=shame elseif name=="relieved" then goal+=relax
            elseif name=="excited" then goal+=joy end
        end
        view.weights[name] = smooth(view.weights[name],goal,dt,fast)
    end
    view.gazeX = smooth(view.gazeX,gx,dt,16)
    view.gazeY = smooth(view.gazeY,gy,dt,16)
    view.gazeZ = smooth(view.gazeZ,gz,dt,16)
    view.brace = smooth(view.brace,clamp(brace*gain,0,1),dt,19)
    view.flinch = smooth(view.flinch,clamp(flinch*gain,0,1),dt,34)
    view.recovery = smooth(view.recovery,clamp(recovery*gain,0,1),dt,14)
    view.threat = threat
    view.event = if reaction then reaction.kind else nil
    view.serial = actor.serial
    if reaction then view.variant = reaction.variant end

    local blinkAge = actor.clock-actor.blinkAt
    view.blink = if blinkAge >= 0 and blinkAge < .14 then math.sin(blinkAge/.14*math.pi) else 0
    if blinkAge >= .14 then actor.blinkAt = actor.clock+1.65+nextVariant(actor)*3.15 end
    return view
end

local function appraise(actor,dt)
    local v,p=actor.view,actor.traits
    local m,a=v.mood,v.attention
    local threat=if actor.clock-actor.queryAt<=.20 then actor.incoming else nil
    local fear=if threat then threat.urgency*(1.15-.32*p.boldness) else 0
    local socialFear=if a and a.visible then a.weight*a.distress*p.empathy*.86 else 0
    local temperamentStress=if p.temperament=="wary" then .13 elseif p.temperament=="determined" then .07 else .025
    local baseline=temperamentStress+.05*p.sensitivity
    local stress=max(baseline,fear,socialFear,actor.uncertainty*.39,actor.fall*.72)
    if fear>.40 then
        actor.alert=max(actor.alert,fear*.86)
        actor.stressUntil=max(actor.stressUntil,actor.clock+.72*p.duration)
    end
    if actor.clock<actor.stressUntil then stress=max(stress,actor.alert) else actor.alert=0 end
    local rest=(.45+.98*p.recovery)/p.duration
    m.stress=clamp(smooth(m.stress,stress,dt,if stress>m.stress then 3.4 else .55*rest),0,1)
    m.fatigue=smooth(m.fatigue,max(actor.fatigue,actor.moving*.16),dt,if actor.fatigue>m.fatigue then .54 else .21*rest)
    m.interest=smooth(m.interest,clamp((if a then a.weight*.72 else .09)+actor.uncertainty*.23,0,1),dt,1.5)
    local confidence=clamp(.24+.59*p.boldness-m.stress*.27-m.embarrassment*.16+m.relief*.12,0,1)
    m.confidence=smooth(m.confidence,confidence,dt,.32*rest)
    local socialJoy=if a and a.visible then a.excitement*a.weight*p.empathy*.84 else 0
    m.excitement=smooth(m.excitement,socialJoy,dt,if socialJoy>m.excitement then 1.5 else .38*rest)
    m.embarrassment=smooth(m.embarrassment,0,dt,.44*rest)
    m.relief=smooth(m.relief,0,dt,.39*rest)
end

local function gestureWeight(name,actor,quiet)
    local m,a=actor.view.mood,actor.view.attention
    if name=="glance" then return .76+.23*actor.uncertainty end
    if name=="tilt" then return quiet*(.58+.42*m.interest) end
    if name=="listen" then return (.51+.53*actor.uncertainty)*(.42+.58*quiet) end
    if name=="shift" then return quiet*(.74+m.fatigue*.25) end
    if name=="fidget" then return quiet*(.86+.14*m.stress) end
    if name=="inspect" then return if a and a.visible and a.kind=="object" then a.weight*quiet else 0 end
    if name=="check" then return if a and a.visible and a.kind=="companion" then a.weight*(.72+a.distress*.28) else 0 end
    if name=="settle" then return quiet*(.49+.46*m.relief) end
    return 0
end

local function animate(actor,dt,enabled)
    local v,p=actor.view,actor.traits
    local quiet=clamp(1-actor.moving*.95-max(actor.load,actor.tension)*.85-actor.fall,0,1)
    local dominant,side=0,v.actionSide
    if actor.exhaleAt and actor.clock>=actor.exhaleAt then
        if enabled then beginGesture(actor,"exhale",max(.35,v.mood.relief),nil,nil,false) end
        actor.exhaleAt=nil
    end
    for _,name in Emotion.gestures do
        local slot=actor.slots[name]
        local tuning=p.behaviours[name]
        local eligibility=gestureWeight(name,actor,quiet)
        if slot.age>=slot.duration then
            slot.manual=false
            if enabled then
                if rhythms[name][1]>0 and eligibility>0 then
                    slot.wait-=dt*p.frequency*(if tuning then tuning.frequency or 1 else 1)*eligibility
                    if slot.wait<=0 then
                        local variation=if tuning and tuning.variation~=nil then tuning.variation else p.variation
                        local amount=.68+variation*(lifeDraw(actor)*.56-.27)
                        beginGesture(actor,name,amount,nil,nil,false)
                    end
                elseif name=="shiver" and v.mood.stress>.52 and actor.clock>=(actor.shiverAfter or 0) then
                    beginGesture(actor,name,v.mood.stress,nil,nil,false)
                    actor.shiverAfter=actor.clock+slot.duration+.22+p.variation*lifeDraw(actor)*.48
                end
            end
        end
        local goal,phase=0,0
        if slot.age<slot.duration then
            slot.age=min(slot.duration,slot.age+dt)
            phase=slot.age/slot.duration
            local attack=if name=="startle" then .075 elseif name=="glance" then .16 else .26
            local release=if tuning and tuning.recovery~=nil then .54-.43*tuning.recovery else .32
            local envelope=smoothstep(phase/attack)*smoothstep((1-phase)/release)
            local available=if slot.manual then 1 elseif not enabled then 0
                elseif rhythms[name][1]==0 then 1 else eligibility
            goal=clamp(slot.amount*envelope*available*actor.intensity*p.intensity*(if tuning then tuning.intensity or 1 else 1)
                *(.61+.62*p.expressiveness),0,1)
        end
        v.actions[name]=smooth(v.actions[name],goal,dt,if name=="startle" then 35 else 18)
        v.actionPhases[name]=phase
        if v.actions[name]>dominant then dominant,side=v.actions[name],slot.side end
    end
    v.actionSide=side
end

function Emotion.step(actor, dt, context)
    assert(dt >= 0 and dt < math.huge, "expected a finite, non-negative emotion time step")
    local embodied=not context or context.embodied~=false
    if actor.embodied and not embodied then
        actor.focus,actor.view.attention,actor.exhaleAt=nil,nil,nil
        for _,name in Emotion.gestures do
            actor.view.actions[name],actor.view.actionPhases[name]=0,0
            actor.slots[name].age=actor.slots[name].duration
        end
    end
    actor.embodied=embodied
    actor.clock += dt
    if actor.track and actor.clock >= actor.track.expire then actor.track = nil end
    if context and context.observer and context.candidates then scan(actor,context.observer,context.candidates) end
    local load, tension, fall, acceleration, intensity = 0, 0, 0, 0, 1
    if context then
        load, tension, fall = context.load or 0,context.tension or 0,context.fall or 0
        acceleration, intensity = context.acceleration or 0,context.intensity or 1
    end
    actor.load = smooth(actor.load,clamp(load,0,1),dt,8)
    actor.tension = smooth(actor.tension,clamp(tension,0,1),dt,10)
    actor.fall = smooth(actor.fall,clamp(fall,0,1),dt,9)
    actor.acceleration = smooth(actor.acceleration,clamp(acceleration,0,1),dt,12)
    actor.intensity = smooth(actor.intensity,clamp(intensity,0,2),dt,14)
    local fatigue = smoothstep((max(actor.load,actor.tension)-.36)/.59)
    actor.fatigue = smooth(actor.fatigue,fatigue,dt,if fatigue > actor.fatigue then .54 else .72)
    if embodied then
        actor.moving=smooth(actor.moving,clamp(if context then context.moving or 0 else 0,0,1),dt,9)
        actor.uncertainty=smooth(actor.uncertainty,clamp(if context then context.uncertainty or 0 else 0,0,1),dt,7)
        attend(actor,context)
        appraise(actor,dt)
        animate(actor,dt,not context or context.activity~=false)
    end
    return renderSample(actor,dt)
end

function Emotion.sample(actor)
    return actor.view
end

export type EmotionActor = typeof(Emotion.new())
export type EmotionSnapshot = {version: number, actor: EmotionActor}

local function copyTree(value)
    if type(value)~="table" then return value end
    local target={}
    for k,v in value do target[k]=copyTree(v) end
    return target
end

function Emotion.snapshot(actor)
    return {version=1,actor=copyTree(actor)}
end

function Emotion.restore(saved)
    assert(saved.version==1 and type(saved.actor)=="table" and saved.actor.slots and saved.actor.view and saved.actor.traits,
        "expected a character-emotion@0.2 snapshot")
    local actor=copyTree(saved.actor)
    if actor.focus then actor.focus.view=actor.view.attention or actor.focus.view end
    return actor
end

return table.freeze(Emotion)
