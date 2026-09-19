local function glow(def)
    def.section = "creatures"
    BLR.RegisterGlow(def)
end

glow({
    id = "antlion_grub", classes = { "npc_antlion_grub" }, size = 80, color = Color(120, 255, 120), flicker = 0.1,
    anchors = { { attachment = "glow" } },
})

glow({
    id = "antlion_grub_squashed", classes = { "prop_ragdoll", "class C_ClientRagdoll", "npc_antlion_grub" }, size = 42, color = Color(120, 255, 120),
    -- Only ragdolls and grubs already wearing the squashed model count.
    state = function(ent) return ent:GetModel() == "models/antlion_grub_squashed.mdl", 0.4 end,
})

glow({
    id = "antlion_worker", classes = { "npc_antlion" }, size = 120, color = Color(180, 240, 120), ragdoll = true,
    state = function(ent) return string.lower(ent:GetModel() or "") == "models/antlion_worker.mdl" end,
})

glow({
    id = "antlion_guardian", classes = { "npc_antlionguard" }, size = 190, color = Color(120, 255, 140), ragdoll = true, flicker = 0.1,
    anchors = { { attachment = "attach_glow1" }, { attachment = "attach_glow2" } },
    -- The cavern breed is the only guard that uses a second skin.
    state = function(ent) return ent:GetSkin() == 1 end,
})

glow({
    id = "antlion_spit", classes = { "grenade_spit" }, size = 110, color = Color(120, 255, 140),
})

glow({
    id = "vortigaunt", classes = { "npc_vortigaunt" }, size = 45, color = Color(255, 90, 60), ragdoll = true, intensity = 0.8,
    anchors = { { attachment = "eyes", offset = Vector(3, 0, 0) } },
})

glow({
    id = "dog", classes = { "npc_dog" }, size = 70, color = Color(255, 60, 60),
    anchors = { { attachment = "eyes", offset = Vector(4, 0, 0) } },
})

glow({
    id = "player_eyes", classes = { "player" }, size = 40, color = Color(95, 150, 255), enabled = false,
    settings = {
        own = { default = false },
        player_color = { default = false },
        combine_only = { default = true },
    },
    anchors = { { attachment = "eyes", offset = Vector(5, 0, 0) } },
    state = function(ply, cfg, light)
        if not ply:Alive() or ply:GetNoDraw() then return false end
        if ply == LocalPlayer() and not (cfg.own.value and ply:ShouldDrawLocalPlayer()) then return false end
        local model = string.lower(ply:GetModel() or "")
        if cfg.combine_only.value and not string.find(model, "combine", 1, true) and not string.find(model, "police", 1, true) then return false end
        light.tint = cfg.player_color.value and ply:GetPlayerColor() or nil
        return true
    end,
})
