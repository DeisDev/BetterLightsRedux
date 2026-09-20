-- Weapons that are lit up by design. The light follows the viewmodel in first
-- person, the world model on other players, and the weapon itself when dropped.

local GRAVITY_ANCHOR = { { weapon = true, attachment = "core", alternatives = { "muzzle" } } }
local MUZZLE_ANCHOR = { { weapon = true, attachment = "muzzle" } }

local function held(def)
    def.section = "weapons"
    local state = def.state
    def.state = function(wep, cfg, light)
        local owner = wep:GetOwner()
        if owner:IsValid() then
            if not owner.GetActiveWeapon or owner:GetActiveWeapon() ~= wep then return false end
        elseif not cfg.dropped.value then
            return false
        end
        if state then return state(wep, cfg, light, owner) end
        return true
    end
    def.settings = def.settings or {}
    def.settings.dropped = { default = true }
    BLR.RegisterGlow(def)
end

held({
    id = "physgun", classes = { "weapon_physgun" }, size = 70, anchors = MUZZLE_ANCHOR, color = Color(70, 130, 255), intensity = 1,
    settings = { weapon_color = { default = true } },
    state = function(_, cfg, light, owner)
        light.tint = cfg.weapon_color.value and owner:IsPlayer() and owner:GetWeaponColor() or nil
        return true
    end,
})

held({
    id = "gravity_gun", classes = { "weapon_physcannon" }, size = 70, anchors = GRAVITY_ANCHOR,
    main = "normal", colors = { normal = Color(255, 140, 40), super = Color(40, 140, 255) },
    -- The supercharged gravity gun is the same weapon with its second skin.
    state = function(wep) return wep:GetSkin() == 1 and "super" or "normal" end,
})

held({ id = "tool_gun", classes = { "gmod_tool" }, size = 50, anchors = MUZZLE_ANCHOR, color = Color(225, 240, 255), intensity = 0.7 })

held({
    id = "crossbow", classes = { "weapon_crossbow" }, size = 50, anchors = MUZZLE_ANCHOR, color = Color(255, 140, 40), intensity = 0.8,
    settings = { require_loaded = { default = true } },
    state = function(wep, cfg, _, owner)
        return not cfg.require_loaded.value or not owner:IsValid() or wep:Clip1() ~= 0
    end,
})

held({ id = "rpg", classes = { "weapon_rpg" }, size = 34, anchors = MUZZLE_ANCHOR, color = Color(255, 60, 60), intensity = 0.7 })
held({ id = "pulse_rifle", classes = { "weapon_ar2" }, size = 30, anchors = MUZZLE_ANCHOR, color = Color(110, 190, 255), intensity = 0.4, enabled = false })
held({ id = "stunstick_held", classes = { "weapon_stunstick" }, size = 40, anchors = { { weapon = true, attachment = "1" } }, color = Color(130, 195, 255), intensity = 0.4, enabled = false })
held({ id = "medkit", classes = { "weapon_medkit" }, size = 40, anchors = { { weapon = true } }, color = Color(150, 255, 150), intensity = 0.5 })
held({ id = "bugbait", classes = { "weapon_bugbait" }, size = 36, anchors = { { weapon = true } }, color = Color(170, 230, 110), intensity = 0.4 })
