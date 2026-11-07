-- ProjectileMod+ replaces every bullet with a projectile and cancels the
-- original, so guns that only fire bullets never announce a shot. Its own hook
-- returns false exactly when it has taken one over.

local HOOK = "projectiles"

local function original()
    local hooks = hook.GetTable().EntityFireBullets
    return hooks and hooks[HOOK]
end

BLR.RegisterCompat({
    id = "projectilemod", name = "ProjectileMod+",
    detect = function() return istable(projectiles) and original() ~= nil end,
    install = function(compat)
        if CLIENT then return end
        local fire = original()
        hook.Add("EntityFireBullets", HOOK, function(shooter, data)
            local result = fire(shooter, data)
            if result == false and compat.enabled.value then
                -- Some guns fire from the weapon itself.
                local owner = IsValid(shooter) and shooter:IsWeapon() and shooter:GetOwner()
                BLR.ReportShot(IsValid(owner) and owner or shooter)
            end
            return result
        end)
    end,
})
