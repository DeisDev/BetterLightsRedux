-- Many Combine machines already show their state with a glow sprite. Those
-- lights copy the sprite's colour, so they always agree with what is drawn.

local function glow(def)
    def.section = "combine"
    BLR.RegisterGlow(def)
end

glow({
    id = "combine_soldier", classes = { "npc_combine_s" }, size = 44,
    main = "standard",
    colors = {
        standard = Color(95, 150, 255), shotgunner = Color(255, 155, 48), elite = Color(255, 72, 72),
        prison = Color(255, 220, 70), prison_shotgunner = Color(255, 72, 72),
    },
    anchors = { { attachment = "eyes", offset = Vector(5, 0, 0) } },
    ragdoll = true,
    state = function(ent)
        local model = string.lower(ent:GetModel() or "")
        if string.find(model, "super_soldier", 1, true) then return "elite" end
        local shotgunner = ent:GetSkin() == 1
        if string.find(model, "prisonguard", 1, true) then
            return shotgunner and "prison_shotgunner" or "prison"
        end
        return shotgunner and "shotgunner" or "standard"
    end,
})

glow({
    id = "manhack", classes = { "npc_manhack" }, size = 80,
    main = "hostile", colors = { hostile = Color(255, 60, 60), hacked = Color(60, 255, 60) },
    anchors = { { attachment = "Eye" } },
    state = function(ent)
        if ent:GetNW2Bool("blr_hacked") then return "hacked" end
        local r, g = BLR.Glows.SpriteColor(ent)
        return r and g > r and "hacked" or "hostile"
    end,
})

glow({
    id = "rollermine", classes = { "npc_rollermine" }, size = 120, flicker = 0,
    main = "idle", colors = { idle = Color(110, 190, 255), hacked = Color(255, 220, 60), unstable = Color(255, 80, 80) },
    state = function(ent)
        -- The mine swaps to roller_spikes.mdl while it is open.
        local open = string.find(string.lower(ent:GetModel() or ""), "spikes", 1, true)
        local skin = ent:GetSkin()
        local color = skin == 2 and "unstable" or (skin == 1 or ent:GetNW2Bool("blr_hacked")) and "hacked" or "idle"
        return color, open and 2.5 or 1, open and 1.5 or 1
    end,
})

glow({
    id = "combine_mine", classes = { "combine_mine" }, size = 140, flicker = 0.12,
    main = "idle", colors = { idle = Color(90, 180, 255), alert = Color(255, 60, 60), resistance = Color(60, 255, 100) },
    settings = { idle_glow = { default = true } },
    anchors = { { offset = Vector(0, 0, 12) } },
    state = function(ent, cfg)
        local r, g, b = BLR.Glows.SpriteColor(ent)
        if r and r > g and r > b then return "alert", 2 end
        if r and g > b then return "resistance", 1.5 end
        if r then return "idle" end
        -- Without a lit sprite the mine is armed and waiting; skin 1 is the resistance version.
        if not cfg.idle_glow.value then return false end
        return ent:GetSkin() == 1 and "resistance" or "idle", 0.5, 0.6
    end,
})

glow({
    id = "turret", classes = { "npc_turret_floor", "npc_turret_ceiling", "npc_combine_camera" }, size = 90,
    main = "calm", colors = { calm = Color(70, 255, 90), searching = Color(255, 150, 40), alert = Color(255, 60, 50) },
    anchors = { { attachment = "light" } },
    state = function(ent)
        local r, g = BLR.Glows.SpriteColor(ent)
        if not r then return false end
        if g > r then return "calm", 0.7 end
        return g > 90 and "searching" or "alert"
    end,
})

glow({
    id = "scanner", classes = { "npc_cscanner", "npc_clawscanner" }, size = 80,
    color = Color(200, 230, 255),
    anchors = { { attachment = "eyes", alternatives = { "eye", "light" } } },
})

glow({
    id = "hunter", classes = { "npc_hunter" }, size = 60, color = Color(30, 230, 255),
    anchors = { { attachment = "top_eye", offset = Vector(3, 0, 0) }, { attachment = "bottom_eye", offset = Vector(3, 0, 0) } },
    ragdoll = true,
})

glow({
    id = "combine_ball", classes = { "prop_combine_ball" }, size = 340, intensity = 4, color = Color(80, 180, 255), priority = 1.5,
})

glow({
    id = "helicopter_bomb", classes = { "grenade_helicopter" }, size = 160, intensity = 2, color = Color(255, 60, 60), flicker = 0.25,
})

glow({ id = "health_charger", section = "combine", classes = { "item_healthcharger" }, size = 80, color = Color(110, 190, 255), anchors = { { offset = Vector(8, 0, 0) } } })
glow({ id = "suit_charger", section = "combine", classes = { "item_suitcharger" }, size = 80, color = Color(255, 180, 80), anchors = { { offset = Vector(8, 0, 0) } } })
