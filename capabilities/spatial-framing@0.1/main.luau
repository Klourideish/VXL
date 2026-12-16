--!strict

export type PlaneBounds = {left: number, right: number, bottom: number, top: number}
export type Tracking = PlaneBounds & {x: number, y: number, px: number, py: number}
export type Response = {center_x: number?, center_y: number?, shrink_x: number?, shrink_y: number?}

local exp, max, min, abs = math.exp, math.max, math.min, math.abs

local function track(state: Tracking?, bounds: PlaneBounds, dt: number, settings: Response?): Tracking
    local x, y = (bounds.left + bounds.right) * .5, (bounds.bottom + bounds.top) * .5
    if not state then
        return {x=x, y=y, px=x, py=y, left=bounds.left, right=bounds.right, bottom=bounds.bottom, top=bounds.top}
    end
    local centerX = 1 - exp(-dt * (if settings then settings.center_x or 6 else 6))
    local centerY = 1 - exp(-dt * (if settings then settings.center_y or 6 else 6))
    local shrinkX = 1 - exp(-dt * (if settings then settings.shrink_x or 3.6 else 3.6))
    local shrinkY = 1 - exp(-dt * (if settings then settings.shrink_y or 3.6 else 3.6))
    state.px, state.py = state.x, state.y
    state.x += (x - state.x) * centerX
    state.y += (y - state.y) * centerY
    state.left = min(bounds.left, state.left + (bounds.left - state.left) * shrinkX)
    state.right = max(bounds.right, state.right + (bounds.right - state.right) * shrinkX)
    state.bottom = min(bounds.bottom, state.bottom + (bounds.bottom - state.bottom) * shrinkY)
    state.top = max(bounds.top, state.top + (bounds.top - state.top) * shrinkY)
    return state
end

local function distance(bounds: PlaneBounds, x: number, y: number, focal: number,
                        halfWidth: number, halfHeight: number, pitch: number): number
    local sine, cosine = math.sin(pitch), math.cos(pitch)
    local top, bottom = bounds.top - y, bounds.bottom - y
    local horizontal = max(abs(bounds.left - x), abs(bounds.right - x)) * focal / halfWidth
    local vertical = abs(cosine) * focal / halfHeight
    return max(horizontal + max(sine * top, sine * bottom),
        abs(top) * vertical + sine * top, abs(bottom) * vertical + sine * bottom)
end

return table.freeze({track = track, distance = distance})
