-- Light bouncing off what the beam hits. The lit patch glows in its own surface
-- colour, so a red wall throws red light back into the room.

local F = BLR.Flashlight
local cfg = F.cfg

local SAMPLE_INTERVAL = 0.05

local function sample(state)
    local projector = state.projector
    local forward = projector.ang:Forward()
    local hit = util.TraceLine({
        start = projector.pos, endpos = projector.pos + forward * projector.far, filter = state.ply, mask = MASK_OPAQUE,
    })
    if not hit.Hit or hit.HitSky then
        state.bounceTarget = nil
        return
    end
    local surface = render.GetSurfaceColor(projector.pos, projector.pos + forward * projector.far)
    -- The lookup only knows brushes; models fall back to a mid grey.
    if surface.x + surface.y + surface.z < 0.02 then surface = Vector(0.4, 0.4, 0.4) end
    local distance = hit.HitPos:Distance(projector.pos)
    state.bounceTarget = {
        pos = hit.HitPos + hit.HitNormal * math.Clamp(distance * 0.12, 10, 48),
        surface = surface,
        distance = distance,
    }
end

hook.Add("Think", "BLR_FlashlightBounce", function()
    local dt = FrameTime()
    for ply, state in pairs(F.states) do
        local lit = cfg.bounce.value > 0 and state.projector.on and (ply == LocalPlayer() or state.projector.engine ~= nil)
        if lit and (state.nextBounce or 0) < RealTime() then
            state.nextBounce = RealTime() + SAMPLE_INTERVAL
            sample(state)
        end
        local target = lit and state.bounceTarget
        local light = state.bounce
        if target and not light then
            light = BLR.Lights.Create({ priority = 3, on = false, pos = Vector(target.pos) })
            state.bounce = light
        end
        if light then
            light.on = target ~= nil and target ~= false
            if light.on then
                local blend = 1 - math.exp(-14 * dt)
                local color, surface = state.projector.color, target.surface
                if light.pos:DistToSqr(target.pos) > 250 * 250 then light.pos = Vector(target.pos) end
                light.pos = LerpVector(blend, light.pos, target.pos)
                light.r = Lerp(blend, light.r, math.min(255, color.r * surface.x * 1.4))
                light.g = Lerp(blend, light.g, math.min(255, color.g * surface.y * 1.4))
                light.b = Lerp(blend, light.b, math.min(255, color.b * surface.z * 1.4))
                -- The same light spread over a bigger patch leaves less for each point.
                local spread = math.max(target.distance, 90)
                local wanted = state.projector.brightness * cfg.bounce.value * math.min(1, 200 / spread) * 0.42
                light.intensity = Lerp(blend, light.intensity, wanted)
                light.size = math.Clamp(140 + target.distance * 0.35, 140, 420)
            end
        end
    end
end)
