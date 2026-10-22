-- Lens patterns: our own, those other addons register with BLR.RegisterCookie,
-- and any flashlight texture found in the game or its addons.

local F = BLR.Flashlight
F.Lenses = F.Lenses or {}

--- Adds a lens pattern. warmup is how long the bulb takes to reach full brightness.
function BLR.RegisterCookie(id, texture, options)
    options = options or {}
    F.Lenses[id] = { texture = texture, warmup = options.warmup or 0.03 }
    if not table.HasValue(F.Cookies, id) then table.insert(F.Cookies, id) end
    -- A player may have saved this lens before it was registered.
    BLR.Settings.Refresh(F.cfg.cookie)
end

local PATH = "betterlights_redux/cookies/"
for id, warmup in pairs({ led = 0.02, tactical = 0.02, incandescent = 0.16, halogen = 0.12, flood = 0.03, worn = 0.18, clean = 0.02 }) do
    BLR.RegisterCookie(id, PATH .. id, { warmup = warmup })
end

local resolved = {}
--- The texture a path stands for, or nil if the game doesn't have it.
function F.ResolveTexture(path)
    path = F.CleanPath(path)
    if path == "" then return nil end
    if resolved[path] == nil then
        resolved[path] = false
        if file.Exists("materials/" .. path .. ".vtf", "GAME") then
            resolved[path] = path
        elseif file.Exists("materials/" .. path .. ".vmt", "GAME") then
            local texture = Material(path):GetTexture("$basetexture")
            if texture and not texture:IsError() then resolved[path] = texture:GetName() end
        end
    end
    return resolved[path] or nil
end

local custom = { warmup = 0.03 }
--- The lens for a look. A texture or lens this game doesn't have becomes the LED.
function F.LensOf(look)
    if look.cookie == "custom" then
        custom.texture = F.ResolveTexture(look.texture)
        if custom.texture then return custom end
    end
    return F.Lenses[look.cookie] or F.Lenses.led
end

-- Where flashlight addons keep their textures. A folder is searched with
-- everything under it; a pattern matches file names.
F.TextureSources = F.TextureSources or {}

--- Adds a place to look for flashlight textures.
-- source = { folder = "effects/my_pack" } or { folder = "effects", pattern = "flashlight" }
function BLR.RegisterFlashlightTextures(source)
    F.TextureSources[#F.TextureSources + 1] = source
    F.found = nil
end

BLR.RegisterFlashlightTextures({ folder = "effects/lightspill" })
BLR.RegisterFlashlightTextures({ folder = "effects/flashlight" })
BLR.RegisterFlashlightTextures({ folder = "effects/flashlights" })
BLR.RegisterFlashlightTextures({ folder = "effects", pattern = "flashlight" })

local function readable(path)
    local name = string.gsub(string.GetFileFromFilename(path), "[_%-]+", " ")
    return string.upper(string.sub(name, 1, 1)) .. string.sub(name, 2)
end

--- Every flashlight texture in the game and its addons: { { path, name } }, sorted by name.
function F.FindTextures()
    if F.found then return F.found end
    local out, seen = {}, {}
    local function add(path, name)
        path = F.CleanPath(path)
        local texture = not seen[path] and F.ResolveTexture(path)
        if not texture or seen[texture] then return end
        seen[path], seen[texture] = true, true
        out[#out + 1] = { path = path, name = name or readable(path) }
    end
    -- The lists that flashlight packs and the lamp tool already share. They have proper names.
    for _, id in ipairs({ "FlashlightTextures", "LampTextures" }) do
        for path, info in SortedPairs(list.Get(id)) do add(path, istable(info) and info.Name and language.GetPhrase(string.gsub(info.Name, "^#", "")) or nil) end
    end
    local function search(folder, pattern, depth)
        local files, folders = file.Find("materials/" .. folder .. "/*", "GAME")
        for _, name in ipairs(files or {}) do
            local plain = string.match(string.lower(name), "^(.+)%.v[tm][ft]$")
            if plain and (not pattern or string.find(plain, pattern)) then add(folder .. "/" .. plain) end
        end
        if pattern or depth >= 3 then return end
        for _, name in ipairs(folders or {}) do search(folder .. "/" .. name, nil, depth + 1) end
    end
    for _, source in ipairs(F.TextureSources) do search(source.folder, source.pattern, 0) end
    table.sort(out, function(a, b) return string.lower(a.name) < string.lower(b.name) end)
    F.found = out
    return out
end

-- Addons can be mounted or removed while the game runs.
hook.Add("GameContentChanged", "BLR_Textures", function() resolved, F.found = {}, nil end)
