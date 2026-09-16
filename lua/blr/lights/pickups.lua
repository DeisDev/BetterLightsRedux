local function pickup(id, classes, color, size, enabled)
    BLR.RegisterGlow({
        id = id, section = "pickups", classes = classes, color = color, size = size, intensity = 0.7, priority = 0.6, enabled = enabled,
        state = function(ent) return not ent:GetNoDraw() and not ent:GetOwner():IsValid() end,
    })
end

pickup("battery", { "item_battery" }, Color(110, 190, 255), 60)
pickup("health_vial", { "item_healthvial" }, Color(150, 255, 150), 50)
pickup("health_kit", { "item_healthkit" }, Color(150, 255, 150), 60)
pickup("ammo_pulse", { "item_ammo_ar2", "item_ammo_ar2_large" }, Color(110, 190, 255), 45)
pickup("ammo_combine_ball", { "item_ammo_ar2_altfire" }, Color(110, 190, 255), 55)
pickup("ammo_crossbow", { "item_ammo_crossbow" }, Color(255, 140, 40), 45)

-- Plain boxes with nothing on them that glows, so these start switched off.
local PLAIN = Color(235, 235, 225)
pickup("ammo_pistol", { "item_ammo_pistol", "item_ammo_pistol_large" }, PLAIN, 35, false)
pickup("ammo_smg", { "item_ammo_smg1", "item_ammo_smg1_large" }, PLAIN, 35, false)
pickup("ammo_smg_grenade", { "item_ammo_smg1_grenade" }, PLAIN, 35, false)
pickup("ammo_357", { "item_ammo_357", "item_ammo_357_large" }, PLAIN, 35, false)
pickup("ammo_buckshot", { "item_box_buckshot" }, PLAIN, 35, false)
pickup("ammo_rpg", { "item_rpg_round" }, PLAIN, 35, false)
