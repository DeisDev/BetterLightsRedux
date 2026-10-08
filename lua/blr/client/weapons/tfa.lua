-- TFA Base. Every shot plays one tfa_muzzleflash_* effect carrying the weapon
-- and attachment (weapons/tfa_gun_base/common/effects.lua).

local W = BLR.Weapons

local function stat(wep, name)
    return wep.GetStatL and wep:GetStatL(name)
end

local function elementModel(wep, first)
    local name = stat(wep, first and "Flashlight_VElement" or "Flashlight_WElement") or stat(wep, "Flashlight_Element")
    local elements = name and wep:GetStatRaw(first and "ViewModelElements" or "WorldModelElements", TFA.LatestDataVersion)
    local element = elements and elements[name]
    return element and element.curmodel
end

BLR.RegisterWeaponBase({
    id = "tfa", name = "TFA Base",
    bases = { "tfa_gun_base", "tfa_melee_base" },
    effects = { "^tfa_muzzleflash" },
    defaultLight = Color(255, 225, 128),
    muzzle = function(wep, first, shot)
        local model = first and wep.OwnerViewModel or wep
        return W.Attachment(model, shot.attachment or (wep.GetMuzzleAttachment and wep:GetMuzzleAttachment()))
    end,
    suppressed = function(wep, shot) return shot.effect == "tfa_muzzleflash_silenced" or wep.GetSilenced and wep:GetSilenced() end,
    silent = function(wep) return wep.IsMelee or wep.IsKnife or wep.IsGrenade end,
    flashOff = function(wep)
        return wep.GetStatL and not wep:GetStatL("Primary.MuzzleFlashEnabled", wep:GetStatL("MuzzleFlashEnabled"))
    end,
    flashlight = function(wep, first)
        if not (wep.GetFlashlightEnabled and wep:GetFlashlightEnabled()) then return end
        local model = elementModel(wep, first)
        if not IsValid(model) then model = first and wep.OwnerViewModel or wep end
        local name = stat(wep, first and "FlashlightAttachmentName" or "FlashlightAttachmentNameWorld") or stat(wep, "FlashlightAttachmentName")
        local id = stat(wep, first and "FlashlightAttachment" or "FlashlightAttachmentWorld") or stat(wep, "FlashlightAttachment")
        return W.Attachment(model, name or tonumber(id))
    end,
    stopFlashlight = function(wep) if wep.CleanFlashlight then wep:CleanFlashlight() end end,
    flashlightMethods = { "DrawFlashlight" },
})
