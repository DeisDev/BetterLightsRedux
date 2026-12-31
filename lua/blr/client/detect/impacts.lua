-- Bullet impacts and explosions, read from the sounds the engine's own client
-- effects play. Each hit reports its surface and exact position.

local Perf = BLR.Performance
local M = BLR.Muzzle

-- Surfaces hard enough to throw sparks. Anything else only lights up when
-- "all surfaces" is on.
local SPARKS = {
    solidmetal = 1, metal = 1, metal_box = 1, metalgrate = 1, metalvent = 0.9, metalpanel = 1, chainlink = 0.7,
    metalvehicle = 1, metal_barrel = 1, metal_seafloorcar = 1, popcan = 0.7,
    strider = 1, computer = 1, combine_metal = 1, combine_glass = 0.8, weapon = 0.9,
    concrete = 0.8, rock = 0.8, boulder = 0.8, brick = 0.8, concrete_block = 0.8, tile = 0.7, glass = 0.4, default = 0.7,
}
local FLESH = BLR.Util.Set("flesh", "bloodyflesh", "alienflesh", "armorflesh", "zombieflesh", "antlion", "watermelon")

local frame, count, spots = 0, 0, {}

-- Shotgun pellets landing together share a light.
local function room(pos)
    if frame ~= FrameNumber() then
        frame, count = FrameNumber(), 0
    end
    for i = 1, count do
        if spots[i]:DistToSqr(pos) < 40 * 40 then return false end
    end
    if count >= Perf.impactLights.value then return false end
    count = count + 1
    spots[count] = pos
    return true
end

-- A pulse round if the last pulse shot was aimed here.
local function isPulse(pos)
    local shot = M.LastShot
    if not shot or shot.color ~= M.cfg.colorPulse.value or CurTime() - shot.time > 0.15 then return false end
    return (pos - shot.pos):GetNormalized():Dot(shot.aim) > 0.97
end

local function onImpact(surface, pos)
    if FLESH[surface] then return end
    local spark = SPARKS[surface]
    if not spark then
        if not BLR.FlashTypes.impact.cfg.all_surfaces.value then return end
        spark = 0.3
    end
    if hook.Run("BLR_PreImpact", pos, surface) == false or not room(pos) then return end
    -- Out of the surface, towards the viewer's side of it.
    local lifted = pos + (EyePos() - pos):GetNormalized() * 6
    local pulse = isPulse(pos)
    BLR.EmitFlash(pulse and "impact_pulse" or "impact", lifted, { scale = pulse and 1 or spark })
end

hook.Add("EntityEmitSound", "BLR_Impacts", function(data)
    local name = data.OriginalSoundName
    if not (name and data.Pos and BLR.Active()) then return end
    if name == "BaseExplosionEffect.Sound" then
        BLR.Explode(data.Pos)
        return
    end
    local surface = string.match(string.lower(name), "^([%w_]+)%.bulletimpact")
    if surface then onImpact(surface, data.Pos) end
end)
