-- Machines that fire without a weapon entity.

BLR.Weapons.EntityMuzzles = {
    npc_turret_floor = "eyes",
    npc_turret_ceiling = "eyes",
    npc_strider = "MiniGun",
    npc_helicopter = "Muzzle",
    npc_combinegunship = "muzzle",
    npc_hunter = "MiniGunBase",
    prop_vehicle_airboat = "muzzle",
    prop_vehicle_jeep = "muzzle",
    prop_vehicle_apc = "muzzle",
}

-- These fire Combine energy rounds, so they use the pulse colour.
BLR.Weapons.PulseEntities = BLR.Util.Set("npc_turret_floor", "npc_turret_ceiling", "npc_strider", "npc_helicopter", "npc_combinegunship", "npc_hunter", "prop_vehicle_airboat", "prop_vehicle_apc")
