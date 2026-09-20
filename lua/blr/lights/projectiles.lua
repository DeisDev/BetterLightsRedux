local function glow(def)
    def.section = "projectiles"
    BLR.RegisterGlow(def)
end

glow({
    id = "crossbow_bolt", classes = { "crossbow_bolt" }, size = 220, color = Color(255, 140, 40), intensity = 1.5,
})

glow({
    id = "rocket", classes = { "rpg_missile", "tfa_exp_rocket", "apc_missile" }, size = 340, intensity = 5, color = Color(255, 170, 60), flicker = 0.25, priority = 1.5,
    anchors = { { offset = Vector(-12, 0, 0) } },
})

glow({
    id = "grenade", classes = { "npc_grenade_frag" }, size = 90, intensity = 1.2, color = Color(255, 40, 40),
    -- The fuse light: a sprite the grenade switches on when it blinks.
    state = function(ent)
        local r = BLR.Glows.SpriteColor(ent)
        return r ~= nil or #ent:GetChildren() == 0
    end,
})

glow({
    id = "satchel", classes = { "npc_satchel", "npc_tripmine" }, size = 60, color = Color(255, 40, 40), intensity = 0.8,
})

glow({
    id = "smg_grenade", classes = { "grenade_ar2" }, size = 90, color = Color(255, 170, 90), intensity = 1, enabled = false,
})

glow({
    id = "flechette", classes = { "hunter_flechette" }, size = 90, intensity = 2, color = Color(0, 235, 255),
})

glow({
    id = "magnusson", classes = { "weapon_striderbuster" }, size = 130, color = Color(130, 180, 255),
})
