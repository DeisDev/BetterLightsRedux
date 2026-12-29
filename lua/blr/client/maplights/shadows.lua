-- Gives the map's own lights real-time shadows. A map's lighting is baked in,
-- so moving things cast nothing. A shadowed beam is laid over the few lights
-- that matter most from where the player stands.
-- The idea comes from "DLaS - Dynamic Lights and Shadows" on the Workshop.

local M = BLR.MapLights
local cfg = M.cfg
local IsValid, CurTime = IsValid, CurTime

M.lights = M.lights or {}
M.active = M.active or {}
M.lamps = M.lamps or {}

local FILE = "betterlights_redux/maplights.json"
local BASE_BRIGHTNESS = 0.9
local SCAN_INTERVAL, CASTER_INTERVAL, SIGHT_INTERVAL = 0.25, 0.5, 1
-- The soft edge of the beam texture starts here, so what a beam aims at must fit inside.
local USABLE = 0.75
local MIN_FOV, MAX_FOV = 40, 140

-- What the player changed on this map: { brightness, off = { [light id] = true } }
local saved
local function allMaps()
    saved = saved or util.JSONToTable(file.Read(FILE, "DATA") or "", false, true) or {}
    return saved
end

function M.MapSettings()
    local own = allMaps()[game.GetMap()] or {}
    return { brightness = own.brightness or 1, off = own.off or {} }
end

local mapSettings
local function save()
    local plain = mapSettings.brightness == 1 and next(mapSettings.off) == nil
    allMaps()[game.GetMap()] = not plain and mapSettings or nil
    file.CreateDir("betterlights_redux")
    file.Write(FILE, util.TableToJSON(saved, true))
end

function M.GetMapBrightness() return mapSettings and mapSettings.brightness or 1 end

function M.SetMapBrightness(value, final)
    M.Load()
    mapSettings.brightness = value
    if final then save() end
end

function M.IsAllowed(light) return not mapSettings.off[light.id] end

function M.Allow(light, allowed)
    mapSettings.off[light.id] = not allowed or nil
    save()
end

function M.ResetMap()
    M.Load()
    mapSettings.brightness, mapSettings.off = 1, {}
    save()
end

--- Reads the map once. Costs nothing until the feature is first used.
function M.Load()
    if M.loaded then return end
    M.loaded = true
    mapSettings = M.MapSettings()
    M.lights = M.ReadMap()
end

-- Lights placed with the tool gun.
local function trackLamp(ent)
    if ent:GetClass() == "gmod_light" then M.lamps[ent] = { ent = ent, weight = 1, range = 0, color = color_white, pos = ent:GetPos() } end
end
hook.Add("OnEntityCreated", "BLR_MapLights", trackLamp)
hook.Add("InitPostEntity", "BLR_MapLights", function()
    for _, ent in ipairs(ents.FindByClass("gmod_light")) do trackLamp(ent) end
end)

local function refreshLamp(lamp)
    local ent = lamp.ent
    if not ent.GetOn or ent:IsDormant() or not ent:GetOn() then return false end
    lamp.pos, lamp.range = ent:GetPos(), ent:GetLightSize()
    lamp.weight = math.Clamp(ent:GetBrightness() * 0.5, 0.3, 1.5)
    local c = ent:GetColor()
    if lamp.color.r ~= c.r or lamp.color.g ~= c.g or lamp.color.b ~= c.b then lamp.color = Color(c.r, c.g, c.b) end
    return true
end

local function reach(light) return math.min(light.range, cfg.range.value) end

local function isCaster(ent)
    if not IsValid(ent) or ent:IsDormant() then return false end
    if ent == LocalPlayer() then return ent:Alive() and (cfg.ownShadow.value or ent:ShouldDrawLocalPlayer()) end
    if ent:GetNoDraw() or ent:IsWeapon() and IsValid(ent:GetOwner()) then return false end
    if ent:IsPlayer() then return ent:Alive() end
    return ent:IsNPC() or ent:IsNextBot() or ent:IsVehicle() or ent:GetMoveType() == MOVETYPE_VPHYSICS
end

local function findCasters(light, now)
    light.castersAt = now
    light.casters = {}
    for _, ent in ipairs(ents.FindInSphere(light.pos, reach(light))) do
        if isCaster(ent) then light.casters[#light.casters + 1] = ent end
    end
end

local function inSight(light, eye, now)
    if light.sightAt and now - light.sightAt < SIGHT_INTERVAL then return light.sight end
    light.sightAt = now
    local hit = util.TraceLine({ start = eye, endpos = light.pos, mask = MASK_OPAQUE })
    light.sight = not hit.Hit or hit.HitPos:DistToSqr(light.pos) < 32 * 32
    return light.sight
end

-- A point light shines everywhere but a beam can't, so it is turned to cover
-- everything nearby that moves.
local function aimAtCasters(light)
    local centre, count = Vector(), 0
    for _, ent in ipairs(light.casters) do
        if IsValid(ent) then
            centre:Add(ent:WorldSpaceCenter())
            count = count + 1
        end
    end
    if count == 0 then return end
    centre:Div(count)
    local aim = (centre - light.pos):GetNormalized()
    local widest = 0
    for _, ent in ipairs(light.casters) do
        if IsValid(ent) then
            local offset = ent:WorldSpaceCenter() - light.pos
            local distance = math.max(offset:Length(), 1)
            local angle = math.deg(math.acos(math.Clamp(aim:Dot(offset) / distance, -1, 1)))
            -- Leaves room for the shadow around the thing itself.
            widest = math.max(widest, angle + math.deg(math.atan((ent:BoundingRadius() + 64) / distance)))
        end
    end
    return aim, math.Clamp(widest * 2 / USABLE, MIN_FOV, MAX_FOV)
end

local function styleLevel(pattern)
    local t = CurTime() * 10
    local i = math.floor(t)
    local a, b = string.byte(pattern, i % #pattern + 1), string.byte(pattern, (i + 1) % #pattern + 1)
    return (Lerp(t - i, a, b) - 97) / 12
end

-- Runs every frame for each chosen light.
local function update(beam, dt)
    local light = beam.light
    if light.ent and not IsValid(light.ent) then
        beam:Remove()
        M.active[light] = nil
        return
    end
    beam.fade = math.Approach(beam.fade, beam.wanted and 1 or 0, dt * 2)
    if beam.fade <= 0 and not beam.wanted then
        beam:Remove()
        M.active[light] = nil
        return
    end
    if not light.spot then
        local aim, fov = aimAtCasters(light)
        if aim then
            local step = 1 - math.exp(-8 * dt)
            beam.aim = beam.aim and LerpVector(step, beam.aim, aim) or aim
            beam.fov = beam.aimed and Lerp(step, beam.fov, fov) or fov
            beam.aimed = true
            beam.ang = beam.aim:Angle()
        end
    end
    beam.pos, beam.color, beam.far = light.pos, light.color, reach(light)
    beam.brightness = BASE_BRIGHTNESS * light.weight * beam.fade * cfg.brightness.value * mapSettings.brightness
        * BLR.General.brightness.value * (light.pattern and styleLevel(light.pattern) or 1)
end

local function start(light)
    M.active[light] = BLR.Projectors.Create({
        light = light, on = true, wanted = true, fade = 0, near = 12, shadows = true, needsShadows = true,
        priority = 0.3, falloff = "soft", pos = light.pos, brightness = 0, fov = light.fov,
        ang = light.spot and light.dir:Angle() or nil,
        texture = light.spot and "betterlights_redux/cookies/clean" or "betterlights_redux/cookies/flood",
        update = update,
    })
end

local ranked = {}
local function byScore(a, b) return a.score > b.score end

local function consider(light, eye)
    local distance = eye:Distance(light.pos)
    local limit = math.max(reach(light) + 256, 512)
    if distance > limit then return end
    light.score = cfg.nearest.value and 1 / math.max(distance, 1) or light.weight * (1 - distance / limit)
    -- The one in use needs a clear winner to replace it, so two equals don't trade places.
    if M.active[light] and M.active[light].wanted then light.score = light.score * 1.3 end
    ranked[#ranked + 1] = light
end

local function scan(now)
    local eye = EyePos()
    table.Empty(ranked)
    for _, light in ipairs(M.lights) do
        if (light.spot or cfg.points.value) and M.IsAllowed(light) then consider(light, eye) end
    end
    for ent, lamp in pairs(M.lamps) do
        if not IsValid(ent) then M.lamps[ent] = nil
        elseif cfg.toolgun.value and refreshLamp(lamp) then consider(lamp, eye) end
    end
    table.sort(ranked, byScore)

    -- Only the front of the queue is worth a closer look.
    local count = cfg.count.value
    for i = #ranked, count * 4 + 1, -1 do ranked[i] = nil end
    for _, light in ipairs(ranked) do
        if not light.castersAt or now - light.castersAt > CASTER_INTERVAL then findCasters(light, now) end
        if #light.casters == 0 then light.score = light.spot and light.score * 0.2 or 0 end
        if not cfg.nearest.value and not inSight(light, eye, now) then light.score = light.score * 0.25 end
    end
    table.sort(ranked, byScore)

    for _, beam in pairs(M.active) do beam.wanted = false end
    for i = 1, math.min(count, #ranked) do
        local light = ranked[i]
        if light.score <= 0 then break end
        if M.active[light] then M.active[light].wanted = true else start(light) end
    end
end

local function stop()
    for light, beam in pairs(M.active) do
        beam:Remove()
        M.active[light] = nil
    end
end

local nextScan = 0
hook.Add("Think", "BLR_MapLights", function()
    if not (cfg.enabled.value and BLR.Active()) then
        if next(M.active) then stop() end
        return
    end
    M.Load()
    local now = RealTime()
    if now < nextScan then return end
    nextScan = now + SCAN_INTERVAL
    scan(now)
end)
