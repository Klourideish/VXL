local Effects = {}
local floor, min, max, clamp = math.floor, math.min, math.max, math.clamp
local INF = math.huge
local policies = {add = true, multiply = true, replace = true, refresh = true}

local function integer(value, default, low, high)
    if value == nil then return default end
    assert(type(value) == "number" and value >= low and value <= high and value == floor(value), "Expected bounded integer")
    return value
end

local function finite(value)
    assert(type(value) == "number" and math.abs(value) < INF, "Expected a finite number")
    return value
end

local function view(row)
    return {id = row.id, target = row.target, source = row.source, stacks = row.stacks,
        power = row.power, charges = row.charges, expires = if row.expires < INF then row.expires else nil,
        serial = row.serial}
end

local function precedes(a, b)
    if a.priority == b.priority then return a.serial < b.serial end
    return a.priority > b.priority
end

local function active(engine, target)
    local rows = {}
    if target ~= nil then
        for _, row in engine.targets[target] or {} do rows[#rows + 1] = row end
    else
        for _, bucket in engine.targets do
            for _, row in bucket do rows[#rows + 1] = row end
        end
    end
    table.sort(rows, precedes)
    return rows
end

local function current(engine, row)
    local bucket = engine.targets[row.target]
    return bucket and bucket[row.id] == row
end

function Effects.new(definitions, options)
    options = options or {}
    local registry = {}
    for id, original in definitions do
        assert(type(id) == "string" and id ~= "", "Effects need named IDs")
        local def = table.clone(original)
        def.stacking = def.stacking or "refresh"
        assert(policies[def.stacking], "Unknown stacking policy " .. def.stacking)
        def.duration = integer(def.duration, INF, 1, 10^8)
        def.period = integer(def.period, INF, 1, 10^8)
        def.cap = integer(def.cap, if def.stacking == "add" or def.stacking == "multiply" then 8 else 1, 1, 128)
        def.charges = integer(def.charges, nil, 1, 128)
        def.priority = finite(def.priority or 0)
        def.power = finite(def.power or 1)
        assert(def.power >= 0 and def.power <= 10^4, "Effect power outside range")
        def.triggers = table.clone(def.triggers or {})
        for name, trigger in def.triggers do
            local record = if type(trigger) == "function" then {act = trigger} else table.clone(trigger)
            assert(type(record.act) == "function" and (not record.when or type(record.when) == "function"), "Invalid trigger " .. name)
            record.consume = integer(record.consume, 0, 0, 128)
            def.triggers[name] = table.freeze(record)
        end
        def.modifiers = table.clone(def.modifiers or {})
        for key, modifier in def.modifiers do def.modifiers[key] = table.freeze(table.clone(modifier)) end
        table.freeze(def.modifiers)
        table.freeze(def.triggers)
        registry[id] = table.freeze(def)
    end
    return {defs = table.freeze(registry), targets = {}, clock = 0, serial = 0, count = 0,
        maxEffects = integer(options.maxEffects, 128, 1, 256), budget = integer(options.budget, 64, 1, 512),
        maxDepth = integer(options.maxDepth, 6, 1, 16), resistance = options.resistance}
end

local function apply(engine, target, id, options)
    local def = engine.defs[id]
    if not def then return nil, "unknown-effect" end
    assert(type(target) == "string" or (type(target) == "number" and math.abs(target) < INF), "Invalid effect target")
    options = options or {}
    if def.when and not def.when(target, options) then return nil, "condition" end
    local resistance = options.resistance
    if resistance == nil and engine.resistance then resistance = engine.resistance(target, id, options) end
    local fidelity = 1 - clamp(finite(resistance or 0), 0, 1)
    if fidelity == 0 then return nil, "resisted" end
    local power = clamp(finite(options.power or def.power) * fidelity, 0, 10^4)
    local duration = integer(options.duration, def.duration, 1, 10^8)
    local charges = integer(options.charges, def.charges, 1, 128)
    local stacks = min(def.cap, integer(options.stacks, 1, 1, 128))
    local bucket = engine.targets[target]
    local row = bucket and bucket[id]
    if row then
        if def.stacking == "add" or def.stacking == "multiply" then
            row.stacks = min(def.cap, row.stacks + stacks)
            row.power = max(row.power, power)
            if charges then row.charges = min(128, (row.charges or 0) + charges) end
        elseif def.stacking == "replace" then
            row.stacks, row.power, row.charges, row.source = stacks, power, charges, options.source
            row.next = engine.clock + def.period
        else
            row.power = max(row.power, power)
            if charges then row.charges = max(row.charges or 0, charges) end
        end
        row.expires = engine.clock + duration
    else
        if engine.count >= engine.maxEffects then return nil, "active-limit" end
        engine.serial += 1
        engine.count += 1
        if not bucket then bucket = {}; engine.targets[target] = bucket end
        row = {id = id, target = target, source = options.source, priority = def.priority, serial = engine.serial,
            stacks = stacks, power = power, charges = charges, expires = engine.clock + duration,
            next = engine.clock + def.period, def = def}
        bucket[id] = row
    end
    return row
end

local function remove(engine, row)
    if not row or not current(engine, row) then return false end
    local bucket = engine.targets[row.target]
    bucket[row.id] = nil
    if next(bucket) == nil then engine.targets[row.target] = nil end
    engine.count -= 1
    return true
end

local function locate(engine, target, id)
    local bucket = engine.targets[target]
    return bucket and bucket[id]
end

local function enqueue(run, engine, job)
    if job.depth > engine.maxDepth or run.tail >= engine.budget then
        run.dropped += 1
        return false
    end
    run.tail += 1
    run.queue[run.tail] = job
    return true
end

local function invoke(engine, run, row, name, payload, depth)
    local rule = row.def.triggers[name]
    if not rule or (row.charges and row.charges < rule.consume) then return end
    if run.handled >= engine.budget then run.dropped += 1; return end
    local onStack = true
    local function queue(job)
        if not onStack then return false end
        job.depth = depth + 1
        return enqueue(run, engine, job)
    end
    local ctx = {
        tick = engine.clock, event = name, payload = payload, effect = view(row),
        emit = function(target, kind, data) return queue({kind = "event", target = target, name = kind, payload = data or {}}) end,
        apply = function(target, id, options) return queue({kind = "apply", target = target, id = id, options = options}) end,
        remove = function(target, id, reason) return queue({kind = "remove", target = target, id = id, reason = reason}) end,
    }
    run.handled += 1
    if not rule.when or rule.when(ctx) then
        if row.charges and rule.consume > 0 then row.charges -= rule.consume end
        rule.act(ctx)
        if row.charges == 0 and not row.def.retainWhenSpent then remove(engine, row) end
    end
    onStack = false
end

local function drain(engine, run)
    while run.head <= run.tail and run.handled < engine.budget do
        local job = run.queue[run.head]
        run.head += 1
        run.handled += 1
        if job.kind == "event" then
            for _, row in active(engine, job.target) do
                if current(engine, row) then invoke(engine, run, row, job.name, job.payload, job.depth) end
            end
        elseif job.kind == "apply" then
            local row = apply(engine, job.target, job.id, job.options)
            if row then invoke(engine, run, row, "apply", {}, job.depth) end
        else
            local row = locate(engine, job.target, job.id)
            if remove(engine, row) then invoke(engine, run, row, "remove", {reason = job.reason or "removed"}, job.depth) end
        end
    end
    if run.head <= run.tail then
        run.dropped += run.tail - run.head + 1
        run.head = run.tail + 1
    end
end

local function transaction(engine, handler)
    assert(not engine.running, "Use the effect context queue inside a trigger")
    engine.running = true
    local run = {queue = {}, tail = 0, head = 1, handled = 0, dropped = 0}
    local ok, result, reason = pcall(handler, run)
    engine.running = nil
    if not ok then error(result, 2) end
    return result, reason, {handled = run.handled, dropped = run.dropped, tick = engine.clock}
end

function Effects.apply(engine, target, id, options)
    return transaction(engine, function(run)
        local row, reason = apply(engine, target, id, options)
        if row then
            invoke(engine, run, row, "apply", {}, 0)
            drain(engine, run)
        end
        return row and view(row), reason
    end)
end

function Effects.remove(engine, target, id, reason)
    return transaction(engine, function(run)
        local row = locate(engine, target, id)
        if not remove(engine, row) then return false end
        invoke(engine, run, row, "remove", {reason = reason or "removed"}, 0)
        drain(engine, run)
        return true
    end)
end

function Effects.event(engine, target, name, payload)
    assert(type(name) == "string" and name ~= "tick" and name ~= "expire" and name ~= "apply" and name ~= "remove",
        "Supply a game event name")
    local _, _, report = transaction(engine, function(run)
        enqueue(run, engine, {kind = "event", target = target, name = name, payload = payload or {}, depth = 0})
        drain(engine, run)
    end)
    return report
end

function Effects.step(engine, ticks)
    ticks = integer(ticks, 1, 0, 10^8)
    if ticks == 0 or engine.count == 0 then
        assert(not engine.running, "Advance time outside effect triggers")
        engine.clock += ticks
        return {handled = 0, dropped = 0, tick = engine.clock}
    end
    local _, _, report = transaction(engine, function(run)
        local finish = engine.clock + ticks
        while engine.clock < finish and run.handled < engine.budget do
            local due = INF
            local ordered = active(engine)
            for _, row in ordered do due = min(due, row.expires, row.next) end
            if due > finish then break end
            engine.clock = due
            run.handled += 1
            for _, row in ordered do
                if row.expires <= due and remove(engine, row) then
                    invoke(engine, run, row, "expire", {}, 0)
                elseif row.next <= due and current(engine, row) then
                    row.next += row.def.period
                    invoke(engine, run, row, "tick", {}, 0)
                end
            end
            drain(engine, run)
        end
        engine.clock = finish
        for _, row in active(engine) do
            if row.expires <= finish then
                remove(engine, row)
                run.dropped += 1
            elseif row.next <= finish then
                local skipped = floor((finish - row.next) / row.def.period) + 1
                row.next += skipped * row.def.period
                run.dropped += skipped
            end
        end
    end)
    return report
end

function Effects.list(engine, target)
    local result = {}
    for _, row in active(engine, target) do result[#result + 1] = view(row) end
    return result
end

function Effects.stat(engine, target, key, base, context)
    local add, mult, low, high, chosen = 0, 1, -INF, INF, nil
    for _, row in active(engine, target) do
        local mod = row.def.modifiers[key]
        if mod and (not mod.when or mod.when(view(row), context)) then
            local power = row.power
            local stack = row.stacks
            add += finite(mod.add or 0) * power * stack
            local factor = max(0, 1 + (finite(mod.multiply or 1) - 1) * power)
            mult *= if row.def.stacking == "multiply" then factor ^ stack else max(0, 1 + (factor - 1) * stack)
            if chosen == nil and mod.replace ~= nil then chosen = finite(mod.replace) end
            local nextLow, nextHigh = max(low, mod.min or -INF), min(high, mod.max or INF)
            if nextLow <= nextHigh then low, high = nextLow, nextHigh end
        end
    end
    return clamp(finite(((chosen or finite(base)) + add) * mult), low, high)
end

return Effects
