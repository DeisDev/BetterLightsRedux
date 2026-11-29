-- Live numbers, light markers and a lookup tool for people adding lights.

local UI = BLR.UI
local L = BLR.L
local S = BLR.Settings

local showOrigins = S.Add({ id = "developer.show_origins", page = "developer", section = "debug", default = false, forcible = false })
local logShots = S.Add({ id = "developer.log_shots", page = "developer", section = "debug", default = false, forcible = false })

hook.Add("PostDrawTranslucentRenderables", "BLR_Debug", function(depth, sky)
    if depth or sky or not showOrigins.value then return end
    render.SetColorMaterial()
    for _, light in ipairs(BLR.Lights.active) do
        local color = Color(light.r, light.g, light.b)
        render.DrawSphere(light.pos, 1.5, 8, 8, color)
        render.DrawWireframeSphere(light.pos, light.size, 12, 8, ColorAlpha(color, 40), true)
    end
    for _, flash in pairs(BLR.Flashes.active) do render.DrawSphere(flash.pos, 2.5, 8, 8, color_white) end
    for projector in pairs(BLR.Projectors.list) do
        if projector.engine then render.DrawLine(projector.pos, projector.pos + projector.ang:Forward() * 48, projector.color, true) end
    end
end)

hook.Add("BLR_PostMuzzleFlash", "BLR_Debug", function(info)
    if not logShots.value then return end
    print(string.format("[BLR] %s fired %s | source %s | power %.2f | %s | muzzle %s", tostring(info.owner), info.weapon:GetClass(), info.source,
        info.intensity, info.suppressed and "suppressed" or "open", tostring(info.pos)))
end)

--- What the lookup tool knows about an entity, as lines of text.
local function describe(ent)
    local lines = { ent:GetClass(), ent:GetModel() or "", L("blr.developer.skin", { skin = ent:GetSkin() or 0 }) }
    local names = {}
    for _, attachment in ipairs(ent:GetAttachments() or {}) do names[#names + 1] = attachment.id .. " " .. attachment.name end
    lines[#lines + 1] = L("blr.developer.attachments", { names = #names > 0 and table.concat(names, ", ") or "-" })
    if ent:IsWeapon() then
        local adapter = BLR.Weapons.AdapterFor(ent)
        lines[#lines + 1] = L("blr.developer.base", { name = adapter and adapter.name or "-" })
    end
    return lines
end

UI.SetBuilder("developer", function(page)
    local stats = page:Group()
    local function stat(name, read)
        local value = stats:Add(UI.Line(L("blr.developer." .. name))):AddSide(vgui.Create("DLabel"))
        value:SetFont("BLR.Text")
        value:SetContentAlignment(6)
        value:SetWide(80)
        value.Think = function(self) self:SetText(read()) end
    end
    stat("lights", function() return string.format("%d / %d", #BLR.Lights.active, BLR.Lights.total or 0) end)
    stat("flashes", function() return table.Count(BLR.Flashes.active) end)
    stat("projectors", function()
        local total = BLR.Projectors.total or 0
        return string.format("%d / %d", math.min(total, BLR.Performance.projectors.value), total)
    end)
    stat("tracked", function() return table.Count(BLR.Glows.instances) end)
    UI.FillSettings(page, UI.PageSettings("developer"))

    page:Heading(L("blr.developer.lookup"))
    local target = LocalPlayer():GetEyeTrace().Entity
    if not IsValid(target) then target = LocalPlayer():GetActiveWeapon() end
    if IsValid(target) then
        local lines = describe(target)
        for _, line in ipairs(lines) do page:Note(line) end
        page:Buttons({ { text = L("blr.action.copy"), icon = "page_copy", onClick = function() SetClipboardText(table.concat(lines, "\n")) end } })
    end
    page:Note(L("blr.developer.lookup.help"))
end)
