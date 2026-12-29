local S = BLR.Settings

local function add(section, name, def)
    def.id = "maplights." .. name
    def.page = "maplights"
    def.section = section
    -- They cost too much frame rate for a server to turn on for everyone.
    def.forcible = false
    if name ~= "enabled" then def.depends = "maplights.enabled" end
    return S.Add(def)
end

BLR.MapLights = BLR.MapLights or {}
BLR.MapLights.cfg = {
    enabled = add("lights", "enabled", { default = false }),
    count = add("lights", "count", { default = 4, min = 1, max = 6, decimals = 0 }),
    brightness = add("lights", "brightness", { default = 1, min = 0.1, max = 4, format = "percent" }),
    range = add("lights", "range", { default = 1500, min = 256, max = 4096, decimals = 0, format = "units" }),
    nearest = add("lights", "nearest", { default = false }),
    points = add("sources", "points", { default = true }),
    toolgun = add("sources", "toolgun", { default = true }),
    ownShadow = add("sources", "own_shadow", { default = true }),
}
