-- Tells clients about shots they have no way to see: machines and scripted
-- weapons that fire bullets without ticking the engine's muzzle counter.

local fired = {}

--- Reports a shot the engine never sees, for addons that replace bullets.
-- shooter is the player, NPC or machine that fired. Works from any number of
-- pellets: one shooter makes at most one flash per tick.
function BLR.ReportShot(shooter)
    if not (IsValid(shooter) and BLR.Active()) then return end
    local wep = shooter.GetActiveWeapon and shooter:GetActiveWeapon()
    fired[shooter] = IsValid(wep) and wep or shooter
end

hook.Add("PostEntityFireBullets", "BLR_Shots", function(shooter)
    -- Pellets of one shot arrive together.
    if fired[shooter] == nil then BLR.ReportShot(shooter) end
end)

-- Melee weapons that swing with bullets announce a short range up front.
hook.Add("EntityFireBullets", "BLR_Shots", function(shooter, data)
    if (data.Distance or 56756) <= 256 and not fired[shooter] then fired[shooter] = false end
end)

local lastParity = setmetatable({}, { __mode = "k" })

hook.Add("Tick", "BLR_Shots", function()
    if next(fired) == nil then return end
    for shooter, source in pairs(fired) do
        if source and IsValid(shooter) and IsValid(source) then
            local parity = source:GetInternalVariable("m_nMuzzleFlashParity")
            -- Unchanged since the previous shot: the engine never announced this one.
            if (lastParity[source] or 0) == parity then
                net.Start("blr_shot", true)
                net.WriteEntity(shooter)
                net.SendPVS(shooter:GetPos())
            end
            lastParity[source] = parity
        end
    end
    fired = {}
end)

-- Effects whose only trace is a server-side sound.
local EVENTS = {
    ["weapon_stunstick.melee_hit"] = "stunstick",
    ["weapon_stunstick.melee_hitworld"] = "stunstick",
}

hook.Add("EntityEmitSound", "BLR_Shots", function(data)
    local flash = data.OriginalSoundName and EVENTS[string.lower(data.OriginalSoundName)]
    if not flash or not IsValid(data.Entity) then return end
    local owner = data.Entity:IsWeapon() and data.Entity:GetOwner() or data.Entity
    local pos = data.Pos or data.Entity:GetPos()
    if IsValid(owner) and (owner:IsPlayer() or owner:IsNPC()) then
        local from = owner:GetShootPos()
        pos = util.TraceHull({
            start = from, endpos = from + owner:GetAimVector() * 80, filter = owner,
            mins = Vector(-8, -8, -8), maxs = Vector(8, 8, 8), mask = MASK_SHOT_HULL,
        }).HitPos
    end
    net.Start("blr_event", true)
    net.WriteString(flash)
    net.WriteVector(pos)
    net.SendPVS(pos)
end)
