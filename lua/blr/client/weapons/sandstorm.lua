-- Sandstorm SWEP Base. SandSwepFX.WeaponShot draws one shot, for the shooter
-- and for everyone else. It announces the exact muzzle through the
-- SandSwep_MuzzleFlash hook, already corrected for the viewmodel's own FOV.

local W = BLR.Weapons
local announced

local function shotFrame(wep, first)
    if first then return wep:GetOwner():EyePos(), wep:GetOwner():EyeAngles() end
    return wep:GetPos(), wep:GetAngles()
end

local function lightReplaced(wep)
    return BLR.Active() and BLR.Flashlight.cfg.enabled.value and W.byId.sandstorm.flashlightEnabled.value
        and (wep:GetOwner() == LocalPlayer() or BLR.Flashlight.cfg.others.value)
end

BLR.RegisterWeaponBase({
    id = "sandstorm", name = "Sandstorm SWEP Base",
    bases = { "weapon_sand_base" },
    reportsShots = true,
    install = function()
        hook.Add("SandSwep_MuzzleFlash", "BLR_Sandstorm", function(_, pos) announced = pos end)

        local shoot = SandSwepFX.WeaponShot
        SandSwepFX.WeaponShot = function(wep, thirdPerson)
            if not (BLR.Active() and IsValid(wep)) then return shoot(wep, thirdPerson) end
            announced = nil
            local color = W.CaptureLight(shoot, wep, thirdPerson)
            -- Nothing is announced for a flash hider, which hides the flash completely.
            if not announced then return end
            local origin, angles = shotFrame(wep, not thirdPerson)
            local offset = WorldToLocal(announced, angle_zero, origin, angles)
            BLR.Muzzle.Fire(wep, "effect", { color = color, offset = offset })
        end

        -- The base's beams belong to this hook and go away once the light has no device.
        local draw, hiding = hook.GetTable().Think.SandSwep_Lights, false
        local base = weapons.GetStored("weapon_sand_base")
        local featureOf = base.GetFeatureDef
        base.GetFeatureDef = function(wep, feature)
            if hiding and feature == "Light" and lightReplaced(wep) then return end
            return featureOf(wep, feature)
        end
        hook.Add("Think", "SandSwep_Lights", function()
            hiding = true
            local ok, err = pcall(draw)
            hiding = false
            if not ok then error(err, 0) end
        end)
    end,
    defaultLight = Color(255, 160, 70),
    muzzle = function(wep, first, shot)
        if not shot.offset then return end
        local origin, angles = shotFrame(wep, first)
        return LocalToWorld(shot.offset, angle_zero, origin, angles), W.AimOf(wep:GetOwner()):Angle()
    end,
    suppressed = function(wep) return wep:IsSuppressed() end,
    flashOff = function(wep) return wep:HasFlashHider() end,
    flashlight = function(wep, first)
        if not (wep.GetLightOn and wep:GetLightOn()) then return end
        local owner = wep:GetOwner()
        local beam = first and SandSwep.TacBeam and SandSwep.TacBeam[owner]
        if beam and beam.Light and RealTime() - beam.time < 0.25 then return beam.Light.pos, beam.Light.dir:Angle() end
        return W.Attachment(IsValid(wep.SandTPIK_Model) and wep.SandTPIK_Model or wep)
    end,
})
