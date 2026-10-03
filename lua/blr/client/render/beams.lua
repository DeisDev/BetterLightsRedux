-- The visible side of a flashlight: glare when it points at you, and the faint
-- shaft it cuts through the air.

local B = BLR.Beams or { list = {} }
BLR.Beams = B

local cfg = BLR.Flashlight.cfg
local glareMaterial = Material("betterlights_redux/glare")
local shaftMaterial = Material("betterlights_redux/shaft")
local SEGMENTS = 6

--- Creates a visible beam. fields = { on, pos, ang, color, level, fov, own }
function B.Create(fields)
    local beam = fields or {}
    beam.visibility = util.GetPixelVisibleHandle()
    B.list[beam] = true
    return beam
end

function B.Remove(beam) B.list[beam] = nil end

local function drawGlare(beam, eye)
    local strength = cfg.glare.value * beam.level
    if strength <= 0 or beam.own then return end
    local toEye = eye - beam.pos
    local dist = toEye:Length()
    if dist < 8 then return end
    toEye:Div(dist)
    local facing = beam.ang:Forward():Dot(toEye)
    if facing <= 0 then return end
    local visible = util.PixelVisible(beam.pos + toEye * 4, 3, beam.visibility)
    if visible <= 0 then return end

    local c = beam.color
    -- A lens is visible from the side, and blinding only near its axis.
    local side = visible * strength * facing
    local axis = visible * strength * facing ^ 40
    local size = math.Clamp(dist * 0.06, 6, 60)
    render.SetMaterial(glareMaterial)
    render.DrawSprite(beam.pos, size, size, Color(c.r, c.g, c.b, math.min(255, 110 * side)))
    if axis > 0.02 then
        local wide = size * 5 + dist * 0.12
        render.DrawSprite(beam.pos, wide, wide, Color(c.r, c.g, c.b, math.min(255, 230 * axis)))
    end
end

local function drawShaft(beam, eye)
    local strength = cfg.shaft.value * beam.level
    if strength <= 0 or (beam.own and not cfg.ownShaft.value) then return end
    local forward = beam.ang:Forward()
    local toEye = (eye - beam.pos):GetNormalized()
    -- Air scatters light sideways weakly and forward strongly; end-on it would only be a flat card.
    local across = 1 - math.abs(forward:Dot(toEye)) ^ 6
    local alpha = 34 * strength * across
    if alpha < 1 then return end
    local length = math.min(beam.length or 320, 320)
    local spread = math.tan(math.rad(math.min(beam.fov, 100) * 0.22))
    local c = beam.color
    render.SetMaterial(shaftMaterial)
    render.StartBeam(SEGMENTS + 1)
    for i = 0, SEGMENTS do
        local t = i / SEGMENTS
        local fade = (1 - t) * (1 - t)
        render.AddBeam(beam.pos + forward * (length * t), 3 + length * t * spread * 2, t, Color(c.r * fade, c.g * fade, c.b * fade, alpha))
    end
    render.EndBeam()
end

hook.Add("PostDrawTranslucentRenderables", "BLR_Beams", function(depth, _, sky3D)
    if depth or sky3D or next(B.list) == nil or not BLR.Active() then return end
    local eye = EyePos()
    for beam in pairs(B.list) do
        if beam.on and beam.level > 0.01 then
            drawShaft(beam, eye)
            drawGlare(beam, eye)
        end
    end
end)
