-- Weapon lights for Combine troops. Off by default: each one costs a projector.

local F = BLR.Flashlight
local W = BLR.Weapons
local cfg = F.cfg
local CLASSES = BLR.Util.Set("npc_combine_s", "npc_metropolice")
local COLOR = Color(225, 238, 255)
local lights = {}

local function update(self)
    local npc, beam = self.npc, self.beam
    local on = IsValid(npc) and cfg.npcs.value and cfg.enabled.value and not npc:IsDormant()
    local wep = on and npc:GetActiveWeapon()
    on = on and IsValid(wep) and wep:GetHoldType() ~= "melee"
    self.on, beam.on = on, on
    if not on then return end
    self.pos, self.ang = W.Muzzle(wep)
    self.far = cfg.distance.value * 0.6
    self.shadows = cfg.shadows.value
    beam.pos, beam.ang = self.pos, self.ang
end

hook.Add("OnEntityCreated", "BLR_NPCLights", function(ent)
    if not CLASSES[ent:GetClass()] or lights[ent] then return end
    lights[ent] = BLR.Projectors.Create({
        npc = ent, on = false, color = COLOR, brightness = 3, fov = 48, texture = "betterlights_redux/cookies/tactical", update = update,
        beam = BLR.Beams.Create({ on = false, level = 1, color = COLOR, fov = 48 }),
    })
end)

hook.Add("EntityRemoved", "BLR_NPCLights", function(ent, fullUpdate)
    local light = lights[ent]
    if fullUpdate or not light then return end
    BLR.Beams.Remove(light.beam)
    light:Remove()
    lights[ent] = nil
end)
