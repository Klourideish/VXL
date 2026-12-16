local spatial = require("spatial-render")

local Builder = {}
Builder.__index = Builder
local Surface = {}
Surface.__index = Surface
local Rig = {}
Rig.__index = Rig

local max, min, sin, cos = math.max, math.min, math.sin, math.cos
local TAU = 2 * math.pi

local function builder()
    return setmetatable({vertices = {}, indices = {}, colors = {}, joints = {}, weights = {}}, Builder)
end

-- Each convex polygon is a triangle fan with a single rigid attachment.
function Builder:polygon(bone, color, points)
    local vertices, indices, colors, joints, weights =
        self.vertices, self.indices, self.colors, self.joints, self.weights
    local first = #colors + 1
    for i = 1, #points, 3 do
        local vertex = #vertices
        vertices[vertex + 1], vertices[vertex + 2], vertices[vertex + 3] =
            points[i], points[i + 1], points[i + 2]
        colors[#colors + 1] = color
        local offset = #joints
        joints[offset + 1], joints[offset + 2], joints[offset + 3], joints[offset + 4] = bone, bone, bone, bone
        weights[offset + 1], weights[offset + 2], weights[offset + 3], weights[offset + 4] = 1, 0, 0, 0
    end
    for i = first + 2, #colors do
        local offset = #indices
        indices[offset + 1], indices[offset + 2], indices[offset + 3] = first, i - 1, i
    end
end

function Builder:mesh(unskinned)
    if unskinned then
        return spatial.mesh(self.vertices, self.indices, self.colors)
    end
    return spatial.mesh(self.vertices, self.indices, self.colors, {joints = self.joints, weights = self.weights})
end

-- A bevel at the four upright edges keeps block silhouettes faceted.
function Builder:box(bone, x, y, z, w, h, d, colors, bevel)
    local palette = if type(colors) == "table" then colors else {base = colors}
    local base = palette.base
    local front, side, back = palette.front or base, palette.side or base, palette.back or base
    local edge = palette.edge or side
    local left, right = x - w * .5, x + w * .5
    local bottom, top = y - h * .5, y + h * .5
    local rear, nose = z - d * .5, z + d * .5
    local cut = min(max(0, bevel or 0), w * .49, d * .49)
    local corners, faces
    if cut > 0 then
        corners = {
            {left + cut, rear}, {right - cut, rear}, {right, rear + cut}, {right, nose - cut},
            {right - cut, nose}, {left + cut, nose}, {left, nose - cut}, {left, rear + cut},
        }
        faces = {back, edge, side, edge, front, edge, side, edge}
    else
        corners = {{left, rear}, {right, rear}, {right, nose}, {left, nose}}
        faces = {back, side, front, side}
    end
    local capTop, capBottom = {}, {}
    for index, corner in corners do
        local following = corners[index % #corners + 1]
        local a, b, c, d = corner[1], corner[2], following[1], following[2]
        self:polygon(bone, faces[index], {a,bottom,b, c,bottom,d, c,top,d, a,top,b})
        table.insert(capTop, a)
        table.insert(capTop, top)
        table.insert(capTop, b)
        table.insert(capBottom, a)
        table.insert(capBottom, bottom)
        table.insert(capBottom, b)
    end
    self:polygon(bone, palette.top or base, capTop)
    self:polygon(bone, palette.bottom or base, capBottom)
end

function Builder:surface(bone, origin, right, up)
    return setmetatable({
        builder = self,
        bone = bone,
        origin = origin,
        right = right,
        up = up,
        normal = {
            right[2] * up[3] - right[3] * up[2],
            right[3] * up[1] - right[1] * up[3],
            right[1] * up[2] - right[2] * up[1],
        },
    }, Surface)
end

function Surface:polygon(color, points, depth)
    local origin, right, up, normal = self.origin, self.right, self.up, self.normal
    local plane = table.create(#points / 2 * 3)
    local offset = depth or 0
    for index = 1, #points, 2 do
        local x, y = points[index], points[index + 1]
        plane[#plane + 1] = origin[1] + right[1] * x + up[1] * y + normal[1] * offset
        plane[#plane + 1] = origin[2] + right[2] * x + up[2] * y + normal[2] * offset
        plane[#plane + 1] = origin[3] + right[3] * x + up[3] * y + normal[3] * offset
    end
    self.builder:polygon(self.bone, color, plane)
end

function Surface:ellipse(color, x, y, rx, ry, depth, sides)
    local count = sides or 10
    local points = table.create(count * 2)
    for index = 0, count - 1 do
        local angle = index / count * TAU
        points[index * 2 + 1], points[index * 2 + 2] = x + cos(angle) * rx, y + sin(angle) * ry
    end
    self:polygon(color, points, depth)
end

function Surface:stroke(color, points, width, depth)
    local radius = width * .5
    for index = 1, #points - 3, 2 do
        local x, y = points[index], points[index + 1]
        local bx, by = points[index + 2], points[index + 3]
        local dx, dy = bx - x, by - y
        local length = math.sqrt(dx * dx + dy * dy)
        if length > 0 then
            local nx, ny = dy * radius / length, -dx * radius / length
            self:polygon(color, {x+nx,y+ny, bx+nx,by+ny, bx-nx,by-ny, x-nx,y-ny}, depth)
        end
    end
    for index = 1, #points, 2 do
        self:ellipse(color, points[index], points[index + 1], radius, radius, depth, 6)
    end
end

local function rig(joints)
    assert(#joints > 0 and #joints <= 128, "a spatial character needs 1 through 128 joints")
    local bind = table.create(#joints)
    for index, joint in joints do
        local parent = joint.parent or 0
        assert(parent >= 0 and parent < index and parent % 1 == 0, "joint parent must come before its children")
        bind[index] = {x = joint.x or 0, y = joint.y or 0, z = joint.z or 0, parent = parent}
    end
    return setmetatable({joints = bind}, Rig)
end

-- Match spatial.transform's yaw, pitch, roll composition, about the bind pivot.
local function poseJoint(matrix, joint, pose)
    local yaw, pitch, roll = pose.yaw or 0, pose.pitch or 0, pose.roll or 0
    local cy, sy, cp, sp, cr, sr = cos(yaw), sin(yaw), cos(pitch), sin(pitch), cos(roll), sin(roll)
    local sx, syScale, sz = pose.sx or 1, pose.sy or 1, pose.sz or 1
    local a, b, c = (cy*cr + sy*sp*sr)*sx, cp*sr*sx, (-sy*cr + cy*sp*sr)*sx
    local d, e, f = (-cy*sr + sy*sp*cr)*syScale, cp*cr*syScale, (sy*sr + cy*sp*cr)*syScale
    local g, h, i = sy*cp*sz, -sp*sz, cy*cp*sz
    local x, y, z = joint.x, joint.y, joint.z
    matrix[1], matrix[2], matrix[3], matrix[4] = a, b, c, 0
    matrix[5], matrix[6], matrix[7], matrix[8] = d, e, f, 0
    matrix[9], matrix[10], matrix[11], matrix[12] = g, h, i, 0
    matrix[13] = x + (pose.x or 0) - (a*x + d*y + g*z)
    matrix[14] = y + (pose.y or 0) - (b*x + e*y + h*z)
    matrix[15] = z + (pose.z or 0) - (c*x + f*y + i*z)
    matrix[16] = 1
end

local function inherit(matrix, parent)
    for start = 1, 13, 4 do
        local x, y, z, w = matrix[start], matrix[start + 1], matrix[start + 2], matrix[start + 3]
        matrix[start] = parent[1]*x + parent[5]*y + parent[9]*z + parent[13]*w
        matrix[start + 1] = parent[2]*x + parent[6]*y + parent[10]*z + parent[14]*w
        matrix[start + 2] = parent[3]*x + parent[7]*y + parent[11]*z + parent[15]*w
    end
end

local identityPose = {}

function Rig:palette(poses, out)
    local palette = out or table.create(#self.joints)
    for index, joint in self.joints do
        local matrix = palette[index] or table.create(16)
        poseJoint(matrix, joint, poses[index] or identityPose)
        if joint.parent > 0 then inherit(matrix, palette[joint.parent]) end
        palette[index] = matrix
    end
    for index = #palette, #self.joints + 1, -1 do
        palette[index] = nil
    end
    return palette
end

return table.freeze({builder = builder, rig = rig})
