-- What the server offers. Everything works without it; options marked
-- needsServer stay disabled until the server answers.

local P = BLR.Policy
local Link = BLR.Link or { present = false, canManage = false, busy = false }
BLR.Link = Link

local function hello()
    -- An unregistered name means the server doesn't run the addon.
    if util.NetworkStringToID("blr_hello") == 0 then
        hook.Run("BLR_ServerLink", false)
        return
    end
    net.Start("blr_hello")
    net.WriteUInt(BLR.Protocol, 8)
    net.SendToServer()
end

hook.Add("InitPostEntity", "BLR_Link", hello)

net.Receive("blr_policy", function()
    Link.version = net.ReadString()
    Link.compatible = net.ReadUInt(8) == BLR.Protocol
    Link.canManage = net.ReadBool()
    local first = not Link.present
    Link.present = true
    Link.busy = false
    BLR.Settings.SetForced(P.Read())
    if first then hook.Run("BLR_ServerLink", true) end
end)

net.Receive("blr_denied", function()
    Link.busy = false
    Link.canManage = false
    hook.Run("BLR_PolicyChanged")
    notification.AddLegacy(BLR.L("blr.notice.not_allowed"), NOTIFY_ERROR, 4)
end)

--- Asks the server to force values. edits = { [id] = encoded text, or false to stop forcing }
function Link.Edit(edits)
    if not Link.present then return end
    local values, cleared = {}, {}
    for id, text in pairs(edits) do
        if text == false then cleared[#cleared + 1] = id else values[id] = text end
    end
    Link.busy = true
    net.Start("blr_policy_edit")
    P.Write(values)
    P.Write(cleared)
    net.SendToServer()
end
