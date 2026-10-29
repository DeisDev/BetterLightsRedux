-- Optional flashlight extras: shared looks and custom switch sounds.

local F = BLR.Flashlight
local cfg = F.cfg
local looks = setmetatable({}, { __mode = "k" })

local function sendLook(ply, look, target)
    net.Start("blr_look")
    net.WriteEntity(ply)
    F.WriteLook(look)
    if target then net.Send(target) else net.SendOmit(ply) end
end

net.Receive("blr_look", function(_, ply)
    if BLR.Throttle(ply, "look", 0.4) then return end
    looks[ply] = F.ReadLook()
    sendLook(ply, looks[ply])
end)

hook.Add("BLR_PlayerReady", "BLR_Looks", function(ply)
    for other, look in pairs(looks) do
        if IsValid(other) and other ~= ply then sendLook(other, look, ply) end
    end
end)

-- The stock click comes from here, so only the server can swap it. Clients that
-- run the addon play the new one themselves.
local STOCK = BLR.Util.Set("hl2player.flashlighton", "hl2player.flashlightoff")

hook.Add("EntityEmitSound", "BLR_Flashlight", function(data)
    if not (cfg.enabled.value and cfg.sounds.value and BLR.Active()) then return end
    if data.OriginalSoundName and STOCK[string.lower(data.OriginalSoundName)] then return false end
end)
