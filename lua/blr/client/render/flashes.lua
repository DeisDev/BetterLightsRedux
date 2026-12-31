-- Short lights at a point: muzzle flashes, explosions, sparks.

local Lights = BLR.Lights
local Perf = BLR.Performance
local F = BLR.Flashes or { active = {} }
BLR.Flashes = F

local FIRST_KEY = 0x424D00
local exp, min = math.exp, math.min

-- Brightness over the life of a flash, t from 0 to 1.
F.Curves = {
    spark = function(t) return (1 - t) * exp(-2.5 * t) end,
    -- A hard peak, then hot gas that keeps glowing.
    blast = function(t) return (1 - t) * (0.72 * exp(-9 * t) + 0.28 * exp(-1.5 * t)) end,
    linger = function(t) return (1 - t) * (1 - t) end,
}

--- Starts a flash.
-- options = { pos, color, size, intensity, duration, curve, cools, follow(flash) }
function F.Emit(options)
    local limit = Perf.flashes.value
    if limit <= 0 or not BLR.Active() then return end
    local pos = options.pos
    if EyePos():DistToSqr(pos) > (Perf.distance.value + options.size) ^ 2 then return end

    local active, slot = F.active, nil
    for i = 1, limit do
        if not active[i] then slot = i break end
    end
    if not slot then
        -- Full: take the slot that is dimmest right now.
        local dimmest = math.huge
        for i = 1, limit do
            if active[i].now < dimmest then slot, dimmest = i, active[i].now end
        end
        if dimmest > options.intensity * options.size then return end
    end

    options.curve = F.Curves[options.curve or "spark"]
    options.age = 0
    options.now = options.intensity * options.size
    active[slot] = options
    return options
end

--- Fires a registered flash type at a position.
-- options = { color, scale, sizeScale, follow }
function BLR.EmitFlash(id, pos, options)
    local def = BLR.FlashTypes[id]
    if not def then error("unknown flash '" .. tostring(id) .. "'", 2) end
    local cfg = def.cfg
    if not cfg.enabled.value then return end
    options = options or {}
    return F.Emit({
        id = id,
        pos = pos,
        color = options.color or cfg.color.value,
        size = cfg.size.value * (options.sizeScale or 1),
        intensity = def.intensity * cfg.brightness.value * (options.scale or 1),
        duration = cfg.duration.value,
        curve = def.curve,
        cools = def.cools,
        follow = options.follow,
    })
end

hook.Add("Think", "BLR_Flashes", function()
    local active = F.active
    if next(active) == nil then return end
    local dt = FrameTime()
    local master = BLR.General.brightness.value
    for i, flash in pairs(active) do
        local t = flash.age / flash.duration
        if t >= 1 then
            active[i] = nil
        else
            local level = flash.curve(t)
            local color = flash.color
            local g, b = color.g, color.b
            -- Cooling gas loses blue first, then green, like any glowing body.
            if flash.cools then g, b = g * (1 - 0.35 * t), b * (1 - 0.7 * t) end
            if flash.follow then flash:follow() end
            flash.now = flash.intensity * flash.size * level
            Lights.Submit(FIRST_KEY + i, flash.pos, color.r, g, b, flash.intensity * level * master, flash.size)
            -- Age after drawing, and never skip the peak on a slow frame.
            flash.age = flash.age + min(dt, flash.duration * 0.6)
        end
    end
end)
