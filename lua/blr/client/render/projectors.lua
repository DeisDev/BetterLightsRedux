-- Projected texture pool.
--
-- The engine draws at most a few shadowed projectors well, so beams compete for
-- slots the way dynamic lights do. Everything runs in RenderScene, where the
-- final camera position is known, so a beam never trails the view by a frame.

local P = BLR.Projectors or { list = {}, pool = {} }
BLR.Projectors = P

local Perf = BLR.Performance
local cfg = BLR.Flashlight.cfg
local IsValid = IsValid

-- Distance at which a beam reaches its rated brightness. Closer than this the
-- lit spot stops getting brighter, or walls would burn out to white.
local FALLOFF = {
    realistic = { linear = 0, quadratic = 340 * 340 },
    soft = { linear = 320, quadratic = 0 },
    -- A muzzle flash is spent within a few steps.
    flash = { linear = 0, quadratic = 50 * 50 },
}

local Projector = P.Meta or {}
Projector.__index = Projector
P.Meta = Projector

--- Creates a beam. Set its fields freely; update(self, dt) runs once per frame
-- before it is drawn.
-- fields = { on, pos, ang, color, brightness, fov, near, far, texture, shadows, falloff, priority, update,
--   needsShadows = true to go without a beam rather than have one that shines through walls }
function P.Create(fields)
    local projector = setmetatable(fields or {}, Projector)
    projector.pos = projector.pos or Vector()
    projector.ang = projector.ang or Angle()
    projector.color = projector.color or color_white
    projector.brightness = projector.brightness or 1
    projector.fov = projector.fov or 60
    projector.far = projector.far or 1024
    projector.near = projector.near or 4
    projector.priority = projector.priority or 1
    projector.falloff = projector.falloff or "realistic"
    P.list[projector] = true
    return projector
end

function Projector:Remove()
    self.removed = true
    P.list[self] = nil
    if IsValid(self.engine) then self.engine:Remove() end
    self.engine = nil
end

function Projector:IsValid() return not self.removed end

local function release(projector)
    if IsValid(projector.engine) then projector.engine:Remove() end
    projector.engine = nil
    projector.applied = nil
end

local function set(engine, applied, key, value, setter)
    if applied[key] == value then return end
    applied[key] = value
    engine[setter](engine, value)
end

local function apply(projector, shadows)
    local engine = projector.engine
    if not IsValid(engine) then
        -- Global on purpose: shader addons replace ProjectedTexture.
        engine = ProjectedTexture()
        if not IsValid(engine) then return end
        projector.engine = engine
        projector.applied = {}
        engine:SetConstantAttenuation(0)
    end
    local applied = projector.applied
    local falloff = FALLOFF[projector.falloff]
    set(engine, applied, "texture", projector.texture, "SetTexture")
    set(engine, applied, "color", projector.color, "SetColor")
    set(engine, applied, "brightness", projector.brightness, "SetBrightness")
    set(engine, applied, "fov", projector.fov, "SetFOV")
    set(engine, applied, "near", projector.near, "SetNearZ")
    set(engine, applied, "far", projector.far, "SetFarZ")
    set(engine, applied, "linear", falloff.linear, "SetLinearAttenuation")
    set(engine, applied, "quadratic", falloff.quadratic, "SetQuadraticAttenuation")
    set(engine, applied, "shadows", shadows, "SetEnableShadows")
    if shadows then
        set(engine, applied, "bias", cfg.depthBias.value, "SetShadowDepthBias")
        set(engine, applied, "slope", cfg.slopeBias.value, "SetShadowSlopeScaleDepthBias")
        set(engine, applied, "filter", cfg.filter.value, "SetShadowFilter")
    end
    engine:SetPos(projector.pos)
    engine:SetAngles(projector.ang)
    engine:Update()
end

local ranked = {}
local function byScore(a, b) return a.score > b.score end

local function update(eye, viewAngles)
    local dt = FrameTime()
    local count = 0
    local reach = Perf.distance.value
    local forward = viewAngles:Forward()
    for projector in pairs(P.list) do
        if projector.update then projector:update(dt, eye, viewAngles) end
        local wanted = projector.on and projector.brightness > 0.003 and BLR.Active()
        if wanted then
            local offset = projector.pos - eye
            local dist = offset:Length()
            -- Out of range, or wholly behind the camera.
            if dist > reach + projector.far then wanted = false
            elseif dist > 64 and offset:Dot(forward) + projector.far * math.max(0, projector.ang:Forward():Dot(forward) + 0.6) < -64 then wanted = false end
            projector.score = projector.priority * projector.brightness * projector.far / math.max(dist, 64) * (projector.engine and 1.25 or 1)
        end
        if wanted then
            count = count + 1
            ranked[count] = projector
        elseif projector.engine then
            release(projector)
        end
    end
    for i = count + 1, #ranked do ranked[i] = nil end
    table.sort(ranked, byScore)

    local limit, shadowBudget = Perf.projectors.value, Perf.projectorShadows.value
    for i = 1, count do
        local projector = ranked[i]
        if i <= limit then
            local shadows = projector.shadows and shadowBudget > 0
            if shadows then shadowBudget = shadowBudget - 1 end
            if shadows or not projector.needsShadows then
                apply(projector, shadows or false)
            elseif projector.engine then
                release(projector)
            end
        elseif projector.engine then
            release(projector)
        end
    end
    P.total = count
end

local updatedFrame
hook.Add("RenderScene", "BLR_Projectors", function(origin, angles)
    if updatedFrame == FrameNumber() then return end
    updatedFrame = FrameNumber()
    P.eye, P.angles = origin, angles
    update(origin, angles)
end)

-- One reusable shadowed projector for the player's own muzzle flash.
local flash

--- Throws a brief wide beam with shadows from pos.
function P.Flash(pos, ang, color, brightness, duration, far)
    if not flash then
        flash = P.Create({
            texture = "betterlights_redux/cookies/flash", fov = 128, near = 3, shadows = true, priority = 6, falloff = "flash",
            update = function(self, dt)
                local t = self.age / self.duration
                self.on = t < 1
                if not self.on then return end
                self.brightness = self.peak * (1 - t) * (1 - t)
                self.age = self.age + dt
            end,
        })
    end
    flash.pos, flash.ang, flash.color = pos, ang, color
    flash.peak, flash.duration, flash.far = brightness, duration, far
    flash.age, flash.on = 0, true
end
