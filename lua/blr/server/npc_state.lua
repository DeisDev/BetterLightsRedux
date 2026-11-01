-- Facts about NPCs the engine keeps on the server. Sent only when they change.

local HACKABLE = BLR.Util.Set("npc_manhack", "npc_rollermine")
local tracked = {}

hook.Add("OnEntityCreated", "BLR_NPCState", function(ent)
    if HACKABLE[ent:GetClass()] then tracked[ent] = true end
end)

hook.Add("EntityRemoved", "BLR_NPCState", function(ent) tracked[ent] = nil end)

timer.Create("BLR_NPCState", 0.25, 0, function()
    for ent in pairs(tracked) do
        if IsValid(ent) then ent:SetNW2Bool("blr_hacked", ent:GetInternalVariable("m_bHackedByAlyx") == true) end
    end
end)

-- With "keep corpses" on, the corpse is a new entity that forgets what it was.
hook.Add("CreateEntityRagdoll", "BLR_NPCState", function(owner, ragdoll)
    if owner:IsNPC() then ragdoll:SetNW2String("blr_corpse", owner:GetClass()) end
end)
