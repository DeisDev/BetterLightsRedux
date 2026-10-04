-- Turns shots into light.
--
-- A shot can be reported by several sources:
--   effect   a weapon base played its muzzle effect (most precise)
--   counter  the engine's m_nMuzzleFlashParity changed on the weapon. It ticks
--            once per real shot and never for melee, fists or thrown items
--   bullets  bullets left a weapon that shows neither of the above. Your own come
--            from prediction, everyone else's from the server when it runs the addon
-- Each weapon class sticks to the best source it has shown, so a shot that is
-- reported twice still makes one flash. NPCs are judged apart from players: the
-- same rifle can tick the counter for one and not the other.

local M = BLR.Muzzle
local W = BLR.Weapons
local S = BLR.Settings
local U = BLR.Util
local cfg = M.cfg
local IsValid, CurTime = IsValid, CurTime

local RANK = { bullets = 1, counter = 2, effect = 3 }
local SAME_SHOT = 0.045
local bestSource, lastShot = {}, setmetatable({}, { __mode = "k" })

M.parity = M.parity or {}
M.Stats = M.Stats or {}

-- Relative strength by ammo type: more propellant, bigger flash.
local CALIBRE = {
    pistol = 0.7, ["357"] = 1.35, smg1 = 0.85, ar2 = 1, buckshot = 1.5, sniperround = 1.6, sniperpenetratedround = 1.7,
    xbowbolt = 0, airboatgun = 1.4, striderminigun = 1.5, helicoptergun = 1.3, combinecannon = 1.5,
}

local lists = {}
local function listSetting(name)
    local def = cfg[name]
    lists[name] = U.ParseList(def.value)
    S.OnChange(def, "muzzle", function(value) lists[name] = U.ParseList(value) end)
end
listSetting("pulseWeapons")
listSetting("blacklist")

local function calibre(wep)
    if not (cfg.calibre.value and wep:IsWeapon()) then return 1 end
    local name = game.GetAmmoName(wep:GetPrimaryAmmoType())
    return name and CALIBRE[string.lower(name)] or 1
end

local function isDuplicate(wep, kind, source)
    local rank = RANK[source]
    local best = bestSource[kind] or 0
    if rank < best then return true end
    bestSource[kind] = rank
    local last = lastShot[wep]
    if last and last.source ~= source and CurTime() - last.time < SAME_SHOT then return true end
    if last then
        last.time, last.source = CurTime(), source
    else
        lastShot[wep] = { time = CurTime(), source = source }
    end
    return false
end

local function refuses(wep, adapter, question)
    return adapter[question] and U.CallForeign(adapter.id .. " " .. question, adapter[question], wep)
end

local function allowed(wep, owner, adapter)
    if not cfg.enabled.value then return false end
    if lists.blacklist[wep:GetClass()] then return false end
    if adapter and (not adapter.enabled.value or refuses(wep, adapter, "silent") or refuses(wep, adapter, "flashOff")) then return false end
    if owner:IsPlayer() then
        return owner == LocalPlayer() or cfg.others.value
    end
    return cfg.npcs.value
end

local function flashColor(wep, owner, adapter, shot)
    if lists.pulseWeapons[wep:GetClass()] or W.PulseEntities[owner:GetClass()] then return cfg.colorPulse.value end
    if shot.color and cfg.weaponColor.value then
        local stock = adapter and adapter.defaultLight
        if not (stock and stock.r == shot.color.r and stock.g == shot.color.g and stock.b == shot.color.b) then return shot.color end
    end
    return cfg.color.value
end

local function follow(flash)
    local wep = flash.weapon
    if not IsValid(wep) then return end
    local pos, ang = W.Muzzle(wep, flash.shot)
    flash.pos = W.ClearOfWalls(flash.eye(), pos + ang:Forward() * 4)
end

-- A weapon base that normally plays an effect gets a moment to do so before a
-- lesser source speaks for it. A weapon that stays silent twice is taken at its
-- word, and from then on its flashes are immediate. Effects from other shooters
-- play after the client's 0.1 s interpolation, while the counter changes at once.
local GRACE, REMOTE_GRACE = 0.04, 0.13
local silence = {}

local function waitForEffect(wep, adapter, source, shot)
    local class = wep:GetClass()
    if RANK[source] >= RANK.effect or not (adapter and (adapter.effects or adapter.methods or adapter.entityMethods or adapter.reportsShots)) then return false end
    if bestSource[class] == RANK.effect or (silence[class] or 0) >= 2 or shot.waited then return false end
    shot.waited = true
    local asked = CurTime()
    local grace = wep:GetOwner() == LocalPlayer() and GRACE or REMOTE_GRACE
    timer.Simple(grace, function()
        if not IsValid(wep) then return end
        local last = lastShot[wep]
        if last and last.source == "effect" and last.time >= asked - grace then return end
        silence[class] = (silence[class] or 0) + 1
        M.Fire(wep, source, shot)
    end)
    return true
end

--- Reports a shot. wep is the weapon, or the shooter when it has none.
-- shot = { attachment, color, ... } is passed to the weapon base's muzzle function.
function M.Fire(wep, source, shot)
    if not (IsValid(wep) and BLR.Active()) then return end
    shot = shot or {}
    local owner = wep:GetOwner()
    if not IsValid(owner) then owner = wep end
    local adapter = wep:IsWeapon() and W.AdapterFor(wep) or nil

    if waitForEffect(wep, adapter, source, shot) then return end
    if isDuplicate(wep, wep:GetClass() .. (owner:IsPlayer() and "" or " npc"), source) then return end
    if allowed(wep, owner, adapter) then M.Flash(wep, source, shot) end
end

--- Draws the flash of one shot.
function M.Flash(wep, source, shot)
    local owner = wep:GetOwner()
    if not IsValid(owner) then owner = wep end
    local adapter = wep:IsWeapon() and W.AdapterFor(wep) or nil
    local entityMuzzle = owner == wep and W.EntityMuzzles[wep:GetClass()]
    if entityMuzzle and not shot.attachment then shot.attachment = entityMuzzle end

    local power = calibre(wep)
    if power <= 0 then return end
    local suppressed = cfg.suppressors.value and adapter and W.IsSuppressed(wep, shot)
    local variation = 1 + (math.random() * 2 - 1) * cfg.variation.value

    local info = {
        weapon = wep, owner = owner, source = source, suppressed = suppressed,
        color = flashColor(wep, owner, adapter, shot),
        intensity = 5 * cfg.brightness.value * power * variation * (suppressed and 0.08 or 1),
        size = cfg.reach.value * math.sqrt(power) * (suppressed and 0.4 or 1),
        duration = cfg.duration.value,
    }
    -- Return false to stop the flash, or edit info to change it.
    if hook.Run("BLR_PreMuzzleFlash", info) == false then return end

    local pos, ang, first = W.Muzzle(wep, shot)
    local eye = function() return owner:IsPlayer() and owner:EyePos() or owner:WorldSpaceCenter() end
    pos = W.ClearOfWalls(eye(), pos + ang:Forward() * 4)
    info.pos, info.ang, info.firstPerson = pos, ang, first

    BLR.Flashes.Emit({
        pos = pos, color = info.color, size = info.size, intensity = info.intensity, duration = info.duration,
        curve = "spark", cools = true, weapon = wep, shot = shot, eye = eye, follow = follow,
    })
    if first and cfg.shadows.value and not suppressed then
        BLR.Projectors.Flash(pos, W.AimOf(owner):Angle(), info.color, info.intensity * 0.55, info.duration, info.size * 1.5)
    end
    M.LastShot = info
    info.time = CurTime()
    info.aim = W.AimOf(owner)
    hook.Run("BLR_PostMuzzleFlash", info)
end

--- Fires a few flashes from the held weapon without a shot, to try out settings.
function M.Preview()
    timer.Create("BLR_Preview", 0.14, 4, function()
        local wep = LocalPlayer():GetActiveWeapon()
        if IsValid(wep) then M.Flash(wep, "preview", {}) end
    end)
end

-- Counter source. Only the held weapon of each living shooter is watched.
local parity = M.parity
local function check(ent)
    if ent:IsDormant() then
        parity[ent] = nil
        return
    end
    local value = ent:GetInternalVariable("m_nMuzzleFlashParity")
    local last = parity[ent]
    parity[ent] = value
    if last and value ~= last then M.Fire(ent, "counter") end
end

M.machines = M.machines or {}

hook.Add("Think", "BLR_MuzzleCounter", function()
    if not (cfg.enabled.value and BLR.Active()) then return end
    for _, ply in player.Iterator() do
        local wep = ply:GetActiveWeapon()
        if IsValid(wep) then check(wep) end
    end
    for ent in pairs(M.machines) do
        if IsValid(ent) then
            check(ent)
            local wep = ent.GetActiveWeapon and ent:GetActiveWeapon()
            if IsValid(wep) then check(wep) end
        end
    end
end)

local function track(ent)
    if ent:IsNPC() or ent:IsVehicle() then M.machines[ent] = true end
end
hook.Add("OnEntityCreated", "BLR_MuzzleCounter", track)
hook.Add("InitPostEntity", "BLR_MuzzleCounter", function()
    for _, ent in ents.Iterator() do track(ent) end
end)
hook.Add("EntityRemoved", "BLR_MuzzleCounter", function(ent, fullUpdate)
    if fullUpdate then return end
    M.machines[ent] = nil
    parity[ent] = nil
end)

-- Weapon classes whose shots this client predicts for itself.
local predicted = {}

net.Receive("blr_shot", function()
    local shooter = net.ReadEntity()
    if not IsValid(shooter) then return end
    local wep = shooter.GetActiveWeapon and shooter:GetActiveWeapon()
    local source = IsValid(wep) and wep or shooter
    if shooter == LocalPlayer() and predicted[source:GetClass()] then return end
    M.Fire(source, "bullets")
end)

-- Scripted melee often swings with very short bullets.
local MELEE_RANGE = 256
local swinging = false
hook.Add("EntityFireBullets", "BLR_Muzzle", function(_, data) swinging = (data.Distance or 56756) <= MELEE_RANGE end)
hook.Add("PostEntityFireBullets", "BLR_Muzzle", function(shooter)
    if swinging or shooter ~= LocalPlayer() or not IsFirstTimePredicted() then return end
    local wep = shooter:GetActiveWeapon()
    if not IsValid(wep) then return end
    predicted[wep:GetClass()] = true
    -- One tick later, so a better source reporting the same shot goes first.
    timer.Create("BLR_Bullets", 0, 1, function() M.Fire(wep, "bullets") end)
end)
