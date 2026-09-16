BLR.RegisterGlow({
    id = "fire", section = "fire",
    classes = { "entityflame", "env_fire", "class C_EntityFlame", "class C_FireSmoke", "_firesmoke" },
    color = Color(255, 150, 58), size = 260, intensity = 9, flicker = 0.45, priority = 1.5,
    anchors = { { offset = Vector(0, 0, 14), world = true } },
    state = function(ent)
        -- Flames ride on what they burn, so the light sits inside the burning thing.
        return not ent:IsEffectActive(EF_NODRAW)
    end,
})
