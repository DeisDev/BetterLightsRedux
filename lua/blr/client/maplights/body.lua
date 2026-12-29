-- The engine leaves the player out of their own first-person view, shadows
-- included. A stand-in copies their pose and is only drawn into the shadow maps
-- of map lights, never into the view or in front of their own flashlight.

local M = BLR.MapLights
local cfg = M.cfg
local IsValid = IsValid

local body, held

local function remove()
    if IsValid(held) then held:Remove() end
    if IsValid(body) then body:Remove() end
    body, held = nil, nil
end

-- While a shadow map is drawn, the eye is at the light it belongs to.
local function isMapLightPass(flags)
    if bit.band(flags or 0, STUDIO_SHADOWDEPTHTEXTURE) == 0 then return false end
    local eye = EyePos()
    for light in pairs(M.active) do
        if light.pos:DistToSqr(eye) < 1 then return true end
    end
    return false
end

local function copyPose(ent, count)
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    ply:SetupBones()
    for i = 0, count - 1 do
        -- Bones the model has but never uses can't be written.
        local matrix = ent:GetBoneName(i) ~= "__INVALIDBONE__" and ply:GetBoneMatrix(i)
        if matrix then ent:SetBoneMatrix(i, matrix) end
    end
end

local function create(ply)
    remove()
    body = ClientsideModel(ply:GetModel())
    if not IsValid(body) then return end
    body:DrawShadow(false)
    body:AddCallback("BuildBonePositions", copyPose)
    body.RenderOverride = function(self, flags)
        if not isMapLightPass(flags) then return end
        self:DrawModel(flags)
        if IsValid(held) then held:DrawModel(flags) end
    end
end

local function hold(ply)
    local wep = ply:GetActiveWeapon()
    local model = IsValid(wep) and wep:GetModel() or ""
    if IsValid(held) and held:GetModel() == model then return end
    if IsValid(held) then held:Remove() end
    held = nil
    if model == "" or not util.IsValidModel(model) then return end
    held = ClientsideModel(model)
    if not IsValid(held) then return end
    held:SetNoDraw(true)
    held:SetParent(body)
    held:AddEffects(EF_BONEMERGE)
end

hook.Add("Think", "BLR_MapLightsBody", function()
    local ply = LocalPlayer()
    if next(M.active) == nil or not (cfg.ownShadow.value and IsValid(ply) and ply:Alive() and BLR.Weapons.InFirstPerson(ply)) then
        if body then remove() end
        return
    end
    if not IsValid(body) or body:GetModel() ~= ply:GetModel() then create(ply) end
    if not IsValid(body) then return end
    body:SetPos(ply:GetPos())
    hold(ply)
end)
