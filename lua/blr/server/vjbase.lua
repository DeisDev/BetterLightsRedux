-- VJ Base spawns a light entity on the server for every shot. Clients running
-- this addon light the shot themselves, so the extra one is switched off.

local cfg = BLR.Muzzle.cfg

local function apply()
    local base = weapons.GetStored("weapon_vj_base")
    if not base then return end
    if base.BLRStockLight == nil then base.BLRStockLight = base.PrimaryEffects_SpawnDynamicLight or false end
    local replace = BLR.Active() and cfg.enabled.value and cfg.replaceDuplicates.value
    base.PrimaryEffects_SpawnDynamicLight = not replace and base.BLRStockLight
end

hook.Add("InitPostEntity", "BLR_VJBase", apply)
hook.Add("BLR_SettingChanged", "BLR_VJBase", apply)
