-- Stores the settings this server forces and sends them to players.

local P = BLR.Policy
local S = BLR.Settings

for _, name in ipairs({ "blr_hello", "blr_policy", "blr_policy_edit", "blr_denied", "blr_shot", "blr_event", "blr_look" }) do
    util.AddNetworkString(name)
end

local FOLDER = "betterlights_redux"
local FILE = FOLDER .. "/server_policy.json"
local forced = {}

local function load()
    local text = file.Read(FILE, "DATA")
    if not text then return end
    local saved = util.JSONToTable(text, false, true)
    if not saved then
        -- Keep the broken file for its owner to look at; the next save would overwrite it.
        file.Write(FOLDER .. "/server_policy_broken.json", text)
        ErrorNoHalt("[Better Lights Redux] data/" .. FILE .. " isn't valid JSON. No settings are forced. A copy is in server_policy_broken.json.\n")
        return
    end
    for id, value in pairs(saved.forced or {}) do forced[id] = P.Clean(id, value) end
    S.SetForced(forced)
end

local function save()
    file.CreateDir(FOLDER)
    file.Write(FILE, util.TableToJSON({ version = 1, forced = forced }, true))
end

local function send(ply)
    BLR.Access.CanManage(ply, function(allowed)
        if not IsValid(ply) then return end
        net.Start("blr_policy")
        net.WriteString(BLR.Version)
        net.WriteUInt(BLR.Protocol, 8)
        net.WriteBool(allowed)
        P.Write(forced)
        net.Send(ply)
    end)
end

local function broadcast()
    for _, ply in player.Iterator() do
        if ply.BLRReady then send(ply) end
    end
end

-- One request per interval per player; extra ones are dropped.
function BLR.Throttle(ply, key, interval)
    local field = "BLRNext_" .. key
    if (ply[field] or 0) > CurTime() then return true end
    ply[field] = CurTime() + interval
    return false
end

net.Receive("blr_hello", function(_, ply)
    if BLR.Throttle(ply, "hello", 1) then return end
    ply.BLRReady = true
    send(ply)
    hook.Run("BLR_PlayerReady", ply)
end)

net.Receive("blr_policy_edit", function(_, ply)
    if BLR.Throttle(ply, "edit", 0.1) then return end
    local values, cleared = P.Read(), P.Read()
    BLR.Access.CanManage(ply, function(allowed)
        if not IsValid(ply) then return end
        if not allowed then
            net.Start("blr_denied")
            net.Send(ply)
            return
        end
        local edits = 0
        for id, text in pairs(values) do
            edits = edits + 1
            if edits > P.MaxEdits then break end
            local clean = P.Clean(id, text)
            if clean ~= nil then forced[id] = clean end
        end
        for _, id in pairs(cleared) do forced[id] = nil end
        S.SetForced(forced)
        save()
        broadcast()
        ServerLog(string.format("[Better Lights Redux] %s <%s> changed server settings\n", ply:Nick(), ply:SteamID()))
    end)
end)

-- Loaded once every addon has registered its settings, so theirs can be forced too.
hook.Add("BLR_Loaded", "BLR_Policy", load)
