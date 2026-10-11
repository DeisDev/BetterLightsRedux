-- FA:S 2.0. The shooter's own view runs SWEP:CreateMuzzle; everyone else gets
-- the fas2_ef_muzzleflash effect.

local W = BLR.Weapons

BLR.RegisterWeaponBase({
    id = "fas2", name = "FA:S 2.0",
    bases = { "fas2_base", "fas2_base_shotgun" },
    effects = { "^fas2_ef_muzzleflash$" },
    effectsSkipFirstPerson = true,
    defaultLight = Color(255, 218, 74),
    methods = {
        CreateMuzzle = function() return {} end,
    },
    muzzle = function(wep, first)
        local model = first and wep.Wep or wep.W_Wep
        if not first then return W.Attachment(IsValid(model) and model or wep, "muzzle") end
        return W.Attachment(model, wep.dt.Suppressed and "muzzle_suppressor" or wep.MuzzleName or "muzzle")
    end,
    suppressed = function(wep) return wep.dt and wep.dt.Suppressed end,
})
