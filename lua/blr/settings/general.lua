local S = BLR.Settings

S.AddPage({ id = "home", icon = "house", order = 10, group = "home" })
S.AddPage({
    id = "flashlight", icon = "lightbulb", order = 20, group = "lights", master = "flashlight.enabled",
    tabs = {
        { id = "lens", sections = {} },
        { id = "beam", sections = { "beam", "bulb" } },
        { id = "position", sections = { "handling", "first_person", "third_person" } },
        { id = "others", sections = { "multiplayer", "visible", "npcs", "sound" } },
        { id = "advanced", sections = { "advanced" } },
    },
})
S.AddPage({ id = "muzzle", icon = "asterisk_yellow", order = 30, group = "lights", master = "muzzle.enabled" })
S.AddPage({ id = "effects", icon = "bomb", order = 40, group = "lights" })
S.AddPage({ id = "world", icon = "world", order = 50, group = "lights", tabs = "sections" })
S.AddPage({ id = "maplights", icon = "building", order = 55, group = "lights", master = "maplights.enabled" })
S.AddPage({ id = "performance", icon = "chart_bar", order = 60, group = "setup" })
S.AddPage({ id = "compatibility", icon = "plugin", order = 70, group = "setup" })
S.AddPage({ id = "profiles", icon = "disk", order = 80, group = "setup" })
S.AddPage({ id = "options", icon = "cog", order = 85, group = "setup" })
S.AddPage({ id = "server", icon = "server", order = 90, group = "setup" })
S.AddPage({ id = "about", icon = "information", order = 95, group = "about" })
S.AddPage({ id = "news", icon = "newspaper", order = 100, group = "about" })
S.AddPage({
    id = "developer", icon = "wrench", order = 110, group = "about",
    tabs = {
        { id = "lights", sections = { "overlay" } },
        { id = "inspect", sections = {} },
        { id = "shots", sections = { "shots" } },
    },
})

local function add(def)
    def.page = def.page or "home"
    def.section = def.section or "general"
    return S.Add(def)
end

BLR.General = {
    enabled = add({ id = "general.enabled", default = true }),
    brightness = add({ id = "general.brightness", default = 1, min = 0.1, max = 3, format = "percent", depends = "general.enabled" }),
    corpses = add({ id = "general.corpse_lights", page = "world", section = "creatures", default = true, depends = "general.enabled" }),
    corpseFade = add({ id = "general.corpse_fade", page = "world", section = "creatures", default = 8, min = 0, max = 60, decimals = 0, format = "seconds", depends = "general.corpse_lights" }),
    announceUpdates = add({ id = "general.announce_updates", page = "options", default = true, personal = true, section = "notices" }),
    checkNews = add({ id = "general.check_news", page = "options", default = true, personal = true, section = "notices" }),
    announceServer = add({ id = "general.announce_server", page = "options", default = true, personal = true, section = "notices" }),
    opacity = add({ id = "general.window_opacity", page = "options", default = 1, min = 0.3, max = 1, format = "percent", personal = true, section = "window" }),
}

function BLR.Active()
    return BLR.General.enabled.value
end
