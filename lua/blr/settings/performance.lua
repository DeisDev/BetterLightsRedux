local S = BLR.Settings

local function add(name, def)
    def.id = "performance." .. name
    def.page = "performance"
    def.section = def.section or "limits"
    return S.Add(def)
end

BLR.Performance = {
    lights = add("lights", { default = 18, min = 0, max = 24, decimals = 0, forcible = false }),
    flashes = add("flashes", { default = 8, min = 0, max = 16, decimals = 0, forcible = false }),
    distance = add("distance", { default = 3000, min = 512, max = 12000, decimals = 0, format = "units", forcible = false }),
    projectors = add("projectors", { default = 5, min = 1, max = 8, decimals = 0, forcible = false }),
    projectorShadows = add("projector_shadows", { default = 3, min = 0, max = 8, decimals = 0, forcible = false }),
    impactLights = add("impact_lights", { default = 4, min = 1, max = 12, decimals = 0, forcible = false }),
}
