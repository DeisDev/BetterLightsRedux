-- Customizable Weaponry 2.x. The shooter's own view runs SWEP:CreateMuzzle;
-- everyone else gets the cw_muzzleflash effect.

local W = BLR.Weapons

BLR.RegisterWeaponBase({
    id = "cw2", name = "Customizable Weaponry 2",
    bases = { "cw_base" },
    effects = { "^cw_muzzleflash$" },
    effectsSkipFirstPerson = true,
    defaultLight = Color(255, 218, 74),
    methods = {
        CreateMuzzle = function() return {} end,
    },
    muzzle = function(wep, first)
        if first then
            local model = IsValid(wep.CW_VM) and wep.CW_VM or wep:GetOwner():GetViewModel()
            return W.Attachment(model, wep.MuzzleAttachmentName or wep.MuzzleAttachment)
        end
        local model = wep.getMuzzleModel and wep:getMuzzleModel() or wep.WMEnt
        return W.Attachment(IsValid(model) and model or wep, wep.WorldMuzzleAttachmentID)
    end,
    suppressed = function(wep) return wep.dt and wep.dt.Suppressed end,
    silent = function(wep)
        return weapons.IsBasedOn(wep:GetClass(), "cw_melee_base") or weapons.IsBasedOn(wep:GetClass(), "cw_grenade_base")
    end,
})
