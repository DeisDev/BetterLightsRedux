-- Modern Warfare Base. In the shooter's own view it shakes the viewmodel once
-- per shot. Everyone else only gets the "MuzzleFlash" particle, played by an
-- animation event that fast guns can skip.

local W = BLR.Weapons

-- The light belongs to an attachment object that draws itself, so that one
-- object is told to stand down while our beam is on.
local function takeOver(attachment)
    if attachment.BLRTaken then return end
    attachment.BLRTaken = true
    local original = attachment.DrawFlashlight
    attachment.DrawFlashlight = function(self, wep, model)
        if BLR.Active() and BLR.Flashlight.cfg.enabled.value and W.byId.mwbase.flashlightEnabled.value then
            self:RemoveFlashlightStuffFromModel(model)
            return
        end
        return original(self, wep, model)
    end
end

-- Suppressors and flash hiders carry no flag, only their names.
local function quiet(name)
    name = string.lower(name or "")
    for _, word in ipairs({ "silencer", "suppress", "flashhider" }) do
        if string.find(name, word, 1, true) then return true end
    end
    return false
end

BLR.RegisterWeaponBase({
    id = "mwbase", name = "Modern Warfare Base",
    bases = { "mg_base" },
    methods = {
        ShakeViewModel = function(wep, viewModel)
            return W.InFirstPerson(wep:GetOwner()) and { model = isentity(viewModel) and viewModel or nil }
        end,
    },
    entityMethods = {
        mg_viewmodel = {
            HandleParticle = function(viewModel, particle, attachment)
                local wep = viewModel:GetOwner()
                if particle ~= "MuzzleFlash" or not IsValid(wep) or W.InFirstPerson(wep:GetOwner()) then return end
                return wep, { model = viewModel, name = attachment }
            end,
        },
    },
    muzzle = function(wep, first, shot)
        local model = IsValid(shot.model) and shot.model or wep:GetViewModel()
        if not first then
            local hand = model.GetHand and model:GetHand()
            model = wep.GetTPIKEffectModel and wep:GetTPIKEffectModel(hand)
            if not IsValid(model) then model = wep.GetAkimboWorldEffectModel and wep:GetAkimboWorldEffectModel(hand) end
        end
        if not IsValid(model) then return end
        local name = shot.name or "muzzle"
        if model.FindAttachment then
            local ent, id = model:FindAttachment(name)
            if id and id > 0 then return W.Attachment(ent, id) end
        end
        return W.Attachment(model, name)
    end,
    suppressed = function(wep)
        if quiet(wep.ParticleEffects and wep.ParticleEffects.MuzzleFlash) then return true end
        for _, att in pairs(wep.GetAllAttachmentsInUse and wep:GetAllAttachmentsInUse() or {}) do
            if quiet(att.ClassName) or quiet(att.Name) then return true end
        end
        return false
    end,
    flashlight = function(wep, first)
        local attachment = wep.GetFlashlightAttachment and wep:GetFlashlightAttachment()
        if not (attachment and attachment.Flashlight) then return end
        takeOver(attachment)
        if not wep:HasFlag("FlashlightOn") or wep:HasFlag("Holstering") then return end
        return W.Attachment(first and attachment.m_Model or attachment.m_TpModel, attachment.Flashlight.Attachment)
    end,
})
