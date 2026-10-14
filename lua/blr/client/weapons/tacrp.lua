-- Tactical RP Weapons. Every shot plays tacrp_muzzleeffect; HitBox holds the
-- world model's attachment.

local W = BLR.Weapons

BLR.RegisterWeaponBase({
    id = "tacrp", name = "Tactical RP Weapons",
    bases = { "tacrp_base" },
    effects = { "^tacrp_muzzleeffect$" },
    muzzle = function(wep, first, shot)
        local id = first and shot.attachment or shot.hitbox or 1
        return W.Attachment(wep:GetMuzzleDevice(not first, id), id)
    end,
    suppressed = function(wep) return wep:GetValue("Silencer") end,
    silent = function(wep) return wep:GetValue("PrimaryMelee") or wep:GetValue("PrimaryGrenade") end,
    flashlight = function(wep, first)
        if not (wep.GetTactical and wep:GetTactical() and wep:GetValue("Flashlight")) then return end
        for _, slot in pairs(wep.Attachments or {}) do
            local model = first and slot.VModel or slot.WModel
            if slot.Installed and IsValid(model) then
                local pos, ang = W.Attachment(model, 1)
                if pos then return pos, ang end
            end
        end
        return W.Attachment(first and wep:GetOwner():GetViewModel() or wep)
    end,
    stopFlashlight = function(wep) if wep.KillFlashlights then wep:KillFlashlights() end end,
    flashlightMethods = { "CreateFlashlights", "DrawFlashlightsVM", "DrawFlashlightsWM" },
})
