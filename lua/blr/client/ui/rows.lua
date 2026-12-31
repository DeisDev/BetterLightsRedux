-- Builds setting lines and light cards straight from the registry.

local UI = BLR.UI
local L = BLR.L
local S = BLR.Settings

--- Name, help text and choices for a setting, from its localisation keys.
function UI.Label(def)
    if def.title and not def.card then return def.title end
    return L(def.label or "blr.setting." .. def.id)
end

function UI.Help(def)
    local key = (def.label or "blr.setting." .. def.id) .. ".help"
    return BLR.HasPhrase(key) and L(key) or nil
end

local function choiceText(def, choice)
    local key = "blr.choice." .. def.id .. "." .. choice
    return BLR.HasPhrase(key) and L(key) or choice
end

function UI.CardTitle(id)
    return L("blr.light." .. id)
end

-- Values as the current mode sees them: the player's own, or the server's.
local function read(def)
    if UI.serverMode then return def.value end
    if S.IsForced(def) then return def.value end
    return S.Local(def)
end

local function write(def, value, final)
    if not UI.serverMode then S.Set(def.id, value) return end
    -- The server hears about it once the slider is let go.
    if final then BLR.Link.Edit({ [def.id] = def.codec.encode(def, value) }) end
end

--- Why a setting can't be changed right now, or nil.
function UI.Blocked(def)
    if def.needsServer and not BLR.Link.present then return L("blr.blocked.no_server") end
    if UI.serverMode then
        if not def.forcible then return L("blr.blocked.not_forcible") end
        return nil
    end
    if S.IsForced(def) then return L("blr.blocked.forced") end
    local parent = def.depends and S.byId[def.depends]
    if parent and not parent.value then return L("blr.blocked.depends", { setting = parent.card and L("blr.field.enabled") or UI.Label(parent) }) end
end

--- Whether the player, or in server mode the server, has moved a setting off its default.
function UI.IsChanged(def)
    return not S.Same(def, read(def), def.default)
end

--- Changes several settings at once. values = { [id] = value }
function UI.Apply(values)
    if not UI.serverMode then
        for id, value in pairs(values) do S.Set(id, value) end
        return
    end
    local edits = {}
    for id, value in pairs(values) do
        local def = S.byId[id]
        if def.forcible then edits[id] = def.codec.encode(def, value) end
    end
    BLR.Link.Edit(edits)
end

-- Lights are grouped under their switch. Weapon bases also share a card name, but have no main switch.
local function isLight(def)
    return def.card ~= nil and S.byId[def.card .. ".enabled"] ~= nil
end

local MAKERS = {
    bool = function(row) return vgui.Create("BLR.Toggle", row) end,
    number = function(row, def)
        local slider = vgui.Create("BLR.Slider", row)
        slider:Setup(def)
        return slider
    end,
    color = function(row) return vgui.Create("BLR.Swatch", row) end,
    choice = function(row, def)
        local control = vgui.Create("BLR.Choice", row)
        local choices = {}
        for i, id in ipairs(def.choices) do choices[i] = { id = id, text = choiceText(def, id) } end
        control:Setup(choices)
        return control
    end,
    text = function(row) return vgui.Create("BLR.TextField", row) end,
    key = function(row) return vgui.Create("BLR.KeyPicker", row) end,
}

function UI.Control(parent, def)
    local control = MAKERS[def.type](parent, def)
    control.get = function() return read(def) end
    control.set = function(value, final) write(def, value, final) end
    control.disabled = function() return UI.Blocked(def) ~= nil end
    return control
end

--- One line for a setting. nested is true under a light, which already says whose setting it is.
function UI.Row(def, nested)
    local label = UI.Label(def)
    if not nested and def.card then label = (def.title or UI.CardTitle(def.card)) .. ": " .. label end
    local row = UI.Line(label, UI.Help(def))
    row.indent = nested and 26 or 0

    local control = UI.Control(row, def)
    row.control = control
    if def.type == "bool" then
        row:SetLeft(control)
        -- The words work the switch too.
        row.title:SetMouseInputEnabled(true)
        row.title:SetCursor("hand")
        row.title.DoClick = function() control:DoClick() end
    else
        row:AddSide(control)
    end

    local pin
    if def.forcible then
        pin = row:AddSide(vgui.Create("BLR.IconButton"))
        pin.icon = function() return S.IsForced(def) and "lock" or "lock_open" end
        pin.onClick = function()
            BLR.Link.Edit({ [def.id] = not S.IsForced(def) and def.codec.encode(def, def.value) or false })
        end
    end
    local lock = row:AddSide(UI.Icon("lock"))
    local reset = row:AddSide(vgui.Create("BLR.IconButton"))
    reset.icon = "arrow_undo"
    reset.onClick = function() write(def, def.default, true) end
    UI.Tooltip(reset, L("blr.action.reset"))

    local think = row.Think
    row.Think = function(self)
        think(self)
        local blocked = UI.Blocked(def)
        row:Show(reset, UI.IsChanged(def) and not blocked)
        row:Show(lock, not UI.serverMode and S.IsForced(def))
        if pin then
            row:Show(pin, UI.serverMode == true)
            UI.Tooltip(pin, L(S.IsForced(def) and "blr.action.unforce" or "blr.action.force"))
        end
        UI.Tooltip(row, blocked)
        self.title:SetEnabled(not blocked)
    end
    return row
end

--- One light: a switch and its colour, with the rest under it.
-- id is the card the settings share, such as "glow.manhack".
function UI.Card(id, defs)
    local enabled, color
    for _, def in ipairs(defs) do
        if string.EndsWith(def.id, ".enabled") then enabled = def end
        if not color and def.type == "color" then color = def end
    end
    local details = {}
    for _, def in ipairs(defs) do
        if def ~= enabled and def ~= color then details[#details + 1] = def end
    end

    local card = vgui.Create("DPanel")
    card:SetPaintBackground(false)
    local header = UI.Row(enabled)
    header.title:SetText(defs[1].title or UI.CardTitle(id))
    header:SetParent(card)
    header:Dock(TOP)
    card.rows = { header }

    -- The whole line opens the light; only the checkbox switches it.
    header.title:SetMouseInputEnabled(false)
    header:SetCursor("hand")
    header.OnMousePressed = function(_, code)
        if code == MOUSE_LEFT then card:SetOpen(not card.open) end
    end
    header.Paint = function(self, w, h)
        if self:IsHovered() then draw.RoundedBox(4, 2, 2, w - 4, h - 3, UI.Colors.raised) end
    end

    local arrow = vgui.Create("BLR.IconButton", header)
    arrow.icon = function() return card.open and "bullet_arrow_up" or "bullet_arrow_down" end
    arrow.onClick = function() card:SetOpen(not card.open) end
    arrow:SetTooltip(L("blr.action.more"))
    table.insert(header.side, 1, arrow)
    if color then
        local swatch = UI.Control(header, color)
        swatch:SetTooltip(UI.Label(color))
        table.insert(header.side, 2, swatch)
    end
    -- Flashes are over in an instant, so they can be set off from here.
    local flash = string.match(id, "^flash%.(.+)$")
    if flash then
        local try = vgui.Create("BLR.IconButton", header)
        try.icon = "eye"
        try.disabled = function() return not enabled.value or not BLR.Active() end
        try.onClick = function() UI.TryFlash(flash) end
        try:SetTooltip(L("blr.action.try_flash"))
        table.insert(header.side, 3, try)
    end

    function card:SetOpen(open)
        self.open = open
        if open and #self.rows == 1 then
            for _, def in ipairs(details) do
                local row = UI.Row(def, true)
                row:SetParent(self)
                row:Dock(TOP)
                self.rows[#self.rows + 1] = row
            end
        end
        for i = 2, #self.rows do self.rows[i]:SetVisible(open) end
    end
    card.Think = function(self)
        local tall = 0
        for i = 1, self.open and #self.rows or 1 do tall = tall + self.rows[i]:GetTall() end
        if tall ~= self:GetTall() then self:SetTall(tall) end
    end
    return card
end

--- Sets off a flash type a few times where the player is looking.
function UI.TryFlash(id)
    local hit = LocalPlayer():GetEyeTrace()
    local pos = hit.HitPos + hit.HitNormal * 12
    BLR.EmitFlash(id, pos)
    timer.Create("BLR_TryFlash", math.max(0.25, BLR.FlashTypes[id].cfg.duration.value + 0.15), 2, function() BLR.EmitFlash(id, pos) end)
end

--- Fills a page with a list of settings, one group per section.
-- options = { title = one group with this title, single = show a light's settings as lines }
function UI.FillSettings(page, defs, options)
    options = options or {}
    local sections, bySection, cards = {}, {}, {}
    for _, def in ipairs(defs) do
        local name = options.title or def.section or "general"
        local section = bySection[name]
        if not section then
            section = { name = name, page = def.page, items = {} }
            bySection[name] = section
            sections[#sections + 1] = section
        end
        if isLight(def) and not options.single then
            if not cards[def.card] then
                cards[def.card] = { card = def.card, defs = {} }
                table.insert(section.items, cards[def.card])
            end
            table.insert(cards[def.card].defs, def)
        else
            table.insert(section.items, def)
        end
    end

    for _, section in ipairs(sections) do
        local group
        if options.title then group = page:Group(options.title)
        elseif #sections == 1 then group = page:Group()
        else group = page:Group(L("blr.section." .. section.name), section.page .. "_" .. section.name) end
        for _, item in ipairs(section.items) do
            group:Add(item.card and not item.id and UI.Card(item.card, item.defs) or UI.Row(item))
        end
    end
end

--- The settings of a page. The one shown beside the title is left out unless all is true.
function UI.PageSettings(id, all)
    local out = {}
    for _, def in ipairs(S.list) do
        if def.page == id and (all or def.id ~= S.pageById[id].master) then out[#out + 1] = def end
    end
    return out
end
