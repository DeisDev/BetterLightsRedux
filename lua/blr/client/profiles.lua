-- Saved sets of settings, built-in presets, and codes for sharing them.
-- A profile stores only what differs from the defaults.

local S = BLR.Settings
local P = BLR.Profiles or {}
BLR.Profiles = P

local FOLDER = "betterlights_redux"
local FILE = FOLDER .. "/profiles.json"
local CODE_PREFIX = "BLR1-"

P.Presets = {
    { id = "default", values = {} },
    {
        id = "performance",
        values = {
            ["performance.lights"] = "10", ["performance.flashes"] = "4", ["performance.distance"] = "1500", ["performance.projectors"] = "2",
            ["performance.projector_shadows"] = "1", ["performance.impact_lights"] = "2", ["muzzle.shadows"] = "0", ["flashlight.spill"] = "0",
            ["flashlight.bounce"] = "0", ["flashlight.shaft"] = "0",
        },
    },
    {
        id = "cinematic",
        values = {
            ["performance.lights"] = "24", ["performance.flashes"] = "10", ["performance.distance"] = "5000", ["performance.projectors"] = "8",
            ["performance.projector_shadows"] = "8", ["performance.impact_lights"] = "6", ["maplights.enabled"] = "1", ["muzzle.brightness"] = "1.25", ["flash.explosion.brightness"] = "1.3",
            ["flashlight.cookie"] = "incandescent", ["flashlight.color"] = "255 226 188", ["flashlight.shaft"] = "1", ["flashlight.sway"] = "1.3",
        },
    },
}

local saved

local function all()
    if saved then return saved end
    local text = file.Read(FILE, "DATA")
    saved = text and util.JSONToTable(text, false, true) or {}
    return saved
end

local function store()
    file.CreateDir(FOLDER)
    file.Write(FILE, util.TableToJSON(saved, true))
end

local function belongs(def)
    return not def.personal
end

function P.Capture()
    local values = {}
    for _, def in ipairs(S.list) do
        local value = S.Local(def)
        if belongs(def) and not S.Same(def, value, def.default) then values[def.id] = def.codec.encode(def, value) end
    end
    return values
end

--- The preset the current settings are exactly, or nil.
function P.Matching()
    local values = P.Capture()
    for _, preset in ipairs(P.Presets) do
        local same = table.Count(values) == table.Count(preset.values)
        for id, text in pairs(preset.values) do same = same and values[id] == text end
        if same then return preset end
    end
end

--- Applies a profile: listed values are set, everything else returns to default.
function P.Apply(values)
    for _, def in ipairs(S.list) do
        if belongs(def) then
            local value = values[def.id] and def.codec.parse(def, values[def.id])
            if value == nil then value = def.default end
            if not S.Same(def, S.Local(def), value) then S.Set(def.id, value) end
        end
    end
end

function P.Names()
    local names = table.GetKeys(all())
    table.sort(names)
    return names
end

function P.Get(name) return all()[name] end

function P.Save(name)
    name = string.sub(string.Trim(name), 1, 40)
    if name == "" then return false end
    all()[name] = P.Capture()
    store()
    return name
end

function P.Delete(name)
    all()[name] = nil
    store()
end

function P.Encode(values)
    return CODE_PREFIX .. string.gsub(util.Base64Encode(util.Compress(util.TableToJSON(values)), true), "%s", "")
end

--- Reads a share code. Returns its values, or nil if it isn't valid.
function P.Decode(code)
    code = string.gsub(code or "", "%s", "")
    if not string.StartsWith(code, CODE_PREFIX) or #code > 20000 then return nil end
    local data = util.Base64Decode(string.sub(code, #CODE_PREFIX + 1))
    local json = data and data ~= "" and util.Decompress(data, 128 * 1024)
    local values = json and json ~= "" and util.JSONToTable(json, false, true)
    if not values then return nil end
    local clean = {}
    for id, text in pairs(values) do
        local def = S.byId[id]
        local value = def and isstring(text) and def.codec.parse(def, text)
        if value ~= nil and value ~= false or def and def.type == "bool" and value == false then clean[id] = def.codec.encode(def, value) end
    end
    return clean
end
