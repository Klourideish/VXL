local Compositor = {}
Compositor.__index = Compositor

local EIGHT = 8
local DOCK_ORDER = {4, 5, 3, 6, 2, 7, 1, 8}
local PIP_AREA = {1/12, 1/6, 1/3, 1/3, 1/2, 1/2, 1/2}
local GUTTER = .045

local function rect(x, y, width, height)
    return {x=x, y=y, width=width, height=height}
end

local function move(a, b, t)
    return a + (b - a) * t
end

local function rotate(a, b, t)
    return a + ((b - a + math.pi) % (2 * math.pi) - math.pi) * t
end

local function contains(ids, id)
    return table.find(ids, id) ~= nil
end

local function overlap(a, b)
    local count = 0
    for _, id in a do
        if contains(b, id) then count += 1 end
    end
    return count
end

local function combine(a, b)
    local members = table.clone(a)
    for _, id in b do table.insert(members, id) end
    table.sort(members)
    return members
end

local function basis(angles)
    local yaw, pitch, roll = angles.yaw or 0, angles.pitch or 0, angles.roll or 0
    local sy, cy = math.sin(yaw), math.cos(yaw)
    local sp, cp = math.sin(pitch), math.cos(pitch)
    local sr, cr = math.sin(roll), math.cos(roll)
    return {cy*cr - sy*sp*sr, cp*sr, -sy*cr - cy*sp*sr},
        {-cy*sr - sy*sp*cr, cp*cr, sy*sr - cy*sp*cr},
        {sy*cp, sp, cy*cp}
end

local function axis(point, vector)
    return point.x * vector[1] + point.y * vector[2] + (point.z or 0) * vector[3]
end

local function extent(point, vector)
    local radius = point.radius or .38
    return math.abs(vector[1]) * (point.half_width or radius)
        + math.abs(vector[2]) * ((point.height or 1.32) * .5)
        + math.abs(vector[3]) * (point.half_depth or radius)
end

local function makeCamera(pose, settings)
    local right, up, forward = basis(pose)
    local distance = if pose.perspective > .008 then pose.span / pose.perspective else settings.eye_distance
    local camera = {
        eye = {
            pose.cx - forward[1] * distance,
            pose.cy - forward[2] * distance,
            pose.cz - forward[3] * distance,
        },
        right = right,
        up = up,
        forward = forward,
        near = math.max(.025, distance - settings.depth_range),
        far = distance + settings.depth_range,
        shift_x = pose.shift_x,
        shift_y = pose.shift_y,
        screen_space = true,
    }
    if pose.perspective > .008 then
        camera.focal = pose.height / pose.perspective
    else
        camera.orthographic = pose.span
    end
    return camera
end

local function poseAt(bounds, safe, angles, x, y, z, span, perspective, blend)
    return {
        x = bounds.x, y = bounds.y, width = bounds.width, height = bounds.height,
        cx = x, cy = y, cz = z, span = span, perspective = perspective, blend = blend,
        yaw = angles.yaw or 0, pitch = angles.pitch or 0, roll = angles.roll or 0,
        shift_x = safe.x - bounds.x + (safe.width - bounds.width) * .5,
        shift_y = safe.y - bounds.y + (safe.height - bounds.height) * .5,
    }
end

local function track(from, to, t)
    return {
        x = move(from.x, to.x, t), y = move(from.y, to.y, t),
        width = move(from.width, to.width, t), height = move(from.height, to.height, t),
        cx = move(from.cx, to.cx, t), cy = move(from.cy, to.cy, t), cz = move(from.cz, to.cz, t),
        yaw = rotate(from.yaw, to.yaw, t), pitch = rotate(from.pitch, to.pitch, t),
        roll = rotate(from.roll, to.roll, t), span = move(from.span, to.span, t),
        perspective = move(from.perspective, to.perspective, t), blend = move(from.blend, to.blend, t),
        shift_x = move(from.shift_x, to.shift_x, t), shift_y = move(from.shift_y, to.shift_y, t),
    }
end

local function newTrack(pose)
    return {current=pose, previous=pose}
end

local function advance(card, pose, response)
    card.previous = card.current
    card.current = track(card.current, pose, response)
end

local function tiles(play, count)
    if count == 0 then return play, {} end
    local width, height = play.width, play.height
    local safe = if count == 1 then rect(0, 0, width * .75, height)
        elseif count == 2 then rect(0, 0, width, height * (2/3))
        else rect(0, 0, width * .5, height)
    local rows = if count <= 2 then {count}
        elseif count == 3 then {2, 1}
        elseif count == 4 then {2, 2}
        elseif count == 5 then {2, 2, 1}
        elseif count == 6 then {2, 2, 2}
        else {2, 2, 3}
    local result = {}
    local rowHeight = height / 3
    for row, columns in rows do
        local blockWidth = if count == 1 then width * .25 else width * .5
        local tileWidth = blockWidth / columns
        local pad = math.min(tileWidth, rowHeight) * GUTTER
        for column = columns, 1, -1 do
            table.insert(result, rect(
                width - blockWidth + (column - 1) * tileWidth + pad,
                height - row * rowHeight + pad, tileWidth - 2 * pad, rowHeight - 2 * pad))
        end
    end
    return safe, result
end

local function dockRect(self, id)
    local strip = self.height - self.play.height
    local width = self.width / EIGHT
    local inset = math.min(strip * .075, width * .25)
    local body = math.min(width - 2 * inset, strip * 2.4)
    return rect((self.settings.dock_order[id] - .5) * width - body * .5,
        self.play.height + inset, body, strip - 2 * inset)
end

local function dockPose(self, subject)
    local bounds = dockRect(self, subject.id)
    return poseAt(bounds, bounds, {yaw=subject.face_yaw, pitch=subject.face_pitch}, subject.face_x or subject.x,
        subject.face_y or subject.y + (subject.height or 1.32) * .17, subject.face_z or subject.z or 0,
        subject.face_span or self.settings.dock_height, 0, 0)
end

local function projection(box, u, v, depth, span, perspective)
    local nearScale = math.max(.001, span + (box.depth - depth - box.d) * perspective)
    local farScale = math.max(.001, span + (box.depth - depth + box.d) * perspective)
    return (box.u-u) / nearScale, (box.v-v) / nearScale,
        box.w / nearScale, box.h / nearScale, 2 * box.h / farScale
end

local function blocks(a, b, limit)
    local sharedX = math.min(a.x + a.w, b.x + b.w) - math.max(a.x - a.w, b.x - b.w)
    local sharedY = math.min(a.y + a.h, b.y + b.h) - math.max(a.y - a.h, b.y - b.h)
    return sharedX > 0 and sharedY > 0 and sharedX * sharedY
        > 4 * math.min(a.w * a.h, b.w * b.h) * limit
end

local function fit(self, members, role, bounds, safe, check, relaxed)
    local settings = self.settings
    local subjects = table.create(#members)
    for index, id in members do subjects[index] = self.subjects[id] end
    local angles = if settings.orient then settings.orient(subjects, role) or settings else settings
    local basisRight, basisUp, forward = basis(angles)
    local boxes = table.create(#members)
    local u0, v0, d0 = math.huge, math.huge, math.huge
    local u1, v1, d1 = -math.huge, -math.huge, -math.huge
    for index, subject in subjects do
        local u, v, d = axis(subject, basisRight), axis(subject, basisUp), axis(subject, forward)
        local w, h, r = extent(subject, basisRight), extent(subject, basisUp), extent(subject, forward)
        boxes[index] = {u=u, v=v, depth=d, w=w, h=h, d=r}
        u0, v0, d0 = math.min(u0,u-w), math.min(v0,v-h), math.min(d0,d-r)
        u1, v1, d1 = math.max(u1,u+w), math.max(v1,v+h), math.max(d1,d+r)
    end
    local u, v, depth = (u0 + u1) * .5, (v0 + v1) * .5, (d0 + d1) * .5
    local perspective = math.max(0, angles.perspective or 0)
    if perspective <= .008 then perspective = 0 end
    local span = if role == "main" then settings.gameplay_height else settings.secondary_height
    for _, box in boxes do
        local width = (math.abs(box.u - u) + box.w) * 2 * bounds.height / (safe.width * .88)
        local height = (math.abs(box.v - v) + box.h) * 2 * bounds.height / (safe.height * .78)
        local near = box.depth - depth - box.d
        span = math.max(span, math.max(width, height) - near * perspective, (.15 - near) * perspective)
    end
    local x = u * basisRight[1] + v * basisUp[1] + depth * forward[1]
    local y = u * basisRight[2] + v * basisUp[2] + depth * forward[2]
    local z = u * basisRight[3] + v * basisUp[3] + depth * forward[3]
    local pose = poseAt(bounds, safe, angles, x, y, z, span, perspective, 1)
    if not check or #members == 1 then return pose end
    local size = if role == "main" then settings.min_main_size else settings.min_secondary_size
    local hysteresis = if relaxed then 1 - settings.hysteresis else 1
    local eyeDistance = if perspective > 0 then span / perspective else settings.eye_distance
    local nearLimit = math.max(.025, eyeDistance - settings.depth_range)
    local farLimit = eyeDistance + settings.depth_range
    local camera = if settings.visible then makeCamera(pose, settings) else nil
    local projected = table.create(#boxes)
    for index, box in boxes do
        local subjectDepth = box.depth - depth + eyeDistance
        if subjectDepth - box.d < nearLimit or subjectDepth + box.d > farLimit then return nil end
        local px, py, pw, ph, projectedHeight = projection(box, u, v, depth, span, perspective)
        if projectedHeight * bounds.height < self.play.height * size * hysteresis then return nil end
        if settings.visible and not settings.visible(subjects[index], camera, bounds, role) then return nil end
        local item = {x=px, y=py, w=pw, h=ph}
        for prior, other in projected do
            local zDistance = math.abs(box.depth - boxes[prior].depth)
            if zDistance > settings.occlusion_depth / hysteresis
                and blocks(item, other, settings.occlusion_overlap / hysteresis) then return nil end
        end
        projected[index] = item
    end
    return pose
end

local function wasTogether(self, members)
    local key = self.groupById[members[1]]
    if not key then return false end
    for index = 2, #members do
        if self.groupById[members[index]] ~= key then return false end
    end
    return true
end

local function cluster(self, ids, role, bounds, safe)
    local groups = table.create(#ids)
    for index, id in ids do groups[index] = {id} end
    while #groups > 1 do
        local bestA, bestB, best, score
        for a = 1, #groups - 1 do
            for b = a + 1, #groups do
                local members = combine(groups[a], groups[b])
                local relaxed = wasTogether(self, members)
                local pose = fit(self, members, role, bounds, safe, true, relaxed)
                if pose then
                    local cost = pose.span - (if relaxed then .18 else 0)
                    if not best or cost < score then
                        bestA, bestB, best, score = a, b, members, cost
                    end
                end
            end
        end
        if not best then break end
        groups[bestA] = best
        table.remove(groups, bestB)
    end
    return groups
end

local function primaryRank(self, members)
    if not self.primary then return #members * 100 - members[1] * .001 end
    return #members * 100 + (if contains(members, self.primary.id) then 20 else 0)
        + overlap(members, self.primary.members) - members[1] * .001
end

local function chooseGroups(self)
    local play = self.play
    if fit(self, self.ids, "main", play, play, true, wasTogether(self, self.ids)) then
        return self.ids, {}
    end
    local safe, slots = tiles(play, math.max(1, #self.secondaries))
    local primary, rank
    for _, members in cluster(self, self.ids, "main", play, safe) do
        local candidateRank = primaryRank(self, members)
        if not primary or candidateRank > rank then primary, rank = members, candidateRank end
    end
    local remaining = {}
    for _, id in self.ids do
        if not contains(primary, id) then table.insert(remaining, id) end
    end
    local tile = slots[1]
    local groups = cluster(self, remaining, "secondary", tile, tile)
    local actualSafe = tiles(play, #groups)
    if #primary > 1 and not fit(self, primary, "main", play, actualSafe, true, wasTogether(self, primary)) then
        primary = nil
        for _, members in cluster(self, self.ids, "main", play, actualSafe) do
            local candidateRank = primaryRank(self, members)
            if not primary or candidateRank > rank then primary, rank = members, candidateRank end
        end
        table.clear(remaining)
        for _, id in self.ids do
            if not contains(primary, id) then table.insert(remaining, id) end
        end
        groups = cluster(self, remaining, "secondary", tile, tile)
    end
    return primary, groups
end

local function match(previous, members, wanted)
    local chosen, best = nil, 0
    for _, group in previous do
        if not wanted[group.id] and contains(members, group.id) then
            local score = overlap(members, group.members)
            if score > best then chosen, best = group, score end
        end
    end
    return chosen
end

local function signature(primary, secondaries)
    local keys = {}
    for _, group in secondaries do table.insert(keys, table.concat(group, ",")) end
    table.sort(keys)
    return table.concat(primary, ",") .. "|" .. table.concat(keys, "/")
end

local function topology(self, members, groups)
    local priorMain, priorSecondary = self.primary, self.secondaries
    local previous = table.clone(priorSecondary)
    if priorMain then table.insert(previous, 1, priorMain) end
    local primaryMatch = if priorMain and contains(members, priorMain.id) then priorMain
        else match(priorSecondary, members, {})
    local primary = {id=if primaryMatch then primaryMatch.id else members[1], members=members}

    if priorMain and primary.id ~= priorMain.id and primaryMatch and self.main then
        local old = self.main.current
        self.cover = {pose=old, group=priorMain, remaining=self.settings.handoff_time}
        self.main = newTrack(self.cards[primary.id].current)
        if self.subjects[priorMain.id] and not contains(members, priorMain.id) then
            self.cards[priorMain.id] = newTrack(old)
        end
    end

    local secondaries, used = {}, {[primary.id]=true}
    for _, group in groups do
        local chosen = match(previous, group, used)
        local leader = if chosen then chosen.id else group[1]
        used[leader] = true
        table.insert(secondaries, {
            id = leader, members = group,
            order = if chosen then chosen.order or EIGHT + 1 else EIGHT + 2,
        })
    end
    table.sort(secondaries, function(a, b)
        return a.order < b.order or (a.order == b.order and a.id < b.id)
    end)
    table.clear(self.groupById)
    table.clear(self.secondaryById)
    for _, id in primary.members do self.groupById[id] = primary.id end
    for order, group in secondaries do
        group.order = order
        self.secondaryById[group.id] = group
        for _, id in group.members do self.groupById[id] = group.id end
    end
    self.primary, self.secondaries = primary, secondaries
    self.topology = signature(members, groups)
end

function Compositor:update(dt, width, height, subjects)
    assert(width > 0 and height > 0, "camera canvas must have positive dimensions")
    assert(#subjects <= EIGHT, "camera compositor supports up to eight subjects")
    local resized = width ~= self.width or height ~= self.height
    self.width, self.height = width, height
    self.play = rect(0, 0, width, height * (1 - self.settings.strip))
    local subjectsById, ids = {}, table.create(#subjects)
    for _, subject in subjects do
        local id = subject.id
        assert(id >= 1 and id <= EIGHT and id % 1 == 0 and not subjectsById[id],
            "camera subject needs a unique integer id from 1 to 8")
        subjectsById[id] = subject
        table.insert(ids, id)
    end
    table.sort(ids)
    local idKey = table.concat(ids, ",")
    local changed = idKey ~= self.idKey
    self.ids, self.subjects, self.idKey = ids, subjectsById, idKey
    if #ids == 0 then
        self.primary, self.main, self.cover, self.topology = nil, nil, nil, nil
        table.clear(self.cards)
        table.clear(self.secondaries)
        table.clear(self.secondaryById)
        table.clear(self.groupById)
        self.pending, self.pendingTime = nil, 0
        return
    end
    for id, card in self.cards do
        if not subjectsById[id] then self.cards[id] = nil end
    end
    for _, id in ids do
        if not self.cards[id] then self.cards[id] = newTrack(dockPose(self, subjectsById[id])) end
    end
    if resized then
        self.cover, self.main = nil, nil
        self.primary, self.secondaries = nil, {}
        table.clear(self.secondaryById)
        table.clear(self.groupById)
    end
    self.clock += dt
    if changed or resized or self.clock >= self.settings.classify_interval then
        local primary, secondaries = chooseGroups(self)
        local key = signature(primary, secondaries)
        if key == self.topology and not changed and not resized then
            self.pending, self.pendingTime = nil, 0
        else
            if self.pending == key then
                self.pendingTime += self.clock
            else
                self.pending, self.pendingTime = key, 0
            end
            local handoff = self.primary and not contains(primary, self.primary.id) and #secondaries > 0
            local delay = if handoff then self.settings.swap_delay else self.settings.group_delay
            if changed or resized or not self.primary or self.pendingTime >= delay then
                topology(self, primary, secondaries)
                self.pending, self.pendingTime = nil, 0
            end
        end
        self.clock = 0
    end
    local safe, slots = tiles(self.play, #self.secondaries)
    local mainPose = fit(self, self.primary.members, "main", self.play, safe, false, false)
    local response = 1 - math.exp(-dt * self.settings.response)
    if self.main then advance(self.main, mainPose, response)
    else self.main = newTrack(mainPose) end
    if self.cover then
        self.cover.remaining -= dt
        if self.cover.remaining <= 0 then
            self.cover = nil
            self.main.current.x, self.main.current.y = mainPose.x, mainPose.y
            self.main.current.width, self.main.current.height = mainPose.width, mainPose.height
        end
    end
    for _, id in ids do
        local group = self.secondaryById[id]
        local target
        if group then
            local slot = slots[group.order]
            target = fit(self, group.members, "secondary", slot, slot, false, false)
        else
            target = dockPose(self, subjectsById[id])
        end
        if resized then self.cards[id] = newTrack(target)
        else advance(self.cards[id], target, response) end
    end
end

local function renderView(self, role, group, pose)
    local subject = self.subjects[group.id]
    local tint = if subject then subject.tint else nil
    local x, y = math.max(0, pose.x), math.max(0, pose.y)
    local width, height = math.min(pose.width, self.width - x), math.min(pose.height, self.height - y)
    local view = rect(x, y, width, height)
    view.clip = rect(x, y, width, height)
    view.id, view.members, view.role = group.id, group.members, role
    view.tint, view.blend = tint, pose.blend
    view.camera = makeCamera(pose, self.settings)
    return view
end

function Compositor:views(alpha)
    if not self.main then return {} end
    local amount = math.clamp(alpha or 1, 0, 1)
    local result = {}
    if self.cover then
        local pose = table.clone(self.cover.pose)
        pose.x, pose.y, pose.width, pose.height = 0, 0, self.play.width, self.play.height
        table.insert(result, renderView(self, "continuity", self.cover.group, pose))
    end
    table.insert(result, renderView(self, "main", self.primary, track(self.main.previous, self.main.current, amount)))
    for _, id in self.ids do
        if not self.secondaryById[id] then
            local card = self.cards[id]
            local pose = track(card.previous, card.current, amount)
            table.insert(result, renderView(self, "dock", {id=id, members={id}}, pose))
        end
    end
    for _, group in self.secondaries do
        local card = self.cards[group.id]
        local pose = track(card.previous, card.current, amount)
        table.insert(result, renderView(self, "secondary", group, pose))
    end
    return result
end

function Compositor:state()
    local groups = table.create(#self.secondaries)
    for index, group in self.secondaries do
        groups[index] = {id=group.id, members=table.clone(group.members)}
    end
    return {
        primary = if self.primary then self.primary.id else 0,
        primary_members = if self.primary then table.clone(self.primary.members) else {},
        secondary = groups,
        secondary_count = #groups,
        allocated_area = PIP_AREA[#groups] or 0,
        docked_count = #self.ids - #groups,
        handoff = self.cover ~= nil,
    }
end

local function new(options)
    local settings = {
        strip = .10,
        gameplay_height = 9.8,
        secondary_height = 6.4,
        dock_height = .98,
        min_main_size = .075,
        min_secondary_size = .046,
        occlusion_depth = 2.8,
        occlusion_overlap = .72,
        hysteresis = .14,
        classify_interval = .045,
        group_delay = .075,
        swap_delay = .16,
        handoff_time = .52,
        response = 11,
        eye_distance = 21,
        depth_range = 90,
        dock_order = DOCK_ORDER,
    }
    if options then
        for key, value in options do settings[key] = value end
    end
    assert(settings.strip > 0 and settings.strip < .4, "camera strip fraction must be between 0 and .4")
    return setmetatable({
        settings=settings, ids={}, cards={}, groupById={}, secondaries={}, secondaryById={},
        clock=0, pendingTime=0,
    }, Compositor)
end

return table.freeze({new=new})
