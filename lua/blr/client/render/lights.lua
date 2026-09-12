-- Dynamic light pool.
--
-- The engine has 32 dlights for the whole game, so lights compete for a budget.
-- Five times a second every candidate is ranked by how bright it looks from the
-- camera; the winners are submitted every frame and the rest fade out.
--
-- dlight.brightness is a whole power of two: the engine drops the fraction.
-- Fading it directly makes visible steps, so Submit picks the exponent and puts
-- the remainder in the colour channels, which stay smooth.

local Lights = BLR.Lights or { candidates = {}, active = {} }
BLR.Lights = Lights

local Perf = BLR.Performance
local CurTime = CurTime
local ceil, log, min, max, Clamp = math.ceil, math.log, math.min, math.max, math.Clamp
local LOG2 = log(2)

local FIRST_KEY = 0x424C00
local FADE_DISTANCE = 512
local RANK_INTERVAL = 0.2
local freeKeys, nextKey = {}, FIRST_KEY

local function takeKey()
    local key = table.remove(freeKeys)
    if key then return key end
    nextKey = nextKey + 1
    return nextKey
end

--- Submits one engine light for this frame. intensity 1 equals dlight brightness 0.
function Lights.Submit(key, pos, r, g, b, intensity, size, modelsOnly)
    if intensity < 0.004 or size < 1 then return end
    local exponent = ceil(log(intensity) / LOG2)
    local scale = intensity / 2 ^ exponent

    -- Looked up through _G on every call: GShader and similar addons replace it.
    local light = DynamicLight(key, modelsOnly or false)
    if not light then return end
    light.pos = pos
    light.r = r * scale
    light.g = g * scale
    light.b = b * scale
    light.brightness = exponent
    light.size = size
    light.decay = 0
    light.dietime = CurTime() + 0.1
end

local Light = Lights.Meta or {}
Light.__index = Light
Lights.Meta = Light

--- Creates a lasting light. Fields may be changed at any time:
-- pos, r, g, b, intensity, size, priority, on, flicker, follow(light)
function Lights.Create(fields)
    local light = setmetatable(fields or {}, Light)
    light.pos = light.pos or Vector()
    light.r, light.g, light.b = light.r or 255, light.g or 255, light.b or 255
    light.intensity = light.intensity or 1
    light.size = light.size or 100
    light.priority = light.priority or 1
    if light.on == nil then light.on = true end
    light.level = 0
    light.seed = math.random() * 100
    Lights.candidates[light] = true
    return light
end

function Light:SetColor(color) self.r, self.g, self.b = color.r, color.g, color.b end

function Light:Remove()
    self.removed = true
    self.on = false
    Lights.candidates[self] = nil
end

function Light:IsValid() return not self.removed end

-- Smooth, non-repeating flicker from sines whose periods share no factor.
local function flicker(t, seed)
    t = t + seed
    return (math.sin(t * 11.3) + math.sin(t * 17.9 + 1.3) + math.sin(t * 29.7 + 4.1) * 0.6) / 2.6
end
Lights.Flicker = flicker

local ranked = {}
local function byScore(a, b) return a.score > b.score end

local function rank()
    local eye, forward = EyePos(), EyeAngles():Forward()
    local reach = Perf.distance.value
    local count = 0
    for light in pairs(Lights.candidates) do
        light.selected = false
        if light.on and light.intensity > 0 then
            local pos = light.pos
            local dx, dy, dz = pos.x - eye.x, pos.y - eye.y, pos.z - eye.z
            local distSqr = dx * dx + dy * dy + dz * dz
            local limit = reach + light.size
            if distSqr < limit * limit then
                local dist = math.sqrt(distSqr)
                light.distanceFade = Clamp((limit - dist) / FADE_DISTANCE, 0, 1)
                local score = light.intensity * light.size * light.size / max(distSqr, 4096) * light.priority
                -- Fully behind the camera, with nothing it touches in view.
                if dx * forward.x + dy * forward.y + dz * forward.z < -light.size then score = score * 0.1 end
                -- A light already on needs a clear winner to replace it, so two equals don't trade places.
                if light.key then score = score * 1.25 end
                light.score = score
                count = count + 1
                ranked[count] = light
            end
        end
    end
    for i = count + 1, #ranked do ranked[i] = nil end
    table.sort(ranked, byScore)

    local active = Lights.active
    for i = 1, min(count, Perf.lights.value) do
        local light = ranked[i]
        light.selected = true
        if not light.key then
            light.key = takeKey()
            active[#active + 1] = light
        end
    end
    Lights.total = count
end

local nextRank = 0

local function update()
    if not BLR.Active() then return end
    local now = RealTime()
    if now >= nextRank then
        nextRank = now + RANK_INTERVAL
        rank()
    end

    local dt = FrameTime()
    local master = BLR.General.brightness.value
    local active = Lights.active
    for i = #active, 1, -1 do
        local light = active[i]
        local wanted = light.on and light.selected
        light.level = wanted and min(1, light.level + dt * 6) or max(0, light.level - dt * 5)
        if light.level <= 0 and not wanted then
            freeKeys[#freeKeys + 1] = light.key
            light.key = nil
            active[i] = active[#active]
            active[#active] = nil
        else
            if light.follow and light.on then light:follow() end
            local intensity = light.intensity * light.level * light.distanceFade * master
            if light.flicker and light.flicker > 0 then
                intensity = intensity * (1 + flicker(CurTime(), light.seed) * light.flicker)
            end
            Lights.Submit(light.key, light.pos, light.r, light.g, light.b, intensity, light.size, light.modelsOnly)
        end
    end
end

hook.Add("Think", "BLR_Lights", update)
