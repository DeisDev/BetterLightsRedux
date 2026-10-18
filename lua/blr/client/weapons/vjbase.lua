-- VJ Base weapons. Each shot calls owner:MuzzleFlash(), which the engine counter
-- reports, and players also get the VJ_MuzzleFlash_Player effect.

local W = BLR.Weapons

BLR.RegisterWeaponBase({
    id = "vjbase", name = "VJ Base",
    bases = { "weapon_vj_base" },
    effects = { "^vj_muzzleflash_player$" },
    muzzle = function(wep, first, shot)
        local which = shot.attachment
        if not which or which == 0 then which = wep.PrimaryEffects_MuzzleAttachment end
        return W.Attachment(first and wep:GetOwner():GetViewModel() or wep, which)
    end,
    silent = function(wep) return wep.IsMeleeWeapon end,
    flashOff = function(wep)
        return not wep.PrimaryEffects_MuzzleFlash or not GetConVar("vj_wep_muzzleflash"):GetBool()
    end,
})
