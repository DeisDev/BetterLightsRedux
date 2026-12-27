-- Reads the lights a map was compiled with. The game keeps them in the map
-- file's "world lights" lump and never hands them to Lua.
-- Layout: dheader_t and dworldlight_t in the Source SDK's public/bspfile.h.

local M = BLR.MapLights

local LUMP_LDR, LUMP_HDR = 15, 54
local MAX_BYTES = 16 * 1024 * 1024
local SURFACE, POINT, SPOT = 0, 1, 2
-- Styles from here on belong to lights the map can switch, and clients aren't told their state.
local FIRST_SWITCHED = 32

-- Flicker patterns every Source game registers for light styles: "a" is dark, "m" normal, "z" double.
local STYLES = {
    [1] = "mmnmmommommnonmmonqnmmo",
    [2] = "abcdefghijklmnopqrstuvwxyzyxwvutsrqponmlkjihgfedcba",
    [3] = "mmmmmaaaaammmmmaaaaaabcdefgabcdefg",
    [4] = "mamamamamama",
    [5] = "jklmnopqrstuvwxyzyxwvutsrqponmlkj",
    [6] = "nmonqnmomnmomomno",
    [7] = "mmmaaaabcdefgmmmmaaaammmaamm",
    [8] = "mmmaaammmaaammmabcdefaaaammmmabcdefmmmaaaa",
    [9] = "aaaaaaaazzzzzzzz",
    [10] = "mmamammmmammamamaaamammma",
    [11] = "abcdefghijklmnopqrrqponmlkjihgfedcba",
}

local function readUInt(data, at)
    local a, b, c, d = string.byte(data, at, at + 3)
    return a + b * 256 + c * 65536 + d * 16777216
end

-- Repacked maps compress each lump. Valve's header only differs from the usual LZMA one in order.
local function unpackLump(data)
    if string.sub(data, 1, 4) ~= "LZMA" then return data end
    local size = string.sub(data, 5, 8)
    if readUInt(size, 1) > MAX_BYTES then return end
    return util.Decompress(string.sub(data, 13, 17) .. size .. "\0\0\0\0" .. string.sub(data, 18), MAX_BYTES)
end

local function readLump(map, index)
    map:Seek(8 + index * 16)
    local offset, length, version = map:ReadULong(), map:ReadULong(), map:ReadULong()
    if length == 0 or length > MAX_BYTES or offset + length > map:Size() then return end
    map:Seek(offset)
    return unpackLump(map:Read(length)), version
end

-- Lua here can only read floats from files, so the lump goes through one.
local SCRATCH = "betterlights_redux/worldlights.dat"
local function parse(data, version)
    file.CreateDir("betterlights_redux")
    file.Write(SCRATCH, data)
    local f = file.Open(SCRATCH, "rb", "DATA")
    if not f then return {} end
    local size = version == 1 and 100 or 88
    local out = {}
    for i = 0, math.floor(#data / size) - 1 do
        f:Seek(i * size)
        local function vector() return Vector(f:ReadFloat(), f:ReadFloat(), f:ReadFloat()) end
        local light = { pos = vector(), intensity = vector(), normal = vector() }
        if version == 1 then f:Skip(12) end
        f:Skip(4)
        light.type, light.style = f:ReadLong(), f:ReadLong()
        light.inner, light.outer = f:ReadFloat(), f:ReadFloat()
        f:Skip(4)
        light.radius, light.constant, light.linear, light.quadratic = f:ReadFloat(), f:ReadFloat(), f:ReadFloat(), f:ReadFloat()
        out[#out + 1] = light
    end
    f:Close()
    return out
end

-- How strongly a light with these falloff terms still shines at a distance, 1 being full.
local function strengthAt(raw, peak, distance)
    local falloff = raw.constant + raw.linear * distance + raw.quadratic * distance * distance
    return peak / math.max(falloff, 0.0001)
end

local FAINT = 0.008
local function rangeOf(raw, peak)
    if raw.radius > 0 then return raw.radius end
    local budget = peak / FAINT - raw.constant
    if budget <= 0 then return 128 end
    local a, b = raw.quadratic, raw.linear
    if a > 0 then return math.max(128, (math.sqrt(b * b + 4 * a * budget) - b) / (2 * a)) end
    return b > 0 and math.max(128, budget / b) or math.huge
end

local function toDisplay(value, peak) return (value / peak) ^ (1 / 2.2) * 255 end

local function convert(raw)
    local peak = math.max(raw.intensity.x, raw.intensity.y, raw.intensity.z)
    -- Light-emitting surfaces leave the terms empty and always fall off with the square.
    if raw.constant + raw.linear + raw.quadratic <= 0 then raw.quadratic = 1 end
    local pos = raw.type == SURFACE and raw.pos + raw.normal * 4 or raw.pos
    local halfAngle = math.deg(math.acos(math.Clamp(math.min(raw.inner, raw.outer), -1, 1)))
    return {
        id = string.format("%d %d %d", math.Round(raw.pos.x), math.Round(raw.pos.y), math.Round(raw.pos.z)),
        pos = pos, spot = raw.type == SPOT, dir = raw.normal, peak = peak,
        fov = math.Clamp(halfAngle * 2 + 4, 10, 160),
        color = Color(toDisplay(raw.intensity.x, peak), toDisplay(raw.intensity.y, peak), toDisplay(raw.intensity.z, peak)),
        weight = math.Clamp(strengthAt(raw, peak, 128) * 2, 0.3, 1.5),
        range = rangeOf(raw, peak), pattern = STYLES[raw.style],
    }
end

-- Mappers often stack sources to fake one lamp, and a glowing surface is cut
-- into many patches. One beam each would waste the few there are.
local function thin(lights)
    table.sort(lights, function(a, b)
        if a.spot ~= b.spot then return a.spot end
        return a.peak > b.peak
    end)
    local kept = {}
    for _, light in ipairs(lights) do
        local crowded = false
        for _, other in ipairs(kept) do
            if not light.spot and other.pos:DistToSqr(light.pos) < 64 * 64 or other.id == light.id and other.dir == light.dir then crowded = true break end
        end
        if not crowded then kept[#kept + 1] = light end
    end
    return kept
end

--- Every usable light of the current map, or an empty list.
function M.ReadMap()
    local map = file.Open("maps/" .. game.GetMap() .. ".bsp", "rb", "GAME")
    if not map then return {} end
    local data, version
    if map:Read(4) == "VBSP" then
        if render.GetHDREnabled() then data, version = readLump(map, LUMP_HDR) end
        if not data then data, version = readLump(map, LUMP_LDR) end
    end
    map:Close()
    if not data then return {} end

    local lights = {}
    for _, raw in ipairs(parse(data, version)) do
        local known = raw.type == SURFACE or raw.type == POINT or raw.type == SPOT
        local lit = math.max(raw.intensity.x, raw.intensity.y, raw.intensity.z) > 0
        if known and lit and raw.style < FIRST_SWITCHED then lights[#lights + 1] = convert(raw) end
    end
    return thin(lights)
end
