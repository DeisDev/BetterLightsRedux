-- ArcCW. Every shot plays arccw_muzzleeffect with the weapon as its entity.

local W = BLR.Weapons

local function lightSlot(wep, first)
    for slot, data in pairs(wep.Attachments or {}) do
        if wep:GetBuff_Stat("Flashlight", slot) then
            local element = first and data.VElement or data.WElement
            return element and element.Model, wep:GetBuff_Stat("FlashlightBone", slot) or "laser"
        end
    end
end

BLR.RegisterWeaponBase({
    id = "arccw", name = "ArcCW",
    bases = { "arccw_base" },
    effects = { "^arccw_muzzleeffect$" },
    defaultLight = Color(244, 209, 66),
    muzzle = function(wep, first, shot)
        local model = wep.GetMuzzleDevice and wep:GetMuzzleDevice(not first)
        return W.Attachment(model, first and shot.attachment or 1)
    end,
    suppressed = function(wep)
        return wep.NoFlash or wep:GetBuff_Override("Silencer") or wep:GetBuff_Override("FlashHider")
    end,
    silent = function(wep) return wep.PrimaryBash or wep.Throwing end,
    flashlight = function(wep, first)
        if not wep.GetBuff_Stat then return end
        local model, bone = lightSlot(wep, first)
        if not IsValid(model) then return end
        local pos, ang = W.Attachment(model, bone)
        if not pos then pos, ang = W.Attachment(model, "muzzle") end
        if not pos then return model:GetPos(), wep:GetOwner():EyeAngles() end
        ang:RotateAroundAxis(ang:Up(), 90)
        return pos, ang
    end,
    stopFlashlight = function(wep) if wep.KillFlashlightsVM then wep:KillFlashlightsVM() end end,
    flashlightMethods = { "CreateFlashlightsVM", "DrawFlashlightsVM", "DrawFlashlightsWM" },
})
