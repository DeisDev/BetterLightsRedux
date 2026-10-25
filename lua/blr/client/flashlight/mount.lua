-- Where a flashlight is and where it points.

local F = BLR.Flashlight
local W = BLR.Weapons
local cfg = F.cfg
local IsValid = IsValid
local LocalToWorld, WorldToLocal = LocalToWorld, WorldToLocal

local M = F.Mount or {}
F.Mount = M

local traceResult = {}
local hull = { mins = Vector(-2, -2, -2), maxs = Vector(2, 2, 2), mask = MASK_SOLID, output = traceResult }

local function approach(dt, rate) return 1 - math.exp(-rate * dt) end

-- Your own view and everything seen from outside have separate positions.
local FIRST = { mount = cfg.mount, side = cfg.side, height = cfg.height, forward = cfg.forward }
local THIRD = { mount = cfg.thirdMount, side = cfg.thirdSide, height = cfg.thirdHeight, forward = cfg.thirdForward }

local function shoulder(view)
    if view.mount.value == "head" then return Vector(4 + view.forward.value, 0, 5) end
    return Vector(8 + view.forward.value, -view.side.value, view.height.value)
end

local BARRELLESS = BLR.Util.Set("melee", "melee2", "knife", "fist", "grenade", "slam", "normal", "passive", "camera")
local excluded = BLR.Util.ParseList(cfg.shoulderWeapons.value)
BLR.Settings.OnChange(cfg.shoulderWeapons, "mount", function(value) excluded = BLR.Util.ParseList(value) end)

local function hasMuzzle(wep)
    if not IsValid(wep) or BARRELLESS[wep:GetHoldType()] or excluded[wep:GetClass()] then return false end
    local adapter = W.AdapterFor(wep)
    return not (adapter and adapter.silent and BLR.Util.CallForeign(adapter.id .. " silent", adapter.silent, wep))
end

-- The barrel's angle relative to the view, measured against its own idle pose.
-- Animations then steer the beam by exactly as much as they move the gun, and
-- models whose attachment points an odd way still aim straight at rest.
local function animationOffset(state, viewModel, localAngle, dt)
    local activity = string.upper(viewModel:GetSequenceActivityName(viewModel:GetSequence()) or "")
    if string.find(activity, "IDLE", 1, true) then
        state.rest = state.rest and LerpAngle(approach(dt, 6), state.rest, localAngle) or localAngle
        state.restModel = viewModel:GetModel()
    end
    local offset = angle_zero
    if state.rest and state.restModel == viewModel:GetModel() then
        local _, delta = WorldToLocal(vector_origin, localAngle, vector_origin, state.rest)
        offset = Angle(math.Clamp(delta.p, -50, 50), math.Clamp(delta.y, -50, 50), 0)
    end
    state.animation = LerpAngle(approach(dt, 18), state.animation or Angle(), offset)
    return state.animation
end

-- A hand turns a little later than the head and never holds quite still.
local function sway(state, ply, angles, dt)
    local amount = cfg.sway.value
    if amount <= 0 then return angles end
    state.lag = LerpAngle(approach(dt, 14), state.lag or Angle(angles), angles)
    local lagP = math.Clamp(math.AngleDifference(state.lag.p, angles.p), -7, 7)
    local lagY = math.Clamp(math.AngleDifference(state.lag.y, angles.y), -9, 9)

    local speed = ply:IsOnGround() and math.min(ply:GetVelocity():Length2D() / 200, 1.6) or 0
    state.stride = (state.stride or 0) + dt * (5 + 4 * speed)
    state.speed = Lerp(approach(dt, 6), state.speed or 0, speed)
    local t = CurTime()
    local bobP = math.sin(state.stride * 2) * 0.45 * state.speed + math.sin(t * 0.9) * 0.12
    local bobY = math.sin(state.stride) * 0.6 * state.speed + math.sin(t * 0.7 + 1) * 0.14
    return Angle(angles.p + (lagP * 0.55 + bobP) * amount, angles.y + (lagY * 0.55 + bobY) * amount, angles.r)
end

-- Pulls the lens back from whatever is in front of it. Without room between the
-- two, the wall would sit inside the beam's near plane and stay dark.
local CLEARANCE = 18
local function clearLens(ply, eye, lens, forward)
    hull.start, hull.endpos, hull.filter = eye, lens, ply
    util.TraceHull(hull)
    if traceResult.Hit then lens = Vector(traceResult.HitPos) end
    hull.start, hull.endpos = lens, lens + forward * CLEARANCE
    util.TraceHull(hull)
    if traceResult.Hit then lens = lens - forward * (CLEARANCE * (1 - traceResult.Fraction)) end
    return lens
end

local function firstPerson(ply, state, eye, view, dt)
    local wep = ply:GetActiveWeapon()
    local offset = shoulder(FIRST)
    local turn = angle_zero
    if FIRST.mount.value == "weapon" and hasMuzzle(wep) and IsValid(ply:GetViewModel()) then
        -- Attachments still hold last frame's pose, so read them against last frame's camera.
        local pos, ang = W.Muzzle(wep)
        local localPos, localAngle = WorldToLocal(pos, ang, state.lastEye or eye, state.lastView or view)
        if localPos:LengthSqr() < 120 * 120 then
            offset = localPos + Vector(FIRST.forward.value, 0, 0)
            if cfg.followAnimation.value then turn = animationOffset(state, ply:GetViewModel(), localAngle, dt) end
        end
    end
    state.lastEye, state.lastView = Vector(eye), Angle(view)
    state.offset = state.offset and LerpVector(approach(dt, 16), state.offset, offset) or offset

    local held = LocalToWorld(state.offset, angle_zero, eye, view)
    local lens = clearLens(ply, eye, held, view:Forward())
    -- Aim at what the crosshair is on, as if the light were zeroed to the sights.
    local hit = util.TraceLine({ start = eye, endpos = eye + view:Forward() * 4096, filter = ply, mask = MASK_SHOT })
    local distance = math.max(hit.HitPos:Distance(eye), 140)
    state.aim = Lerp(approach(dt, 10), state.aim or distance, distance)
    local direction = (eye + view:Forward() * state.aim - lens):Angle()
    direction = sway(state, ply, direction, dt)
    if turn ~= angle_zero then
        local _, turned = LocalToWorld(vector_origin, turn, vector_origin, direction)
        direction = turned
    end
    return lens, direction
end

local function thirdPerson(ply, state, dt)
    local wep = ply:GetActiveWeapon()
    local angles = ply:EyeAngles()
    local eye = ply:EyePos()
    local lens
    if THIRD.mount.value == "weapon" and hasMuzzle(wep) and not wep:GetNoDraw() then
        lens = W.Muzzle(wep) + angles:Forward() * (2 + THIRD.forward.value)
    else
        lens = LocalToWorld(shoulder(THIRD) + Vector(6, 0, 0), angle_zero, eye, angles)
    end
    return clearLens(ply, eye, lens, angles:Forward()), sway(state, ply, angles, dt)
end

--- Returns the lens position and beam angle for a player this frame.
function M.Get(ply, state, eye, view, dt)
    if W.InFirstPerson(ply) then return firstPerson(ply, state, eye, view, dt) end
    state.offset = nil
    return thirdPerson(ply, state, dt)
end
