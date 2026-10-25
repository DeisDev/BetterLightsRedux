-- Player flashlights.
--
-- The engine already networks who has a flashlight on, on every server. We keep
-- that as the truth, paint the stock beam black with SetFlashlightColor, and
-- draw our own in its place. No server code is needed.

local F = BLR.Flashlight
local W = BLR.Weapons
local U = BLR.Util
local cfg = F.cfg
local IsValid = IsValid

F.states = F.states or {}
F.looks = F.looks or {}

local BLACK = Color(0, 0, 0, 0)

local function isBlack(color)
    return color.r == 0 and color.g == 0 and color.b == 0
end

local function hideStock(ply, state)
    if not ply.GetFlashlightColor then return end
    local current = ply:GetFlashlightColor()
    if isBlack(current) then return end
    -- A gamemode that tints flashlights keeps its tint.
    state.stock = Color(current.r, current.g, current.b, current.a)
    ply:SetFlashlightColor(BLACK)
end

local function showStock(ply, state)
    if state.stock and IsValid(ply) and isBlack(ply:GetFlashlightColor()) then ply:SetFlashlightColor(state.stock) end
    state.stock = nil
end

-- The light answers the key press at once instead of after the round trip.
-- A server that refuses is believed: no more guessing until it agrees again.
-- The same goes for a light that went off by itself, as with an empty battery.
local prediction = { trusted = true }

hook.Add("CreateMove", "BLR_Flashlight", function(cmd)
    if cmd:CommandNumber() == 0 or cmd:GetImpulse() ~= 100 or game.SinglePlayer() then return end
    local ply = LocalPlayer()
    if not prediction.trusted or not ply:Alive() or ply:InVehicle() then return end
    prediction.value = not ply:FlashlightIsOn()
    prediction.expires = CurTime() + 0.5
end)

local function engineState(ply)
    local actual = ply:FlashlightIsOn()
    if ply ~= LocalPlayer() then return actual end
    if prediction.last ~= actual then
        prediction.trusted = actual or prediction.last == nil or prediction.value == false
        prediction.last = actual
        prediction.value = nil
    end
    if prediction.value == nil then return actual end
    if CurTime() > prediction.expires then
        prediction.trusted = false
        prediction.value = nil
        return actual
    end
    return prediction.value
end

local function attachmentLight(ply)
    local wep = ply:GetActiveWeapon()
    local adapter = IsValid(wep) and W.AdapterFor(wep)
    if not (adapter and adapter.flashlight and adapter.flashlightEnabled.value) then return end
    return U.CallForeign(adapter.id .. " flashlight", adapter.flashlight, wep, W.InFirstPerson(ply))
end

--- How a player's flashlight looks: their own choice when shared, else ours.
function F.LookOf(ply)
    local shared = ply ~= LocalPlayer() and cfg.acceptLook.value and F.looks[ply]
    if shared then return shared end
    return { color = cfg.color.value, cookie = cfg.cookie.value, texture = cfg.texture.value, fov = cfg.fov.value, brightness = cfg.brightness.value }
end

local function brightnessLevel(state, on, lens, dt)
    local rise = cfg.warmup.value and lens.warmup or 0.01
    local rate = dt / (on and rise or rise * 0.7)
    state.level = math.Clamp(state.level + (on and rate or -rate), 0, 1)
    local level = state.level * state.level
    if cfg.flicker.value and level > 0 then
        local noise = BLR.Lights.Flicker(CurTime() * 0.8, state.seed)
        -- Mostly steady with short dips, like a loose contact.
        level = level * (1 - cfg.flickerAmount.value * math.max(0, noise * 1.6 - 0.45))
    end
    return level
end

local function tinted(color, stock)
    if not stock or (stock.r == 255 and stock.g == 255 and stock.b == 255) or isBlack(stock) then return color end
    return Color(color.r * stock.r / 255, color.g * stock.g / 255, color.b * stock.b / 255)
end

local function updateState(projector, dt, eye, view)
    local state = projector.state
    local ply = state.ply
    if not IsValid(ply) then return end
    local own = ply == LocalPlayer()

    local wanted = cfg.enabled.value and (own or cfg.others.value)
    if wanted then hideStock(ply, state) else showStock(ply, state) end

    local onWeapon, weaponAngle
    local on = false
    if wanted and ply:Alive() and not ply:IsDormant() then
        onWeapon, weaponAngle = attachmentLight(ply)
        on = onWeapon ~= nil or engineState(ply)
        if on and hook.Run("BLR_FlashlightShouldDraw", ply) == false then on = false end
    end
    if on ~= state.on then
        state.on = on
        hook.Run("BLR_FlashlightChanged", ply, on)
    end

    local look = F.LookOf(ply)
    local lens = F.LensOf(look)
    local level = brightnessLevel(state, on, lens, dt)
    projector.on = level > 0
    local spill, beam = state.spill, state.beam
    spill.on = projector.on and own and cfg.spill.value
    beam.on = projector.on
    state.shown = level
    if not projector.on then
        state.lag, state.offset = nil, nil
        return
    end

    if onWeapon then
        projector.pos, projector.ang = onWeapon, weaponAngle
    else
        projector.pos, projector.ang = F.Mount.Get(ply, state, eye, view, dt)
    end
    local color = tinted(look.color, state.stock)
    projector.color = color
    projector.texture = lens.texture
    projector.brightness = 5.5 * look.brightness * level
    projector.fov = look.fov
    projector.far = cfg.distance.value
    projector.near = cfg.nearZ.value
    projector.falloff = cfg.falloff.value
    projector.shadows = cfg.shadows.value
    projector.priority = own and 10 or 1

    if spill.on then
        spill.pos, spill.ang, spill.color = projector.pos, projector.ang, color
        spill.texture = F.Lenses.flood.texture
        spill.brightness = projector.brightness * 0.045
        spill.fov = math.min(look.fov * 1.9, 150)
        spill.far = cfg.distance.value * 0.5
        spill.near = projector.near
        spill.falloff = projector.falloff
    end

    beam.pos, beam.ang, beam.color, beam.fov = projector.pos, projector.ang, color, look.fov
    beam.level = level * math.min(look.brightness, 2)
    beam.own = own and W.InFirstPerson(ply)
end

local function addPlayer(ply)
    if F.states[ply] then return end
    local state = { ply = ply, level = 0, seed = math.random() * 100, on = false }
    state.projector = BLR.Projectors.Create({ state = state, update = updateState })
    state.spill = BLR.Projectors.Create({ priority = 0.5 })
    state.beam = BLR.Beams.Create({ on = false, level = 0 })
    F.states[ply] = state
end

local function removePlayer(ply)
    local state = F.states[ply]
    if not state then return end
    state.projector:Remove()
    state.spill:Remove()
    BLR.Beams.Remove(state.beam)
    if state.bounce then state.bounce:Remove() end
    F.states[ply] = nil
    F.looks[ply] = nil
end

hook.Add("OnEntityCreated", "BLR_Flashlight", function(ent) if ent:IsPlayer() then addPlayer(ent) end end)
hook.Add("EntityRemoved", "BLR_Flashlight", function(ent, fullUpdate)
    if not fullUpdate and ent:IsPlayer() then removePlayer(ent) end
end)
hook.Add("InitPostEntity", "BLR_Flashlight", function()
    for _, ply in player.Iterator() do addPlayer(ply) end

    -- Bases that project their own weapon lights: ours takes over while enabled.
    for _, adapter in ipairs(W.adapters) do
        for _, base in ipairs(adapter.bases or {}) do
            local stored = weapons.GetStored(base)
            for _, name in ipairs(stored and adapter.flashlightMethods or {}) do
                local original = stored[name]
                if isfunction(original) then
                    stored[name] = function(self, ...)
                        if BLR.Active() and cfg.enabled.value and adapter.flashlightEnabled.value then
                            adapter.stopFlashlight(self)
                            return
                        end
                        return original(self, ...)
                    end
                end
            end
        end
    end
end)

-- With the addon off, projector updates stop, so the stock beam is handed back here.
BLR.Settings.OnChange(BLR.General.enabled, "flashlight", function(enabled)
    if enabled then return end
    for ply, state in pairs(F.states) do showStock(ply, state) end
end)
