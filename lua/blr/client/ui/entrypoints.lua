-- Every way to reach the settings: console command, context menu icon, and the
-- spawn menu's Utilities tab.

local UI = BLR.UI
local L = BLR.L

concommand.Add("blr_menu", function(_, _, args) if args[1] then UI.Open(args[1]) else UI.Toggle() end end,
    function(command)
        local out = {}
        for _, page in ipairs(BLR.Settings.pages) do
            if UI.IsListed(page) then out[#out + 1] = command .. " " .. page.id end
        end
        return out
    end)

-- Bindable, and forwards the same request the engine's own key does.
local function toggleLights() BLR.Settings.Set("general.enabled", not BLR.Settings.Get("general.enabled")) end
concommand.Add("blr_toggle", toggleLights)

BLR.RegisterAction({ id = "menu", run = function() UI.Toggle() end })
BLR.RegisterAction({ id = "toggle", run = toggleLights })
BLR.RegisterAction({
    id = "next_lens",
    run = function()
        local lens = BLR.Flashlight.cfg.cookie
        local current = table.KeyFromValue(lens.choices, lens.value) or 1
        local id = lens.choices[current % #lens.choices + 1]
        -- "custom" is only a lens once a texture has been picked.
        if id == "custom" and not BLR.Flashlight.ResolveTexture(BLR.Flashlight.cfg.texture.value) then
            id = lens.choices[(current + 1) % #lens.choices + 1]
        end
        BLR.Settings.Set(lens.id, id)
    end,
})

list.Set("DesktopWindows", "BetterLightsRedux", {
    title = L("blr.name"),
    icon = "materials/betterlights_redux/icon64/lightbulb.png",
    init = function(_, window)
        window:Remove()
        UI.Open()
    end,
})

hook.Add("PopulateToolMenu", "BLR_Menu", function()
    spawnmenu.AddToolMenuOption("Utilities", "User", "BetterLightsRedux", L("blr.name"), "", "", function(panel)
        panel:Help(L("blr.quick.help"))
        for _, id in ipairs({ "general.enabled", "flashlight.enabled", "muzzle.enabled", "muzzle.shadows" }) do
            panel:CheckBox(UI.Label(BLR.Settings.byId[id]), BLR.Settings.byId[id].convar)
        end
        panel:Button(L("blr.quick.open"), "blr_menu", "home")
    end)
end)

hook.Add("BLR_ServerLink", "BLR_Notice", function(present)
    if present or game.SinglePlayer() or not BLR.General.announceServer.value then return end
    timer.Simple(8, function()
        chat.AddText(Color(255, 180, 84), L("blr.name") .. ": ", color_white, L("blr.notice.no_server"))
    end)
end)
