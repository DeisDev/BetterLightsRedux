-- Puts registered glows on entities.
--
-- Entities are found through the engine's creation and removal hooks, never by
-- scanning. Slow facts (state, colour, visibility) are read ten times a second;
-- positions are read every frame, but only for lights that won a budget slot.

local G = BLR.Glows
local Lights = BLR.Lights
local IsValid, CurTime = IsValid, CurTime
local LocalToWorld = LocalToWorld

G.instances = G.instances or {}
G.corpses = G.corpses or {}

local INTERVAL = 0.1

--- Colour of the first glow sprite the engine is drawing on an entity.
-- Returns nil when none is lit.
function G.SpriteColor(ent)
    for _, child in ipairs(ent:GetChildren()) do
        if child:GetClass() == "env_sprite" and not child:GetNoDraw() and (child:GetInternalVariable("m_nBrightness") or 0) > 0 then
            local c = child:GetColor()
            return c.r, c.g, c.b
        end
    end
end

local function findAttachment(ent, anchor)
    local id = ent:LookupAttachment(anchor.attachment)
    if id > 0 then return id end
    for _, name in ipairs(anchor.alternatives or {}) do
        id = ent:LookupAttachment(name)
        if id > 0 then return id end
    end
    return tonumber(anchor.attachment) or 0
end

-- Attachment ids belong to a model, so they are cached until the model changes.
local function attachment(light, ent, anchor)
    local model = ent:GetModel()
    if light.anchorModel ~= model then
        light.anchorModel = model
        light.anchorId = findAttachment(ent, anchor)
    end
    if light.anchorId > 0 then return ent:GetAttachment(light.anchorId) end
end

local function place(light, ent, anchor)
    if anchor.pos then
        light.pos = anchor.pos(ent, light) or light.pos
        return
    end

    local source = ent
    if anchor.weapon then
        local owner = ent:GetOwner()
        if owner == LocalPlayer() and BLR.Weapons.InFirstPerson(owner) then source = owner:GetViewModel() end
        if not IsValid(source) then return end
    end

    if anchor.bone then
        local id = source:LookupBone(anchor.bone)
        local matrix = id and source:GetBoneMatrix(id)
        if matrix then
            light.pos = anchor.offset and LocalToWorld(anchor.offset, angle_zero, matrix:GetTranslation(), matrix:GetAngles()) or matrix:GetTranslation()
            return
        end
    end
    if anchor.attachment then
        local point = attachment(light, source, anchor)
        if point then
            light.pos = anchor.offset and LocalToWorld(anchor.offset, angle_zero, point.Pos, point.Ang) or point.Pos
            return
        end
    end
    local center = source:WorldSpaceCenter()
    if anchor.offset then
        light.pos = anchor.world and center + anchor.offset or LocalToWorld(anchor.offset, angle_zero, center, source:GetAngles())
    else
        light.pos = center
    end
end

local function follow(light)
    local ent, anchor = light.ent, light.anchor
    if not IsValid(ent) then return end
    place(light, ent, anchor)
    if not anchor.weapon then return end
    local owner = ent:GetOwner()
    if IsValid(owner) then light.pos = BLR.Weapons.ClearOfWalls(owner:EyePos(), light.pos) end
end

local function createInstance(ent, def, corpse)
    local instance = { ent = ent, def = def, lights = {}, corpse = corpse }
    for i, anchor in ipairs(def.anchors) do
        instance.lights[i] = Lights.Create({
            on = false, ent = ent, anchor = anchor, follow = follow, priority = def.priority or 1, glow = def.id,
        })
    end
    return instance
end

local function add(ent, def, corpse)
    local list = G.instances[ent]
    if not list then
        list = {}
        G.instances[ent] = list
    end
    for _, instance in ipairs(list) do
        if instance.def == def then return end
    end
    list[#list + 1] = createInstance(ent, def, corpse)
end

local function drop(ent)
    local list = G.instances[ent]
    if not list then return end
    for _, instance in ipairs(list) do
        for _, light in ipairs(instance.lights) do light:Remove() end
    end
    G.instances[ent] = nil
end

local function track(ent)
    if not IsValid(ent) then return end
    local defs = G.byClass[ent:GetClass()]
    if not defs then return end
    for _, def in ipairs(defs) do add(ent, def) end
end

function G.Rescan()
    for ent in pairs(G.instances) do drop(ent) end
    if not BLR.Ready then return end
    for _, ent in ents.Iterator() do track(ent) end
end

hook.Add("OnEntityCreated", "BLR_Glows", track)
hook.Add("InitPostEntity", "BLR_Glows", G.Rescan)
hook.Add("EntityRemoved", "BLR_Glows", function(ent, fullUpdate)
    -- A full update rebuilds entities that are still there; the validity check below handles the rest.
    if not fullUpdate then drop(ent) end
end)

local function trackCorpse(class, ragdoll)
    for _, def in ipairs(G.byClass[class] or {}) do
        if def.ragdoll then add(ragdoll, def, { born = CurTime() }) end
    end
end

hook.Add("CreateClientsideRagdoll", "BLR_Glows", function(ent, ragdoll)
    if IsValid(ent) and IsValid(ragdoll) then trackCorpse(ent:GetClass(), ragdoll) end
end)

-- Servers that keep corpses create real ragdolls and tell us what they were.
hook.Add("EntityNetworkedVarChanged", "BLR_Glows", function(ent, name, _, class)
    if name == "blr_corpse" and class ~= "" then trackCorpse(class, ent) end
end)

local function corpseLevel(corpse)
    if not BLR.General.corpses.value then return 0 end
    local fade = BLR.General.corpseFade.value
    if fade <= 0 then return 1 end
    return math.Clamp(1 - (CurTime() - corpse.born) / fade, 0, 1)
end

local function refresh(instance)
    local ent, def, cfg = instance.ent, instance.def, instance.def.cfg
    local lights = instance.lights
    local state, intensityScale, sizeScale = false, 1, 1

    if cfg.enabled.value and not ent:IsDormant() then
        if def.state then
            state, intensityScale, sizeScale = def.state(ent, cfg, lights[1])
        else
            state = not ent:GetNoDraw()
        end
    end
    if state and instance.corpse then intensityScale = (intensityScale or 1) * corpseLevel(instance.corpse) end

    if not state then
        for i = 1, #lights do lights[i].on = false end
        return
    end

    local color = (isstring(state) and cfg["color_" .. state] or cfg.color).value
    local r, g, b = color.r, color.g, color.b
    local tint = lights[1].tint
    if tint then r, g, b = tint.x * 255, tint.y * 255, tint.z * 255 end
    local intensity = def.intensity * cfg.brightness.value * (intensityScale or 1)
    local size = cfg.size.value * (sizeScale or 1)
    for i = 1, #lights do
        local light = lights[i]
        light.r, light.g, light.b = r, g, b
        light.intensity, light.size = intensity, size
        light.flicker = cfg.flicker and cfg.flicker.value or nil
        if not light.key then follow(light) end
        light.on = true
    end
end

local nextRefresh = 0
hook.Add("Think", "BLR_Glows", function()
    local now = RealTime()
    if now < nextRefresh or not BLR.Active() then return end
    nextRefresh = now + INTERVAL
    for ent, list in pairs(G.instances) do
        if IsValid(ent) then
            for i = 1, #list do refresh(list[i]) end
        else
            drop(ent)
        end
    end
end)
