local S = BLR.Settings

local function add(section, name, def)
    def.id = "muzzle." .. name
    def.page = "muzzle"
    def.section = section
    if name ~= "enabled" then def.depends = def.depends or "muzzle.enabled" end
    return S.Add(def)
end

BLR.Muzzle = BLR.Muzzle or {}
BLR.Muzzle.cfg = {
    enabled = add("flash", "enabled", { default = true }),
    others = add("flash", "others", { default = true }),
    npcs = add("flash", "npcs", { default = true }),
    color = add("flash", "color", { default = Color(255, 176, 98) }),
    colorPulse = add("flash", "color_pulse", { default = Color(110, 190, 255) }),
    brightness = add("flash", "brightness", { default = 1, min = 0, max = 4, format = "percent" }),
    reach = add("flash", "reach", { default = 200, min = 50, max = 800, decimals = 0, format = "units" }),
    duration = add("flash", "duration", { default = 0.07, min = 0.02, max = 0.4, format = "seconds" }),

    shadows = add("realism", "shadows", { default = true }),
    calibre = add("realism", "calibre", { default = true }),
    variation = add("realism", "variation", { default = 0.2, min = 0, max = 1, format = "percent" }),
    suppressors = add("realism", "suppressors", { default = true }),
    weaponColor = add("realism", "weapon_color", { default = true }),
    replaceDuplicates = add("realism", "replace_duplicates", { default = true }),

    pulseWeapons = add("lists", "pulse_weapons", { default = "weapon_ar2" }),
    blacklist = add("lists", "blacklist", { default = "" }),
}
