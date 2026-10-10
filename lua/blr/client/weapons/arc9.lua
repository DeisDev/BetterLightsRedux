-- ARC9. Every shot plays arc9_muzzleeffect, or the weapon's own MuzzleEffect.
-- SurfaceProp carries the shot number for guns with two barrels.

local W = BLR.Weapons

local function lightSlot(wep)
    if not wep.GetSubSlotList then return end
    for _, slot in ipairs(wep:GetSubSlotList()) do
        local att = slot.Installed and wep:GetFinalAttTable(slot)
        if att and att.Flashlight and (tonumber(att.FlashlightBrightness) or 1) > 0 then return slot, att end
    end
end

BLR.RegisterWeaponBase({
    id = "arc9", name = "ARC9",
    bases = { "arc9_base" },
    effects = { "^arc9_muzzleeffect$" },
    muzzle = function(wep, first, shot)
        local id = shot.attachment or 1
        if not first and not (wep.ShouldTPIK and wep:ShouldTPIK()) then id = 1 end
        return W.Attachment(wep:GetMuzzleDevice(not first, shot.surface or 0), id)
    end,
    suppressed = function(wep)
        return wep:GetProcessedValue("Silencer", true) or wep:GetProcessedValue("NoFlash", true)
    end,
    silent = function(wep)
        return wep:GetProcessedValue("Throwable", true) or wep:GetProcessedValue("PrimaryBash", true)
    end,
    flashOff = function(wep) return wep:GetProcessedValue("NoMuzzleEffect", true) end,
    defaultLight = Color(244, 209, 66),
    flashlight = function(wep, first)
        local slot, att = lightSlot(wep)
        local model = slot and (first and slot.VModel or slot.WModel)
        if not IsValid(model) then return end
        local id = tonumber(att.FlashlightAttachment)
        local pos, ang
        if id then pos, ang = W.Attachment(model, id) end
        if not pos then return model:GetPos(), model:GetAngles() end
        ang:RotateAroundAxis(ang:Up(), 90)
        return pos, ang
    end,
    stopFlashlight = function(wep) if wep.KillFlashlights then wep:KillFlashlights() end end,
    flashlightMethods = { "CreateFlashlights", "DrawFlashlightsVM", "DrawFlashlightsWM" },
})
