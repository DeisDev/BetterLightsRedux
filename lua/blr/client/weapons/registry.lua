-- Weapon bases and muzzle positions.
--
-- Each supported base registers an adapter describing how it reports a shot,
-- where its real muzzle is and whether it is suppressed. Weapons without an
-- adapter use the engine's own attachments.

local W = BLR.Weapons or { adapters = {}, byId = {}, byClass = {}, muzzleIds = {} }
BLR.Weapons = W

local U = BLR.Util
local S = BLR.Settings
local IsValid = IsValid

--- Registers support for a weapon base.
-- adapter = {
--   id, name
--   bases          base classes this covers
--   prefixes       optional class name prefixes
--   effects        Lua patterns of effects the base plays once per shot
--   effectsSkipFirstPerson  true when a method covers the shooter's own view
--   methods        { name = function(wep, ...) return shot fields or false } run after the base's method
--   install        function() run once if the base is present, to hook anything else
--   reportsShots   true when install() calls BLR.Muzzle.Fire(wep, "effect", shot) itself
--   muzzle         function(wep, firstPerson, shot) return pos, ang
--   suppressed     function(wep, shot) return bool; shot.effect names the effect that played
--   silent         function(wep) return true for things that never flash and have no barrel
--   flashOff       function(wep) return true while the gun or an attachment has switched its flash off
--   defaultLight   the base's stock light colour, ignored when copying weapon colours
--   flashlight     function(wep, firstPerson) return pos, ang while its own light is on, or false
--   stopFlashlight function(wep) switches the base's own beam off
--   flashlightMethods  weapon methods that draw that beam; stopFlashlight runs in their place
-- }
function BLR.RegisterWeaponBase(adapter)
    assert(adapter.id and adapter.name, "weapon base needs id and name")
    if W.byId[adapter.id] then table.RemoveByValue(W.adapters, W.byId[adapter.id]) end
    W.byId[adapter.id] = adapter
    W.adapters[#W.adapters + 1] = adapter
    W.byClass = {}
    adapter.enabled = S.Add({
        id = "compatibility." .. adapter.id, page = "compatibility", section = "bases", default = true,
        label = "blr.compatibility.muzzle", card = "base." .. adapter.id, title = adapter.name,
    })
    if adapter.flashlight then
        adapter.flashlightEnabled = S.Add({
            id = "compatibility." .. adapter.id .. "_flashlight", page = "compatibility", section = "bases", default = true,
            label = "blr.compatibility.flashlight", card = "base." .. adapter.id, title = adapter.name,
        })
    end
    return adapter
end

local function matches(adapter, class)
    for _, prefix in ipairs(adapter.prefixes or {}) do
        if string.StartsWith(class, prefix) then return true end
    end
    for _, base in ipairs(adapter.bases or {}) do
        if class == base or weapons.IsBasedOn(class, base) then return true end
    end
    return false
end

--- The adapter that covers a weapon, or nil.
function W.AdapterFor(wep)
    local class = wep:GetClass()
    local adapter = W.byClass[class]
    if adapter == nil then
        adapter = false
        if wep:IsScripted() then
            for _, candidate in ipairs(W.adapters) do
                if matches(candidate, class) then adapter = candidate break end
            end
        end
        W.byClass[class] = adapter
    end
    return adapter or nil
end

function W.IsInstalled(adapter)
    for _, base in ipairs(adapter.bases or {}) do
        if weapons.GetStored(base) then return true end
    end
    return false
end

--- True when the camera is looking through this player's eyes.
function W.InFirstPerson(ply)
    return ply == LocalPlayer() and GetViewEntity() == ply and not ply:ShouldDrawLocalPlayer()
end

local MUZZLE_NAMES = { "muzzle", "muzzle_flash", "muzzle_flash1", "muzzleflash", "1" }

local function muzzleId(ent)
    local model = ent:GetModel()
    if not model then return 0 end
    local id = W.muzzleIds[model]
    if id then return id end
    id = 0
    for _, name in ipairs(MUZZLE_NAMES) do
        id = ent:LookupAttachment(name)
        if id > 0 then break end
    end
    if id <= 0 and #(ent:GetAttachments() or {}) > 0 then id = 1 end
    W.muzzleIds[model] = id
    return id
end

--- Position and angle of an attachment by id or name, or nil.
function W.Attachment(ent, which)
    if not IsValid(ent) then return end
    local id = isnumber(which) and which or isstring(which) and ent:LookupAttachment(which) or muzzleId(ent)
    if id <= 0 then return end
    local point = ent:GetAttachment(id)
    if point then return point.Pos, point.Ang end
end

-- A world model with no attachments: the far end of its box along the aim.
local function modelTip(wep, aim)
    local mins, maxs = wep:GetModelRenderBounds()
    local forward = wep:WorldToLocal(wep:GetPos() + aim)
    local x = forward.x > 0 and maxs.x or mins.x
    local y = forward.y > 0 and maxs.y or mins.y
    local z = (mins.z + maxs.z) / 2
    if math.abs(forward.x) >= math.abs(forward.y) then y = (mins.y + maxs.y) / 2 else x = (mins.x + maxs.x) / 2 end
    return wep:LocalToWorld(Vector(x, y, z))
end

local function aimOf(owner)
    if owner:IsPlayer() then return owner:GetAimVector() end
    return owner:EyeAngles():Forward()
end
W.AimOf = aimOf

local VIEWMODEL_REACH = 200

--- Finds the muzzle of whatever fired. Returns pos, ang.
-- wep may be a weapon or the shooter itself (turrets and other machines).
function W.Muzzle(wep, shot)
    local owner = wep:GetOwner()
    local carried = IsValid(owner)
    local first = carried and owner:IsPlayer() and W.InFirstPerson(owner)
    local adapter = wep:IsWeapon() and W.AdapterFor(wep)

    local pos, ang
    if adapter and adapter.muzzle then
        pos, ang = U.CallForeign(adapter.id .. " muzzle", adapter.muzzle, wep, first, shot or {})
    end
    if not pos then
        local source = first and owner:GetViewModel() or wep
        pos, ang = W.Attachment(source, shot and shot.attachment)
        if not pos then pos, ang = W.Attachment(source) end
    end
    -- A network update can move the viewmodel to an old position until the next
    -- frame poses it again. The eye line stands in until then.
    if first and pos and pos:DistToSqr(owner:EyePos()) > VIEWMODEL_REACH * VIEWMODEL_REACH then
        local forward = owner:EyeAngles()
        return owner:EyePos() + forward:Forward() * 32 + forward:Right() * 6 - forward:Up() * 6, forward, first
    end
    if pos or not carried then return pos or wep:WorldSpaceCenter(), ang or wep:GetAngles(), first end

    local aim = aimOf(owner)
    return modelTip(wep, aim), aim:Angle(), first
end

-- A hull, so a light that nears a wall stops short of it instead of jumping back.
local CLEARANCE = Vector(6, 6, 6)
local wallResult = {}
local wallTrace = { mins = -CLEARANCE, maxs = CLEARANCE, mask = MASK_SOLID_BRUSHONLY, output = wallResult }

--- Keeps a held light on the holder's side of walls. The model may poke through
-- one, but a light behind the surface would light nothing the holder can see.
function W.ClearOfWalls(eye, pos)
    wallTrace.start, wallTrace.endpos = eye, pos
    util.TraceHull(wallTrace)
    if not wallResult.Hit or wallResult.StartSolid then return pos end
    return Vector(wallResult.HitPos)
end

function W.IsSuppressed(wep, shot)
    local adapter = W.AdapterFor(wep)
    return adapter and adapter.suppressed and U.CallForeign(adapter.id .. " suppressor", adapter.suppressed, wep, shot or {}) or false
end

--- Runs fn while the weapon's own DynamicLight calls go nowhere.
-- Returns the colour the weapon asked for. Only this call is affected.
function W.CaptureLight(fn, ...)
    if not BLR.Muzzle.cfg.replaceDuplicates.value then
        fn(...)
        return
    end
    local real, asked = DynamicLight, nil
    DynamicLight = function()
        asked = {}
        return asked
    end
    local ok, err = pcall(fn, ...)
    DynamicLight = real
    if not ok then error(err, 0) end
    if not asked then return end
    local r, g, b = asked.r or asked.R, asked.g or asked.G, asked.b or asked.B
    if r and g and b and r + g + b > 0 then return Color(r, g, b) end
end
