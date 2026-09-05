-- Registries for the two kinds of light: glows that stay on an entity, and
-- short flashes at a point. Registering one also creates its settings.

local S = BLR.Settings

BLR.Glows = BLR.Glows or { list = {}, byId = {}, byClass = {} }
BLR.FlashTypes = BLR.FlashTypes or {}

local function addLightSettings(kind, def)
    local prefix = kind .. "." .. def.id .. "."
    local base = { page = def.page, section = def.section, card = kind .. "." .. def.id, title = def.title }
    local cfg = {}

    local function add(name, setting)
        table.Merge(setting, base)
        setting.id = prefix .. name
        setting.label = setting.label or ("blr.field." .. name)
        if name ~= "enabled" then setting.depends = prefix .. "enabled" end
        cfg[name] = S.Add(setting)
    end

    add("enabled", { default = def.enabled ~= false })
    if def.color then add("color", { default = def.color }) end
    -- The main colour comes first; the settings window shows it on the card.
    if def.main then add("color_" .. def.main, { default = def.colors[def.main] }) end
    for name, color in SortedPairs(def.colors or {}) do
        if name ~= def.main then add("color_" .. name, { default = color }) end
    end
    add("brightness", { default = 1, min = 0, max = 4, format = "percent" })
    add("size", { default = def.size, min = 10, max = math.max(400, def.size * 3), decimals = 0, format = "units" })
    if def.duration then
        add("duration", { default = def.duration, min = 0.02, max = math.max(1, def.duration * 4), format = "seconds" })
    end
    if def.flicker then add("flicker", { default = def.flicker, min = 0, max = 1, format = "percent" }) end
    for name, setting in SortedPairs(def.settings or {}) do add(name, table.Copy(setting)) end

    def.cfg = cfg
end

--- Registers a light that follows an entity while it exists.
-- def = {
--   id, page, section
--   title        name shown in menus; leave out to use the phrase blr.light.glow.<id>
--   classes      list of entity classes
--   color, size (units), intensity (1 = a dim eye, 4 = a lamp)
--   colors       named colours; state() picks one by returning its name
--   main         the colour in colors that represents the light in menus
--   anchors      list of { attachment = name | bone = name, offset = Vector }
--                or { pos = function(ent, light) return Vector end }
--   state        function(ent, cfg, light) return false for off, true for on,
--                or a colour name; optional 2nd/3rd results scale intensity and size
--   flicker      0..1 default flicker strength, adds a slider
--   ragdoll      true to keep the light on the NPC's corpse
--   priority     multiplies its importance when lights compete for the budget
--   settings     extra settings, passed to state() through cfg
-- }
function BLR.RegisterGlow(def)
    assert(def.id and def.classes and def.size, "glow needs id, classes and size")
    def.page = def.page or "world"
    def.section = def.section or "other"
    def.intensity = def.intensity or 1
    def.anchors = def.anchors or { {} }
    addLightSettings("glow", def)

    local G = BLR.Glows
    if G.byId[def.id] then BLR.UnregisterGlow(def.id) end
    G.byId[def.id] = def
    G.list[#G.list + 1] = def
    for _, class in ipairs(def.classes) do
        G.byClass[class] = G.byClass[class] or {}
        table.insert(G.byClass[class], def)
    end
    if CLIENT and G.Rescan then G.Rescan() end
    return def
end

function BLR.UnregisterGlow(id)
    local G = BLR.Glows
    local def = G.byId[id]
    if not def then return end
    G.byId[id] = nil
    table.RemoveByValue(G.list, def)
    for _, class in ipairs(def.classes) do table.RemoveByValue(G.byClass[class], def) end
    if CLIENT and G.Rescan then G.Rescan() end
end

--- Registers a kind of flash. Fire it with BLR.EmitFlash(id, pos, options).
-- def = { id, title, page, section, color, size, intensity, duration, curve, cools }
function BLR.RegisterFlash(def)
    assert(def.id and def.size and def.duration, "flash needs id, size and duration")
    def.page = def.page or "world"
    def.section = def.section or "other"
    def.intensity = def.intensity or 4
    addLightSettings("flash", def)
    BLR.FlashTypes[def.id] = def
    return def
end
