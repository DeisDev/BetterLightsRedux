-- Things a player can do with a key. Each action gets a setting that holds its
-- key, shown with a key picker on the Preferences page.

local S = BLR.Settings
local A = BLR.Actions or { list = {}, byId = {} }
BLR.Actions = A

--- Registers an action.
-- action = { id, title, key, run }
--   title  name shown in the settings window; leave out to use the phrase blr.setting.key.<id>
--   key    default key name, such as "F8"; none if left out
--   run    function() called once per press
function BLR.RegisterAction(action)
    assert(action.id and isfunction(action.run), "action needs id and run")
    if A.byId[action.id] then table.RemoveByValue(A.list, A.byId[action.id]) end
    A.byId[action.id] = action
    A.list[#A.list + 1] = action
    action.setting = S.Add({
        id = "key." .. action.id, page = "options", section = "keys", type = "key", default = action.key or "",
        title = action.title, personal = true,
    })
    -- A key that was just picked is still held down; it counts from its next press.
    S.OnChange(action.setting, "actions", function() action.held = true end)
    return action
end

--- What else a key does: the console command the game has on it, or nil.
function A.GameBinding(key)
    local code = key ~= "" and input.GetKeyCode(key) or 0
    local command = code > 0 and input.LookupKeyBinding(code)
    return command and command ~= "" and command or nil
end

local function typing()
    if gui.IsConsoleVisible() or gui.IsGameUIVisible() or input.IsKeyTrapping() then return true end
    local ply = LocalPlayer()
    if IsValid(ply) and ply:IsTyping() then return true end
    local focus, window = vgui.GetKeyboardFocus(), BLR.UI.window
    if not IsValid(focus) then return false end
    return focus:GetClassName() == "TextEntry" or not (IsValid(window) and window:IsOurChild(focus))
end

hook.Add("Think", "BLR_Actions", function()
    local blocked
    for _, action in ipairs(A.list) do
        local key = action.setting.value
        if key ~= "" then
            local down = input.IsButtonDown(input.GetKeyCode(key))
            if down and not action.held then
                if blocked == nil then blocked = typing() end
                if not blocked then BLR.Util.CallForeign("action " .. action.id, action.run) end
            end
            action.held = down
        end
    end
end)
