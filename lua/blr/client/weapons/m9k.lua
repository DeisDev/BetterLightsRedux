-- M9K and other weapons on Generic Default's base. They call
-- Owner:MuzzleFlash(), which the engine counter already reports.

-- These have a suppressor built in, which M9K doesn't record anywhere.
local INTEGRAL = BLR.Util.Set("m9k_mp5sd", "m9k_val", "m9k_honeybadger", "m9k_mp7")

BLR.RegisterWeaponBase({
    id = "m9k", name = "M9K",
    bases = { "bobs_gun_base", "bobs_scoped_base", "bobs_shotty_base" },
    prefixes = { "m9k_" },
    suppressed = function(wep) return INTEGRAL[wep:GetClass()] or wep:GetNW2Bool("BLR_Silenced", wep.Silenced) end,
    silent = function(wep) return not wep.Primary or not wep.Primary.Sound or wep:GetHoldType() == "knife" end,
})
