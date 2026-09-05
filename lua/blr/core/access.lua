-- Who may change server policy. Any CAMI admin mod can grant the privilege.

local A = BLR.Access or {}
BLR.Access = A

A.Privilege = "betterlights_redux.manage"

CAMI.RegisterPrivilege({
    Name = A.Privilege,
    MinAccess = "superadmin",
    Description = "Change Better Lights Redux settings for everyone on the server",
})

local allowAdmins = CreateConVar("blr_admins_can_manage", "0", { FCVAR_ARCHIVE, FCVAR_REPLICATED },
    "Let every admin change Better Lights Redux server settings, not only superadmins", 0, 1)

function A.CanManage(ply, callback)
    if game.SinglePlayer() or ply:IsListenServerHost() then return callback(true) end
    if allowAdmins:GetBool() and ply:IsAdmin() then return callback(true) end
    CAMI.PlayerHasAccess(ply, A.Privilege, function(allowed) callback(allowed == true) end)
end
