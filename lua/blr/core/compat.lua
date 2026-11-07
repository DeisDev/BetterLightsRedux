-- Support for other addons that need more than the registries offer. Each one
-- is a small file or a hook in the other addon, never a special case in the
-- detection or lighting code.

local S = BLR.Settings
local C = BLR.Compat or { list = {}, byId = {} }
BLR.Compat = C

--- Registers support for another addon.
-- compat = { id, name, detect, install }
--   detect   function() return true when the other addon is running here
--   install  function(compat) run once, after every addon has loaded, if detect said yes.
--            compat.enabled.value says whether the player left it switched on
function BLR.RegisterCompat(compat)
    assert(compat.id and compat.name and compat.detect, "compat needs id, name and detect")
    if C.byId[compat.id] then table.RemoveByValue(C.list, C.byId[compat.id]) end
    C.byId[compat.id] = compat
    C.list[#C.list + 1] = compat
    compat.enabled = S.Add({
        id = "compatibility." .. compat.id, page = "compatibility", section = "addons", default = true,
        label = "blr.compatibility.addon", card = "base." .. compat.id, title = compat.name,
    })
    if C.ready then C.Start(compat) end
    return compat
end

function C.Start(compat)
    if compat.present or not BLR.Util.CallForeign(compat.id .. " detect", compat.detect) then return end
    compat.present = true
    if compat.install then BLR.Util.CallForeign(compat.id .. " install", compat.install, compat) end
end

hook.Add("InitPostEntity", "BLR_Compat", function()
    C.ready = true
    for _, compat in ipairs(C.list) do C.Start(compat) end
end)
