-- For people adding lights or chasing a missing one. Everything here works only
-- while the game's own "developer" console variable is on.

local UI = BLR.UI
local L = BLR.L
local S = BLR.Settings

local function add(name, section, depends)
    return S.Add({ id = "developer." .. name, page = "developer", section = section, default = false, personal = true, depends = depends })
end

local showOrigins = add("show_origins", "overlay")
local showNames = add("show_names", "overlay", "developer.show_origins")
local logShots = add("log_shots", "shots")

local MAX_SHOTS = 15
local shots = {}
-- The entity being inspected. kept is set while it was picked with a click.
local target, kept

local function lightName(light)
    local def = light.glow and BLR.Glows.byId[light.glow]
    if not def then return L("blr.developer.other_light") end
    return def.title or UI.CardTitle("glow." .. light.glow)
end

local function flashName(flash)
    local def = flash.id and BLR.FlashTypes[flash.id]
    if not def then return L("blr.page.muzzle") end
    return def.title or UI.CardTitle("flash." .. flash.id)
end

hook.Add("PostDrawTranslucentRenderables", "BLR_Debug", function(depth, sky)
    if depth or sky or not UI.DeveloperMode() then return end
    if IsValid(target) and IsValid(UI.window) then
        render.DrawWireframeBox(target:GetPos(), target:GetAngles(), target:OBBMins(), target:OBBMaxs(), UI.Colors.accent, false)
    end
    if not showOrigins.value then return end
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

hook.Add("HUDPaint", "BLR_Debug", function()
    if not (showOrigins.value and showNames.value and UI.DeveloperMode()) then return end
    local function name(pos, text)
        local at = pos:ToScreen()
        if at.visible then draw.SimpleTextOutlined(text, "BLR.Text", at.x, at.y - 14, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, color_black) end
    end
    for _, light in ipairs(BLR.Lights.active) do name(light.pos, lightName(light)) end
    for _, flash in pairs(BLR.Flashes.active) do name(flash.pos, flashName(flash)) end
end)

hook.Add("BLR_PostMuzzleFlash", "BLR_Debug", function(info)
    if not UI.DeveloperMode() then return end
    local shooter = info.owner:IsPlayer() and info.owner:Nick() or info.owner:GetClass()
    table.insert(shots, 1, {
        time = CurTime(), weapon = info.weapon:GetClass(), shooter = shooter, source = info.source,
        power = string.format("%.2f", info.intensity), suppressed = info.suppressed, color = info.color,
    })
    shots[MAX_SHOTS + 1] = nil
    if not logShots.value then return end
    print(string.format("[BLR] %s fired %s | source %s | power %.2f | %s | muzzle %s", tostring(info.owner), info.weapon:GetClass(), info.source,
        info.intensity, info.suppressed and "suppressed" or "open", tostring(info.pos)))
end)

local function buildLights(page, defs)
    UI.FillSettings(page, defs, { title = L("blr.section.overlay") })

    local budget = page:Group(L("blr.developer.budget"), "developer_budget")
    local function meter(name, read)
        budget:Add(UI.Line(L("blr.developer." .. name))):AddSide(vgui.Create("BLR.Meter")).read = function()
            local used, limit, waiting = read()
            local text = L(waiting and waiting > 0 and "blr.developer.waiting" or "blr.developer.used", { used = used, limit = limit, waiting = waiting })
            return used, limit, text
        end
    end
    local Perf = BLR.Performance
    meter("lights", function()
        local used = #BLR.Lights.active
        return used, Perf.lights.value, math.max((BLR.Lights.total or 0) - used, 0)
    end)
    meter("flashes", function() return table.Count(BLR.Flashes.active), Perf.flashes.value end)
    local function beams(shadowed)
        local used = 0
        for projector in pairs(BLR.Projectors.list) do
            if projector.engine and (not shadowed or projector.applied.shadows) then used = used + 1 end
        end
        return used
    end
    meter("beams", function()
        local used = beams(false)
        return used, Perf.projectors.value, math.max((BLR.Projectors.total or 0) - used, 0)
    end)
    meter("beam_shadows", function() return beams(true), Perf.projectorShadows.value end)
    budget:Add(UI.Line(L("blr.developer.tracked"))):AddSide(vgui.Create("BLR.Value")).read = function() return table.Count(BLR.Glows.instances) end

    local list = page:Group(L("blr.developer.list"), "developer_list"):Add(vgui.Create("BLR.Table"))
    list.empty = L("blr.developer.list.none")
    list.columns = {
        { title = L("blr.developer.column.light") },
        { title = L("blr.developer.column.entity"), width = 170 },
        { title = L("blr.developer.column.strength"), width = 60, right = true },
        { title = L("blr.developer.column.distance"), width = 64, right = true },
    }
    list.read = function()
        local eye, rows = EyePos(), {}
        for _, light in ipairs(BLR.Lights.active) do
            local distance = light.pos:Distance(eye)
            rows[#rows + 1] = {
                lightName(light), IsValid(light.ent) and light.ent:GetClass() or "-", string.format("%.2f", light.intensity * light.level),
                L("blr.unit.units", { value = math.Round(distance) }), color = Color(light.r, light.g, light.b), distance = distance,
            }
        end
        table.SortByMember(rows, "distance", true)
        return rows
    end
end

-- What the inspector shows, in order. read(ent) returns text, or nothing to show a dash.
local FACTS = {
    { id = "class", read = function(ent) return ent:GetClass() end },
    { id = "model", read = function(ent) return ent:GetModel() end },
    { id = "skin", read = function(ent) return tostring(ent:GetSkin() or 0) end },
    { id = "attachments", read = function(ent)
        local names = {}
        for i, attachment in ipairs(ent:GetAttachments() or {}) do names[i] = attachment.id .. " " .. attachment.name end
        return table.concat(names, ", ")
    end },
    { id = "glows", read = function(ent)
        local names = {}
        for i, instance in ipairs(BLR.Glows.instances[ent] or {}) do names[i] = instance.def.title or UI.CardTitle("glow." .. instance.def.id) end
        return table.concat(names, ", ")
    end },
    { id = "base", read = function(ent)
        local adapter = ent:IsWeapon() and BLR.Weapons.AdapterFor(ent)
        return adapter and adapter.name
    end },
}

local function read(fact)
    local text = IsValid(target) and fact.read(target)
    return text and text ~= "" and text or "-"
end

local function buildInspect(page)
    page:Note(L("blr.developer.inspect.help"), "information")
    page:Buttons({
        {
            text = L("blr.developer.inspect.weapon"), icon = "accept",
            onClick = function() target, kept = LocalPlayer():GetActiveWeapon(), true end,
            disabled = function() return not IsValid(LocalPlayer():GetActiveWeapon()) end,
        },
        { text = L("blr.developer.inspect.release"), icon = "cancel", onClick = function() kept = false end, disabled = function() return not kept end },
        {
            text = L("blr.developer.inspect.copy"), icon = "page_copy", disabled = function() return not IsValid(target) end,
            onClick = function()
                local lines = {}
                for i, fact in ipairs(FACTS) do lines[i] = L("blr.developer." .. fact.id) .. ": " .. read(fact) end
                SetClipboardText(table.concat(lines, "\n"))
            end,
        },
    })
    local state = page:Heading("")
    state.Think = function(self)
        local text = kept and IsValid(target) and L("blr.developer.inspect.kept", { class = target:GetClass() }) or L("blr.developer.inspect.pointing")
        if self:GetText() ~= text then self:SetText(text) end
    end

    local facts = page:Group()
    for _, fact in ipairs(FACTS) do
        local line = facts:Add(UI.Line(L("blr.developer." .. fact.id), "-"))
        local copy = line:AddSide(vgui.Create("BLR.IconButton"))
        copy.icon = "page_copy"
        copy.disabled = function() return line.help:GetText() == "-" end
        copy.onClick = function() SetClipboardText(line.help:GetText()) end
        copy:SetTooltip(L("blr.action.copy"))
        local think = line.Think
        line.Think = function(self)
            think(self)
            local text = read(fact)
            if self.help:GetText() ~= text then self.help:SetText(text) end
        end
    end

    local function pointed()
        return util.TraceLine({ start = EyePos(), endpos = EyePos() + gui.ScreenToVector(gui.MousePos()) * 8192, filter = LocalPlayer() }).Entity
    end
    page.Think = function()
        if kept and IsValid(target) then return end
        kept = false
        -- Over the window the last thing pointed at stays, so its buttons can be reached.
        if not vgui.IsHoveringWorld() then return end
        local ent = pointed()
        target = IsValid(ent) and ent or nil
    end
    hook.Add("GUIMousePressed", page, function(self, code)
        if code ~= MOUSE_LEFT or not self:IsVisible() then return end
        if kept then kept = false return end
        local ent = pointed()
        if IsValid(ent) then target, kept = ent, true end
    end)
    page.OnRemove = function() target, kept = nil, nil end
end

local function buildShots(page, defs)
    local group = page:Group(L("blr.developer.recent"), "developer_shots")
    local list = group:Add(vgui.Create("BLR.Table"))
    list.empty = L("blr.developer.recent.none")
    list.columns = {
        { title = L("blr.developer.column.weapon") },
        { title = L("blr.developer.column.shooter"), width = 84 },
        { title = L("blr.developer.column.source"), width = 92 },
        { title = L("blr.developer.column.power"), width = 44, right = true },
        { title = L("blr.developer.column.age"), width = 40, right = true },
    }
    list.read = function()
        local rows, power = {}, list.columns[4]
        power.width = 44
        for i, shot in ipairs(shots) do
            if shot.suppressed then power.width = 110 end
            rows[i] = {
                shot.weapon, shot.shooter, L("blr.developer.source." .. shot.source),
                shot.suppressed and L("blr.developer.power.suppressed", { power = shot.power }) or shot.power,
                L("blr.unit.seconds", { value = math.floor(CurTime() - shot.time) }), color = shot.color,
            }
        end
        return rows
    end
    page:Buttons({
        { text = L("blr.action.try"), icon = "eye", onClick = BLR.Muzzle.Preview, disabled = function() return not IsValid(LocalPlayer():GetActiveWeapon()) end },
        { text = L("blr.developer.recent.clear"), icon = "bin", onClick = function() shots = {} end, disabled = function() return #shots == 0 end },
    })
    UI.FillSettings(page, defs, { title = L("blr.section.shots") })
end

local BUILD = { lights = buildLights, inspect = buildInspect, shots = buildShots }

UI.SetBuilder("developer", function(_, window)
    window:Tabs(UI.PageSettings("developer"), function(page, defs, tab) BUILD[tab](page, defs) end)
end)
