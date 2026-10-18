-- Draconic Base. SWEP:DoMuzzleFlash draws its light but skips some predicted
-- shots, so it is wrapped only to replace that light. The bullets count shots.

local W = BLR.Weapons

BLR.RegisterWeaponBase({
    id = "draconic", name = "Draconic Base",
    bases = { "draconic_base" },
    methods = {
        DoMuzzleFlash = function() return false end,
    },
    muzzle = function(wep, first)
        local muzzle = wep.Muzzles and wep.GetCurrentMuzzle and wep.Muzzles[wep:GetCurrentMuzzle()]
        return W.Attachment(first and wep:GetOwner():GetViewModel() or wep, muzzle and muzzle[1])
    end,
    flashOff = function(wep) return wep.PreventMuzzleFlash end,
})
