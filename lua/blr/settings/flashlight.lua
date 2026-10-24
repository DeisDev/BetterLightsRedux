local S = BLR.Settings
local F = BLR.Flashlight or {}
BLR.Flashlight = F

-- "custom" uses the texture named by the texture setting.
F.Cookies = { "led", "tactical", "incandescent", "halogen", "flood", "worn", "clean", "custom" }

local function add(section, name, def)
    def.id = "flashlight." .. name
    def.page = "flashlight"
    def.section = section
    if name ~= "enabled" then def.depends = def.depends or "flashlight.enabled" end
    return S.Add(def)
end

F.cfg = {
    enabled = add("beam", "enabled", { default = true }),
    others = add("multiplayer", "others", { default = true }),
    cookie = add("beam", "cookie", { default = "led", choices = F.Cookies }),
    texture = add("beam", "texture", { default = "", maxLength = 128 }),
    color = add("beam", "color", { default = Color(255, 244, 229) }),
    brightness = add("beam", "brightness", { default = 1, min = 0.1, max = 4, format = "percent" }),
    fov = add("beam", "fov", { default = 58, min = 15, max = 120, decimals = 0, format = "degrees" }),
    distance = add("beam", "distance", { default = 1800, min = 256, max = 4096, decimals = 0, format = "units" }),
    falloff = add("beam", "falloff", { default = "realistic", choices = { "realistic", "soft" } }),
    shadows = add("beam", "shadows", { default = true }),
    spill = add("beam", "spill", { default = true }),
    bounce = add("beam", "bounce", { default = 1, min = 0, max = 2, format = "percent" }),

    mount = add("first_person", "mount", { default = "weapon", choices = { "weapon", "shoulder", "head" } }),
    side = add("first_person", "side", { default = 9, min = -24, max = 24, decimals = 0, format = "units" }),
    height = add("first_person", "height", { default = -9, min = -24, max = 24, decimals = 0, format = "units" }),
    forward = add("first_person", "forward", { default = 0, min = -24, max = 48, decimals = 0, format = "units" }),
    followAnimation = add("first_person", "follow_animation", { default = true }),

    thirdMount = add("third_person", "third_mount", { default = "weapon", choices = { "weapon", "shoulder", "head" } }),
    thirdSide = add("third_person", "third_side", { default = 9, min = -24, max = 24, decimals = 0, format = "units" }),
    thirdHeight = add("third_person", "third_height", { default = -9, min = -24, max = 24, decimals = 0, format = "units" }),
    thirdForward = add("third_person", "third_forward", { default = 0, min = -24, max = 48, decimals = 0, format = "units" }),

    shoulderWeapons = add("handling", "shoulder_weapons", { default = "" }),
    sway = add("handling", "sway", { default = 1, min = 0, max = 3, format = "percent" }),
    warmup = add("bulb", "warmup", { default = true }),
    flicker = add("bulb", "flicker", { default = false }),
    flickerAmount = add("bulb", "flicker_amount", { default = 0.3, min = 0, max = 1, format = "percent", depends = "flashlight.flicker" }),

    glare = add("visible", "glare", { default = 1, min = 0, max = 2, format = "percent" }),
    shaft = add("visible", "shaft", { default = 0.6, min = 0, max = 2, format = "percent" }),
    ownShaft = add("visible", "own_shaft", { default = false }),

    sounds = add("sound", "custom_sounds", { default = true, needsServer = true }),
    volume = add("sound", "volume", { default = 0.6, min = 0, max = 1, format = "percent", needsServer = true, depends = "flashlight.custom_sounds" }),

    shareLook = add("multiplayer", "share_look", { default = true, needsServer = true, forcible = false }),
    acceptLook = add("multiplayer", "accept_look", { default = true, needsServer = true }),

    npcs = add("npcs", "npcs", { default = false }),
    scanners = add("npcs", "scanners", { default = true, depends = "general.enabled" }),
    choppers = add("npcs", "choppers", { default = true, depends = "general.enabled" }),

    nearZ = add("advanced", "near", { default = 4, min = 1, max = 32, decimals = 1, format = "units" }),
    depthBias = add("advanced", "shadow_bias", { default = 0.0004, min = 0, max = 0.005, decimals = 5 }),
    slopeBias = add("advanced", "shadow_slope_bias", { default = 3, min = 0, max = 8, decimals = 1 }),
    filter = add("advanced", "shadow_filter", { default = 1.2, min = 0, max = 4, decimals = 1 }),
}

--- Turns what someone typed or sent into a plain texture path, or "".
function F.CleanPath(path)
    path = string.lower(string.Trim(path or ""))
    path = string.gsub(path, "\\", "/")
    path = string.gsub(string.gsub(path, "^/*materials/", ""), "^/+", "")
    path = string.gsub(string.gsub(path, "%.vtf$", ""), "%.vmt$", "")
    if #path > F.cfg.texture.maxLength or string.find(path, "..", 1, true) or not string.match(path, "^[%w_%-%./ %(%)%[%]+&,']+$") then return "" end
    return path
end

-- Network form of a flashlight's look. Limits match the settings above, so a
-- modified client can't send a beam the settings window couldn't make.
function F.WriteLook(look)
    net.WriteUInt(look.color.r, 8)
    net.WriteUInt(look.color.g, 8)
    net.WriteUInt(look.color.b, 8)
    net.WriteString(look.cookie)
    net.WriteString(look.cookie == "custom" and look.texture or "")
    net.WriteUInt(math.Round(look.fov), 7)
    net.WriteUInt(math.Round(look.brightness * 20), 7)
end

function F.ReadLook()
    local color = Color(net.ReadUInt(8), net.ReadUInt(8), net.ReadUInt(8))
    -- Names, not list positions: players can have different lenses registered.
    local cookie = string.match(net.ReadString(), "^[%w_%-]+$") or "led"
    local texture = F.CleanPath(net.ReadString())
    local fov, brightness = net.ReadUInt(7), net.ReadUInt(7) / 20
    return {
        color = color, cookie = string.sub(cookie, 1, 40), texture = texture,
        fov = math.Clamp(fov, F.cfg.fov.min, F.cfg.fov.max),
        brightness = math.Clamp(brightness, F.cfg.brightness.min, F.cfg.brightness.max),
    }
end
