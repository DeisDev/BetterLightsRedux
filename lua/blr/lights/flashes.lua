local function flash(def)
    def.page = "effects"
    BLR.RegisterFlash(def)
end

flash({ id = "explosion", section = "explosions", color = Color(255, 205, 130), size = 780, intensity = 15, duration = 0.65, curve = "blast", cools = true })
flash({ id = "energy_blast", section = "explosions", color = Color(170, 215, 255), size = 620, intensity = 10, duration = 0.8, curve = "blast" })
flash({ id = "flechette_blast", section = "explosions", color = Color(80, 230, 255), size = 260, intensity = 6, duration = 0.35, curve = "blast" })
flash({ id = "acid", section = "explosions", color = Color(180, 255, 120), size = 160, intensity = 2, duration = 0.8, curve = "linger" })

flash({
    id = "impact", section = "impacts", color = Color(255, 178, 92), size = 110, intensity = 1.6, duration = 0.09, curve = "spark", cools = true,
    settings = { all_surfaces = { default = false } },
})
flash({ id = "impact_pulse", section = "impacts", color = Color(110, 190, 255), size = 130, intensity = 2, duration = 0.12, curve = "spark" })
flash({ id = "stunstick", section = "impacts", color = Color(130, 195, 255), size = 200, intensity = 4, duration = 0.14, curve = "spark" })
flash({ id = "launch", section = "launches", color = Color(255, 176, 98), size = 380, intensity = 6, duration = 0.16, curve = "blast", cools = true })
