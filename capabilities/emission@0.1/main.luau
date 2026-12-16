--!strict

local TAU = math.pi * 2
export type Particle = {x: number, y: number, vx: number, vy: number, life: number, duration: number}
export type Burst = {speed: number, life: number, limit: number?, speed_floor: number?, life_floor: number?}

local function fan(center: number, count: number, spacing: number, spawn: (number, number) -> ())
    local middle = (count - 1) / 2
    for index = 0, count - 1 do
        spawn(center + (index - middle) * spacing, index)
    end
end

local function ring(phase: number, count: number, spawn: (number, number) -> ())
    for index = 0, count - 1 do
        spawn(phase + index * TAU / count, index)
    end
end

local function due<T>(events: {T}, cursor: number, elapsed: number, time: (T) -> number,
    spawn: (T) -> (), limit: number?): number
    local remaining = limit or #events
    while cursor <= #events and remaining > 0 do
        local event = events[cursor]
        if elapsed < time(event) then break end
        spawn(event)
        cursor += 1
        remaining -= 1
    end
    return cursor
end

local function burst(particles: {any}, x: number, y: number, count: number, style: Burst,
    random: () -> number, styleParticle: ((Particle) -> any)?): number
    local speedFloor, lifeFloor = style.speed_floor or 1, style.life_floor or 1
    local available = math.max(0, math.min(count, (style.limit or math.huge) - #particles))
    for _ = 1, available do
        local angle = random() * TAU
        local speed = style.speed * (speedFloor + random() * (1 - speedFloor))
        local life = style.life * (lifeFloor + random() * (1 - lifeFloor))
        local particle = {
            x = x, y = y, vx = math.cos(angle) * speed, vy = math.sin(angle) * speed,
            life = life, duration = life,
        }
        particles[#particles + 1] = if styleParticle then styleParticle(particle) else particle
    end
    return available
end

local function advance(particles: {Particle}, dt: number, retention: number?)
    local keepSpeed = retention or 1
    for i = #particles, 1, -1 do
        local p = particles[i]
        p.life -= dt
        if p.life <= 0 then
            particles[i] = particles[#particles]
            particles[#particles] = nil
        else
            p.x, p.y = p.x + p.vx * dt, p.y + p.vy * dt
            p.vx, p.vy = p.vx * keepSpeed, p.vy * keepSpeed
        end
    end
end

return table.freeze({fan = fan, ring = ring, due = due, burst = burst, advance = advance})
