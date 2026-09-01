-- Small helpers used by both realms.

local U = BLR.Util or {}
BLR.Util = U

local floor, Clamp = math.floor, math.Clamp

function U.ParseColor(text)
    local r, g, b = string.match(text or "", "^%s*(%d+)[%s,]+(%d+)[%s,]+(%d+)%s*$")
    if not r then return nil end
    return Color(Clamp(tonumber(r), 0, 255), Clamp(tonumber(g), 0, 255), Clamp(tonumber(b), 0, 255))
end

function U.ColorToString(c)
    return string.format("%d %d %d", floor(c.r + 0.5), floor(c.g + 0.5), floor(c.b + 0.5))
end

function U.Set(...)
    local out = {}
    for _, key in ipairs({ ... }) do out[key] = true end
    return out
end

-- "a, b c" -> { a = true, b = true, c = true }
function U.ParseList(text)
    local out = {}
    for word in string.gmatch(string.lower(text or ""), "[^%s,;]+") do out[word] = true end
    return out
end

function U.ListToString(set)
    return table.concat(table.GetKeys(set), " ")
end

-- Reports each distinct message once, so a failing per-frame path stays readable.
local warned = {}
function U.WarnOnce(key, message)
    if warned[key] then return end
    warned[key] = true
    ErrorNoHaltWithStack("[Better Lights Redux] " .. message .. "\n")
end

-- Runs code supplied by another addon. A failure is reported once and then
-- treated as "no answer", so one broken weapon can't stop every light.
function U.CallForeign(key, fn, ...)
    local ok, a, b, c = pcall(fn, ...)
    if ok then return a, b, c end
    U.WarnOnce(key, key .. ": " .. tostring(a))
end
