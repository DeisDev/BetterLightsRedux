-- Scanner and helicopter searchlights. The game draws these as flat glow beams
-- that light nothing. Each one ends in a spotlight_end entity the client can
-- see, so the real beam follows it exactly.

local cfg = BLR.Flashlight.cfg
local IsValid = IsValid

local KINDS = {
    npc_cscanner = { setting = cfg.scanners, attachment = "light", fov = 26, far = 900 },
    npc_clawscanner = { setting = cfg.scanners, attachment = "light", fov = 26, far = 900 },
    npc_helicopter = { setting = cfg.choppers, attachment = "Spotlight", fov = 30, far = 2400 },
}
local COLOR = Color(214, 234, 255)
local beams = {}

local function update(self)
    local target = self.target
    if not IsValid(target) then
        self:Remove()
        beams[target] = nil
        return
    end
    local owner = target:GetOwner()
    local kind = IsValid(owner) and KINDS[owner:GetClass()]
    self.on = kind ~= nil and kind and kind.setting.value and not owner:IsDormant()
    if not self.on then return end
    local id = owner:LookupAttachment(kind.attachment)
    local point = id > 0 and owner:GetAttachment(id)
    self.pos = point and point.Pos or owner:WorldSpaceCenter()
    self.ang = (target:GetPos() - self.pos):Angle()
    self.fov, self.far = kind.fov, kind.far
end

hook.Add("OnEntityCreated", "BLR_Searchlights", function(ent)
    if ent:GetClass() ~= "class C_SpotlightEnd" or beams[ent] then return end
    beams[ent] = BLR.Projectors.Create({
        target = ent, on = false, color = COLOR, brightness = 3.2, near = 12, shadows = true, priority = 2,
        texture = "betterlights_redux/cookies/clean", update = update,
    })
end)

hook.Add("EntityRemoved", "BLR_Searchlights", function(ent, fullUpdate)
    if fullUpdate or not beams[ent] then return end
    beams[ent]:Remove()
    beams[ent] = nil
end)
