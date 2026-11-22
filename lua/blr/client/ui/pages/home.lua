local UI = BLR.UI
local L = BLR.L
local S = BLR.Settings

-- What a page of lights is doing, in a few words.
local function status(page)
    if page.master then return L(S.Get(page.master) and "blr.state.on" or "blr.state.off") end
    local on, total = 0, 0
    for _, def in ipairs(S.list) do
        if def.page == page.id and def.card and string.EndsWith(def.id, ".enabled") then
            total = total + 1
            if def.value then on = on + 1 end
        end
    end
    return L("blr.state.count", { on = on, total = total })
end

local function button(line, spec)
    local control = line:AddSide(vgui.Create("BLR.Button"))
    table.Merge(control:GetTable(), spec)
    return control:Fit()
end

local ICONS = { default = "star", performance = "lightning", cinematic = "film" }

local function applyPreset(preset)
    local function apply() BLR.Profiles.Apply(preset.values) end
    -- Moving between presets loses nothing, so only hand-made settings need the question.
    if BLR.Profiles.Matching() then apply() return end
    UI.Ask({ title = L("blr.preset." .. preset.id), text = L("blr.preset.confirm"), confirm = L("blr.action.apply"), onConfirm = apply })
end

UI.SetBuilder("home", function(page, window)
    if BetterLights then page:Note(L("blr.home.old_version"), "error") end
    if not (game.SinglePlayer() or BLR.Link.present) then page:Note(L("blr.home.no_server"), "information") end

    UI.FillSettings(page, UI.PageSettings("home"))

    local lights = page:Group(L("blr.group.lights"), "home_lights")
    for _, other in ipairs(S.pages) do
        if other.group == "lights" then
            local line = lights:Add(UI.Line(L("blr.page." .. other.id)))
            line:SetLeft(UI.Icon(other.icon))
            button(line, { text = L("blr.action.open"), onClick = function() window:Show(other.id) end })
            local state = line:AddSide(vgui.Create("DLabel"))
            state:SetFont("BLR.Text")
            state:SetTextColor(UI.Colors.muted)
            state:SetContentAlignment(6)
            state:SetWide(110)
            state.Think = function(self)
                local text = status(other)
                if self:GetText() ~= text then self:SetText(text) end
            end
        end
    end

    local presets = page:Group(L("blr.home.quality"), "home_presets")
    local matching
    local nextCheck = 0
    local think = presets.Think
    presets.Think = function(self)
        think(self)
        if RealTime() < nextCheck then return end
        nextCheck = RealTime() + 0.25
        matching = BLR.Profiles.Matching()
    end
    for _, preset in ipairs(BLR.Profiles.Presets) do
        local line = presets:Add(UI.Line(L("blr.preset." .. preset.id), L("blr.preset." .. preset.id .. ".help")))
        line:SetLeft(UI.Icon(ICONS[preset.id]))
        button(line, { text = L("blr.action.apply"), onClick = function() applyPreset(preset) end, disabled = function() return matching == preset end })
        local used = line:AddSide(UI.Icon("tick"))
        used:SetTooltip(L("blr.preset.used"))
        local lineThink = line.Think
        line.Think = function(self)
            lineThink(self)
            self:Show(used, matching == preset)
        end
    end
end)

UI.SetBuilder("muzzle", function(page, window)
    window:Action({
        text = L("blr.action.try"), icon = "eye", onClick = BLR.Muzzle.Preview,
        disabled = function() return not BLR.Muzzle.cfg.enabled.value or not BLR.Active() or not IsValid(LocalPlayer():GetActiveWeapon()) end,
    }, L("blr.muzzle.try.help"))
    UI.FillSettings(page, UI.PageSettings("muzzle"))
end)

-- Flashlight page: lens patterns are chosen by looking at them.
local lensMaterials = {}
local function lensMaterial(texture)
    lensMaterials[texture] = lensMaterials[texture] or CreateMaterial("blr_lens_" .. util.CRC(texture), "UnlitGeneric", {
        ["$basetexture"] = texture, ["$additive"] = 1, ["$vertexcolor"] = 1, ["$vertexalpha"] = 1,
    })
    return lensMaterials[texture]
end

local TILE_WIDTH, TILE_HEIGHT = 88, 100
local empty = Material("icon16/picture_empty.png")

-- One picture to click. It stays pressed in while it is the one in use.
local function lensTile(parent, name, texture, active, choose, tip)
    local F = BLR.Flashlight
    local def = F.cfg.cookie
    local tile = vgui.Create("DButton", parent)
    tile:SetSize(TILE_WIDTH, TILE_HEIGHT)
    tile:SetFont("BLR.Text")
    tile:SetText(name)
    tile:SetContentAlignment(2)
    tile:SetTextInset(0, -4)
    tile:SetTooltip(tip or name)
    tile.GetToggle = active
    tile.Think = function(self)
        local on = UI.Blocked(def) == nil
        if self:IsEnabled() ~= on then self:SetEnabled(on) end
    end
    tile.PaintOver = function(self, w)
        local size = 72
        local x, y = (w - size) / 2, 5
        surface.SetDrawColor(0, 0, 0)
        surface.DrawRect(x, y, size, size)
        local shown = texture()
        local alpha = self:IsEnabled() and 255 or 70
        if shown then
            local c = F.cfg.color.value
            surface.SetMaterial(lensMaterial(shown))
            surface.SetDrawColor(c.r, c.g, c.b, alpha)
            surface.DrawTexturedRect(x, y, size, size)
        else
            surface.SetMaterial(empty)
            surface.SetDrawColor(255, 255, 255, alpha)
            surface.DrawTexturedRect(x + 28, y + 28, 16, 16)
        end
    end
    tile.DoClick = choose
    return tile
end

local function tileGrid(page)
    local grid = vgui.Create("DIconLayout")
    grid:SetSpaceX(4)
    grid:SetSpaceY(4)
    return page:Place(grid)
end

local function buildLenses(page)
    local F = BLR.Flashlight
    local lens, path = F.cfg.cookie, F.cfg.texture
    local grid = tileGrid(page)
    local function addLens(id, texture)
        local key = "blr.choice.flashlight.cookie." .. id
        lensTile(grid, BLR.HasPhrase(key) and L(key) or id, texture,
            function() return lens.value == id end, function() UI.Apply({ [lens.id] = id }) end)
    end
    for _, id in ipairs(lens.choices) do
        if id ~= "custom" then addLens(id, function() return F.Lenses[id].texture end) end
    end
    addLens("custom", function() return F.ResolveTexture(path.value) end)

    -- Typing or pasting a path also switches to it.
    local row = UI.Row(path)
    local write = row.control.set
    row.control.set = function(text, final)
        text = F.CleanPath(text)
        if text == path.value then return end
        write(text, final)
        if F.ResolveTexture(text) then
            UI.Apply({ [lens.id] = "custom" })
        elseif text ~= "" then
            notification.AddLegacy(L("blr.flashlight.texture_missing", { path = text }), NOTIFY_ERROR, 5)
        end
    end
    page:Group():Add(row)

    local found = F.FindTextures()
    if #found == 0 then return end
    page:Heading(L("blr.flashlight.found", { count = #found }))
    local others = tileGrid(page)
    for _, info in ipairs(found) do
        lensTile(others, info.name, function() return F.ResolveTexture(info.path) end,
            function() return lens.value == "custom" and path.value == info.path end,
            function() UI.Apply({ [path.id] = info.path, [lens.id] = "custom" }) end, info.path)
    end
end

UI.SetBuilder("flashlight", function(_, window)
    local cfg = BLR.Flashlight.cfg
    local rest = {}
    for _, def in ipairs(UI.PageSettings("flashlight")) do
        if def ~= cfg.cookie and def ~= cfg.texture then rest[#rest + 1] = def end
    end
    window:Tabs(rest, function(page, defs, tab)
        if tab == "lens" then buildLenses(page) else UI.FillSettings(page, defs) end
    end)
end)

UI.SetBuilder("world", function(_, window)
    window:Tabs(UI.PageSettings("world"), function(page, defs)
        local function switch(value)
            local values = {}
            for _, def in ipairs(defs) do
                if def.card and string.EndsWith(def.id, ".enabled") then values[def.id] = value end
            end
            UI.Apply(values)
        end
        page:Buttons({
            { text = L("blr.action.all_on"), onClick = function() switch(true) end },
            { text = L("blr.action.all_off"), onClick = function() switch(false) end },
        })
        UI.FillSettings(page, defs)
    end)
end)
