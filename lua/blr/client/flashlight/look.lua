-- Sharing how a flashlight looks, and custom switch sounds. Both need the addon
-- on the server; without it these hooks simply never fire.

local F = BLR.Flashlight
local S = BLR.Settings
local cfg = F.cfg

local function send()
    if not (BLR.Link.present and cfg.shareLook.value) then return end
    net.Start("blr_look")
    F.WriteLook(F.LookOf(LocalPlayer()))
    net.SendToServer()
end

local function queue() timer.Create("BLR_SendLook", 0.6, 1, send) end

for _, name in ipairs({ "color", "cookie", "texture", "fov", "brightness", "shareLook" }) do S.OnChange(cfg[name], "look", queue) end
hook.Add("BLR_ServerLink", "BLR_Look", function(present) if present then queue() end end)

net.Receive("blr_look", function()
    local ply = net.ReadEntity()
    local look = F.ReadLook()
    if IsValid(ply) and ply:IsPlayer() then F.looks[ply] = look end
end)

hook.Add("BLR_FlashlightChanged", "BLR_Sounds", function(ply, on)
    if not (BLR.Link.present and cfg.sounds.value) or not IsValid(ply) or not ply:Alive() then return end
    ply:EmitSound(on and "betterlights_redux/flashlight_on.wav" or "betterlights_redux/flashlight_off.wav", 60, 100, cfg.volume.value, CHAN_ITEM)
end)
