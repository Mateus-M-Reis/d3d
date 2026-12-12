-- Shared math for the d3d camera rigs.
--
-- A rig stores yaw and pitch in degrees and writes a rotation to the game
-- object that owns the built-in camera component. Yaw 0 looks down -Z and
-- positive pitch looks up. The orbit rig uses the same rotation for its
-- offset, so the camera always looks straight at the orbit target.

local camera_math = {}

local function wrap_degrees(angle)
    angle = angle % 360.0
    if angle >= 180.0 then
        angle = angle - 360.0
    end
    return angle
end

function camera_math.wrap_yaw(angle)
    return wrap_degrees(angle)
end

function camera_math.clamp(value, minimum, maximum)
    if value < minimum then
        return minimum
    end
    if value > maximum then
        return maximum
    end
    return value
end

function camera_math.rotation(yaw, pitch)
    return vmath.quat_rotation_y(math.rad(yaw)) * vmath.quat_rotation_x(math.rad(pitch))
end

-- Yaw/pitch that reproduce a rotation produced by camera_math.rotation().
function camera_math.yaw_pitch(rotation)
    local forward = vmath.rotate(rotation, vmath.vector3(0, 0, -1))
    local yaw = math.deg(math.atan2(-forward.x, -forward.z))
    local pitch = math.deg(math.asin(camera_math.clamp(forward.y, -1.0, 1.0)))
    return yaw, pitch
end

-- Horizontal basis for first-person/photo movement. Keeping yaw out of the
-- pitch term means looking up or down does not slow the walk speed.
function camera_math.walk_basis(yaw)
    local radians = math.rad(yaw)
    local forward = vmath.vector3(-math.sin(radians), 0, -math.cos(radians))
    local right = vmath.vector3(math.cos(radians), 0, -math.sin(radians))
    return forward, right
end

-- Framerate-independent exponential smoothing.
function camera_math.damp_vector(current, target, lambda, dt)
    return current + (target - current) * (1.0 - math.exp(-lambda * dt))
end

return camera_math
