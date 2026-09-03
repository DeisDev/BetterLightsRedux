-- Settings registry.
--
-- Every option in the addon is declared once with Settings.Add. The declaration
-- drives the console variable, validation, the settings window, search,
-- profiles and server policy.
--
-- Read a setting through its handle, which always holds the value in effect:
--
--     local brightness = BLR.Settings.Add({ id = "flashlight.brightness", ... })
--     use(brightness.value)

local U = BLR.Util
local S = BLR.Settings or { list = {}, byId = {}, pages = {}, pageById = {}, forced = {} }
BLR.Settings = S

local PREFIX = "blr_"

-- Each type turns text into a valid value (nil when it can't) and back.
local TYPES = {
    bool = {
        parse = function(_, text)
            if text == "1" or text == "true" then return true end
            if text == "0" or text == "false" then return false end
        end,
        encode = function(_, value) return value and "1" or "0" end,
    },
    number = {
        parse = function(def, text)
            local n = tonumber(text)
            if not n or n ~= n then return nil end
            return math.Round(math.Clamp(n, def.min, def.max), def.decimals)
        end,
        encode = function(def, value) return tostring(math.Round(value, def.decimals)) end,
    },
    color = {
        parse = function(_, text) return U.ParseColor(text) end,
        encode = function(_, value) return U.ColorToString(value) end,
    },
    choice = {
        parse = function(def, text)
            for _, choice in ipairs(def.choices) do
                if choice == text then return text end
            end
        end,
        encode = function(_, value) return value end,
    },
    text = {
        parse = function(def, text) return string.sub(text or "", 1, def.maxLength or 500) end,
        encode = function(_, value) return value end,
    },
    -- A key by the name the game gives it, such as "F8" or "MOUSE4". Empty for none.
    key = {
        parse = function(_, text)
            if text == "" then return "" end
            return input and (input.GetKeyCode(text) or 0) > 0 and text or nil
        end,
        encode = function(_, value) return value end,
    },
}

local function inferType(def)
    if def.choices then return "choice" end
    if IsColor(def.default) then return "color" end
    if isbool(def.default) then return "bool" end
    if isnumber(def.default) then return "number" end
    if isstring(def.default) then return "text" end
    error("setting '" .. tostring(def.id) .. "' needs a default", 3)
end

--- Adds a page to the settings window.
-- page = { id, icon, order, group, master, tabs }
--   group   heading it is listed under: "lights", "setup", "about" or, by default, "addons"
--   master  id of the bool setting that turns the whole page on; shown beside its title
--   tabs    "sections" for one tab per section, or a list of { id, sections } that
--           collects several; sections in none of them go in the last tab
function S.AddPage(page)
    if not S.pageById[page.id] then S.pages[#S.pages + 1] = page end
    if S.pageById[page.id] then table.RemoveByValue(S.pages, S.pageById[page.id]) S.pages[#S.pages + 1] = page end
    S.pageById[page.id] = page
    table.sort(S.pages, function(a, b) return (a.order or 100) < (b.order or 100) end)
    return page
end

--- Adds a setting and returns its handle.
-- def = {
--   id          "page.name"; also the console variable name (blr_page_name)
--   default     boolean, number, Color or string; decides the type
--   page, section       where the settings window shows it
--   min, max, decimals  numbers
--   format      "percent", "units", "degrees" or "seconds"
--   choices     list of strings
--   depends     id of a bool setting that must be on for this one to matter
--   needsServer true when it only works if the server has the addon
--   forcible    false to keep servers from controlling it
--   personal    true for things about the player, not the look: never forced,
--               and left out of profiles and share codes
--   type        only needed for "key", whose default is a key name or ""
--   card        groups a light's settings into one expandable card
--   label       overrides the localisation key
-- }
function S.Add(def)
    assert(isstring(def.id) and string.match(def.id, "^[%w_%.]+$"), "setting needs a plain id")
    def.type = def.type or inferType(def)
    if def.type == "number" then
        def.min, def.max = def.min or 0, def.max or 1
        def.decimals = def.decimals or 2
    end
    if def.forcible == nil then def.forcible = not def.personal end
    def.codec = TYPES[def.type]
    def.convar = PREFIX .. string.gsub(def.id, "%.", "_")
    def.listeners = {}

    if S.byId[def.id] then table.RemoveByValue(S.list, S.byId[def.id]) end
    S.byId[def.id] = def
    S.list[#S.list + 1] = def

    if CLIENT then
        CreateClientConVar(def.convar, def.codec.encode(def, def.default), true, false)
        cvars.RemoveChangeCallback(def.convar, "BLR")
        cvars.AddChangeCallback(def.convar, function() S.Refresh(def) end, "BLR")
    end
    def.value = S.Resolve(def)
    return def
end

--- The player's own choice, ignoring server policy.
function S.Local(def)
    if SERVER then return def.default end
    local value = def.codec.parse(def, GetConVar(def.convar):GetString())
    if value == nil then return def.default end
    return value
end

function S.IsForced(def)
    return S.forced[def.id] ~= nil
end

function S.Resolve(def)
    local forced = S.forced[def.id]
    if forced ~= nil then
        local value = def.codec.parse(def, forced)
        if value ~= nil then return value end
    end
    return S.Local(def)
end

function S.Same(def, a, b)
    return def.codec.encode(def, a) == def.codec.encode(def, b)
end

function S.Refresh(def)
    local old, new = def.value, S.Resolve(def)
    if S.Same(def, old, new) then return end
    def.value = new
    for _, fn in pairs(def.listeners) do fn(new, old) end
    hook.Run("BLR_SettingChanged", def.id, new, old)
end

function S.Get(id)
    local def = S.byId[id]
    if not def then error("unknown setting '" .. tostring(id) .. "'", 2) end
    return def.value
end

--- Changes the player's own value. Server policy still wins while it applies.
function S.Set(id, value)
    local def = S.byId[id]
    if not def then error("unknown setting '" .. tostring(id) .. "'", 2) end
    GetConVar(def.convar):SetString(def.codec.encode(def, value))
    S.Refresh(def)
end

function S.Reset(def)
    S.Set(def.id, def.default)
end

function S.OnChange(def, key, fn)
    def.listeners[key] = fn
end

--- Replaces the server's forced values. values = { [id] = encoded text }
function S.SetForced(values)
    S.forced = values
    for _, def in ipairs(S.list) do S.Refresh(def) end
    hook.Run("BLR_PolicyChanged")
end
