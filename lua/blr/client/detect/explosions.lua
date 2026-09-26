-- The engine plays "BaseExplosionEffect.Sound" on the client exactly once for
-- every explosion it draws, at the exact position. That covers env_explosion,
-- barrels, grenades, rockets, bombs and any addon using the Explosion effect.

local X = BLR.Explosions or { effects = {} }
BLR.Explosions = X

local lastPos, lastTime = Vector(), 0

--- Lights an explosion. options = { type = flash id, color, scale, sizeScale }
function BLR.Explode(pos, options)
    options = options or {}
    -- Some addons draw the stock effect and their own at the same spot.
    if CurTime() - lastTime < 0.06 and lastPos:DistToSqr(pos) < 96 * 96 then return end
    if hook.Run("BLR_PreExplosion", pos, options) == false then return end
    lastPos, lastTime = Vector(pos), CurTime()
    -- Lifted off the ground so the floor catches light instead of hiding it.
    BLR.EmitFlash(options.type or "explosion", pos + Vector(0, 0, 24), options)
end

--- Lights up a Lua explosion effect that doesn't use the engine's one.
function BLR.RegisterExplosionEffect(pattern, options)
    BLR.WatchEffect(pattern, function(shot)
        BLR.Explode(shot.origin, table.Merge({ color = shot.color }, options or {}))
    end)
end

BLR.RegisterExplosionEffect("^mwb_grenade_explosion$")
BLR.RegisterExplosionEffect("^mwb_rpg_explosion$")
BLR.RegisterExplosionEffect("^tfa_explosion")
BLR.RegisterExplosionEffect("^cw_.*explosion")
BLR.RegisterExplosionEffect("^m9k_.*explo")
