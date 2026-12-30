local UI = BLR.UI
local L = BLR.L
local M = BLR.MapLights

-- Kept per map, so it isn't one of the registered settings.
local MAP_BRIGHTNESS = { id = "maplights.map_brightness", type = "number", min = 0, max = 4, decimals = 2, default = 1, format = "percent" }

UI.SetBuilder("maplights", function(page)
    local other = GetConVar("dlas_enabled")
    if other and other:GetBool() then page:Note(L("blr.maplights.dlas"), "error") end
    page:Note(L("blr.maplights.budget"), "information")

    UI.FillSettings(page, UI.PageSettings("maplights"))

    if UI.serverMode then return end
    local map = page:Group(L("blr.maplights.this_map", { map = game.GetMap() }), "maplights_map")
    local function off() return not M.cfg.enabled.value end

    local found = map:Add(UI.Line(L("blr.maplights.found"))):AddSide(vgui.Create("DLabel"))
    found:SetFont("BLR.Text")
    found:SetTextColor(UI.Colors.muted)
    found:SetContentAlignment(6)
    found:SetWide(160)
    found.Think = function(self)
        local text = off() and L("blr.state.off") or L("blr.maplights.in_use", { total = #M.lights, active = table.Count(M.active) })
        if self:GetText() ~= text then self:SetText(text) end
    end

    local slider = map:Add(UI.Line(L("blr.setting.maplights.map_brightness"), L("blr.setting.maplights.map_brightness.help"))):AddSide(vgui.Create("BLR.Slider"))
    slider:Setup(MAP_BRIGHTNESS)
    slider.get, slider.set, slider.disabled = M.GetMapBrightness, M.SetMapBrightness, off

    local line = map:Add(UI.Line(L("blr.maplights.pick"), L("blr.maplights.pick.help")))
    for _, spec in ipairs({
        { text = L("blr.maplights.pick.start"), onClick = M.Pick, disabled = off },
        { text = L("blr.maplights.reset"), onClick = M.ResetMap, disabled = off },
    }) do
        local button = line:AddSide(vgui.Create("BLR.Button"))
        table.Merge(button:GetTable(), spec)
        button:Fit()
    end
end)
