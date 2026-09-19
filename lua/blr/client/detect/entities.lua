-- Flashes tied to entities appearing or going away, plus the few events only
-- the server can see.

local W = BLR.Weapons
local M = BLR.Muzzle

-- Projectiles whose launcher doesn't tick the muzzle counter.
local LAUNCHES = {
    rpg_missile = "launch",
    grenade_ar2 = "launch",
}

-- Entities that go out in a flash without the engine's explosion effect.
local ENDINGS = {
    hunter_flechette = "flechette_blast",
    grenade_spit = "acid",
    weapon_striderbuster = "energy_blast",
    prop_combine_ball = "energy_blast",
}

local LAUNCH_RANGE = 160
local cleaning = false

hook.Add("PreCleanupMap", "BLR_Entities", function() cleaning = true end)
hook.Add("PostCleanupMap", "BLR_Entities", function() cleaning = false end)

local function onLaunch(ent, flash)
    local owner = ent:GetOwner()
    if not IsValid(owner) or not BLR.Active() or not M.cfg.enabled.value then return end
    local wep = owner.GetActiveWeapon and owner:GetActiveWeapon()
    local source = IsValid(wep) and wep or owner
    local pos = W.Muzzle(source, { attachment = source == owner and W.EntityMuzzles[owner:GetClass()] or nil })
    -- A rocket that merely came into view is nowhere near its launcher.
    if pos:DistToSqr(ent:GetPos()) > LAUNCH_RANGE * LAUNCH_RANGE then return end
    BLR.EmitFlash(flash, pos)
end

hook.Add("OnEntityCreated", "BLR_Entities", function(ent)
    local flash = LAUNCHES[ent:GetClass()]
    -- Owner and position arrive with the first network update, one tick later.
    if flash then timer.Simple(0, function() if IsValid(ent) then onLaunch(ent, flash) end end) end
end)

hook.Add("EntityRemoved", "BLR_Entities", function(ent, fullUpdate)
    if fullUpdate or cleaning then return end
    local flash = ENDINGS[ent:GetClass()]
    if flash and not ent:IsDormant() then BLR.EmitFlash(flash, ent:WorldSpaceCenter()) end
end)

net.Receive("blr_event", function()
    local id = net.ReadString()
    local pos = net.ReadVector()
    if BLR.FlashTypes[id] then BLR.EmitFlash(id, pos) end
end)
