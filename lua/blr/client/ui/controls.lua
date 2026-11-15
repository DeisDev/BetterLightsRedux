-- The parts the settings window is made of: the game's own Derma controls,
-- drawn by the skin in skin.lua.
--
-- Value controls take get(), set(value, final) and disabled(). They read their
-- value every frame, so they show the truth without being told about changes.

local UI = BLR.UI

local L = BLR.L

-- Most parts are made before they have a parent to take the skin from, so each names it.
local function register(name, base, methods)
    local init = methods.Init
    methods.Init = function(self)
        self:SetSkin(UI.SkinName)
        if init then init(self) end
    end
    vgui.Register("BLR." .. name, methods, base)
end

-- Runs sync() every frame on top of what the base control already does.
local function baseThink(self, base)
    local think = baseclass.Get(base).Think
    if think then think(self) end
end

local function syncEnabled(self)
    local on = not (self.disabled and self.disabled())
    if self:IsEnabled() ~= on then self:SetEnabled(on) end
end

--- Changes a tooltip only when its text does, so an open one doesn't flicker.
function UI.Tooltip(panel, text)
    if panel.blrTip == text then return end
    panel.blrTip = text
    panel:SetTooltip(text or false)
end

-- Text button. fields: text, icon, onClick, disabled
register("Button", "DButton", {
    Fit = function(self)
        self:SetFont("BLR.Text")
        self:SetText(self.text)
        if self.icon then self:SetIcon("icon16/" .. self.icon .. ".png") end
        self:SizeToContentsX(self.icon and 36 or 24)
        self:SetTall(26)
        return self
    end,
    Think = syncEnabled,
    DoClick = function(self) self.onClick(self) end,
})

-- Icon-only button. fields: icon (name or function), onClick, disabled
register("IconButton", "DImageButton", {
    Init = function(self)
        self:SetSize(16, 16)
        self:SetStretchToFit(false)
    end,
    Think = function(self)
        syncEnabled(self)
        self:SetAlpha(self:IsEnabled() and 255 or 80)
        local icon = isfunction(self.icon) and self.icon() or self.icon
        if icon == self.shown then return end
        self.shown = icon
        self:SetImage("icon16/" .. icon .. ".png")
    end,
    DoClick = function(self) self.onClick(self) end,
})

register("Toggle", "DCheckBox", {
    Init = function(self) self:SetSize(16, 16) end,
    Think = function(self)
        syncEnabled(self)
        local value = self.get()
        if self:GetChecked() ~= value then self:SetChecked(value) end
    end,
    DoClick = function(self) if self:IsEnabled() then self.set(not self.get(), true) end end,
})

-- Slider with an editable number. fields: def, get, set, disabled
register("Slider", "DNumSlider", {
    Setup = function(self, def)
        self.def = def
        self.factor = def.format == "percent" and 100 or 1
        self:SetSize(def.format and 260 or 240, 24)
        self.Label:SetVisible(false)
        self.TextArea:SetFont("BLR.Text")
        self.TextArea:SetPaintBackground(true)
        self.TextArea:SetWide(50)
        self.TextArea:DockMargin(6, 1, 0, 1)
        if def.format then
            local unit = vgui.Create("DLabel", self)
            unit:SetText(string.Trim(L("blr.unit." .. def.format, { value = "" })))
            unit:SetFont("BLR.Text")
            unit:SetTextColor(UI.Colors.muted)
            unit:SetWide(16)
            unit:DockMargin(4, 0, 0, 0)
            unit:Dock(RIGHT)
            unit:SetZPos(-1)
        end
        self.syncing = true
        self:SetMinMax(def.min * self.factor, def.max * self.factor)
        self:SetDecimals(def.format == "percent" and 0 or def.decimals)
        self:SetDefaultValue(def.default * self.factor)
        self.syncing = false
    end,
    PerformLayout = function(self) self.Label:SetWide(0) end,
    OnValueChanged = function(self, value)
        if self.syncing or not self.get or not self:IsEnabled() then return end
        self.dirty = math.Round(value / self.factor, self.def.format == "percent" and 2 or self.def.decimals)
        self.set(self.dirty, false)
    end,
    Think = function(self)
        syncEnabled(self)
        if self:IsEditing() then return end
        if self.dirty ~= nil then
            self.set(self.dirty, true)
            self.dirty = nil
        end
        local value = self.get() * self.factor
        self.syncing = true
        if math.abs(self:GetValue() - value) > 10 ^ -(self:GetDecimals() + 1) then self:SetValue(value) end
        if self.TextArea:GetText() ~= self.Scratch:GetTextValue() then self.TextArea:SetText(self.Scratch:GetTextValue()) end
        self.syncing = false
    end,
})

-- List of choices. Setup({ { id, text } })
register("Choice", "DComboBox", {
    Setup = function(self, choices)
        self:SetSize(150, 24)
        self:SetFont("BLR.Text")
        self:SetSortItems(false)
        self.texts = {}
        for _, choice in ipairs(choices) do
            self.texts[choice.id] = choice.text
            self:AddChoice(choice.text, choice.id)
        end
    end,
    OnMenuOpened = function(_, menu)
        for _, option in ipairs(menu:GetCanvas():GetChildren()) do option:SetFont("BLR.Text") end
    end,
    OnSelect = function(self, _, _, id) self.set(id, true) end,
    Think = function(self)
        syncEnabled(self)
        local text = self.texts[self.get()] or ""
        if self:GetText() ~= text then self:SetText(text) end
    end,
})

-- Colour swatch that opens a picker.
register("Swatch", "DColorButton", {
    Init = function(self)
        self:SetSize(40, 18)
        self:SetDrawBorder(false)
    end,
    Think = function(self)
        syncEnabled(self)
        self:SetAlpha(self:IsEnabled() and 255 or 100)
        self:SetColor(self.get(), true)
    end,
    DoClick = function(self) if self:IsEnabled() then UI.PickColor(self) end end,
})

function UI.PickColor(swatch)
    if IsValid(UI.picker) then UI.picker:Remove() end
    -- The page can rebuild and free the swatch while the picker is still open.
    local get, set = swatch.get, swatch.set
    local picker = vgui.Create("DFrame")
    UI.picker = picker
    UI.Style(picker)
    picker:SetTitle(L("blr.picker.title"))
    picker:SetSize(270, 270)
    local x, y = swatch:LocalToScreen(swatch:GetWide() + 8, 0)
    picker:SetPos(math.Clamp(x, 0, ScrW() - 270), math.Clamp(y, 0, ScrH() - 270))
    picker:MakePopup()

    local pending
    local mixer = vgui.Create("DColorMixer", picker)
    mixer:Dock(FILL)
    mixer:SetAlphaBar(false)
    mixer:SetColor(get())
    mixer.ValueChanged = function(_, color)
        pending = Color(color.r, color.g, color.b)
        set(pending, false)
    end
    picker.Think = function(self)
        baseThink(self, "DFrame")
        if not IsValid(swatch) then self:Remove() end
    end
    picker.OnRemove = function() if pending then set(pending, true) end end
end

-- Shows a key and waits for a new one when clicked. Values are key names.
register("KeyPicker", "DBinder", {
    Init = function(self)
        self:SetSize(150, 24)
        self:SetFont("BLR.Text")
    end,
    OnChange = function(self, code)
        if self.syncing or not self.set then return end
        self.set(code > 0 and input.GetKeyName(code) or "", true)
    end,
    Think = function(self)
        syncEnabled(self)
        baseThink(self, "DBinder")
        if self.Trapping then return end
        local key = self.get()
        local code = key ~= "" and input.GetKeyCode(key) or 0
        if self:GetSelectedNumber() ~= code then
            self.syncing = true
            self:SetSelectedNumber(code)
            self.syncing = false
        end
        local taken = BLR.Actions.GameBinding(key)
        if taken ~= self.taken then
            self.taken = taken
            self:SetIcon(taken and "icon16/error.png" or nil)
        end
        UI.Tooltip(self, taken and L("blr.key.taken", { command = taken }) or L("blr.key.help"))
    end,
})

-- Single-line text. fields: live (report every keystroke)
register("TextField", "DTextEntry", {
    Init = function(self)
        self:SetSize(230, 24)
        self:SetFont("BLR.Text")
    end,
    OnChange = function(self) if self.live then self.set(self:GetText(), false) end end,
    OnEnter = function(self) if not self.live and self:IsEnabled() then self.set(self:GetText(), true) end end,
    OnLoseFocus = function(self)
        self:OnEnter()
        baseclass.Get("DTextEntry").OnLoseFocus(self)
    end,
    Think = function(self)
        syncEnabled(self)
        if self.get and not self:IsEditing() and self:GetText() ~= self.get() then self:SetText(self.get()) end
    end,
})

local PAD, INDENT, LINE = 12, 26, 34

-- One line of a group: something small on the left, a title with optional help
-- below it, and controls on the right.
register("Line", "DPanel", {
    Init = function(self)
        self:SetPaintBackground(false)
        self:SetTall(LINE)
        self.side, self.indent = {}, 0
        self.title = vgui.Create("DLabel", self)
        self.title:SetFont("BLR.Text")
        self.title:SetTall(18)
    end,
    Setup = function(self, title, help)
        self.title:SetText(title)
        if help then
            self.help = vgui.Create("DLabel", self)
            self.help:SetFont("BLR.Text")
            self.help:SetTextColor(UI.Colors.muted)
            self.help:SetWrap(true)
            self.help:SetAutoStretchVertical(true)
            self.help:SetText(help)
        end
        return self
    end,
    SetLeft = function(self, panel)
        panel:SetParent(self)
        self.left = panel
        return panel
    end,
    -- The first one added is the furthest right.
    AddSide = function(self, panel)
        panel:SetParent(self)
        self.side[#self.side + 1] = panel
        return panel
    end,
    Show = function(self, panel, visible)
        if panel:IsVisible() == visible then return end
        panel:SetVisible(visible)
        self:InvalidateLayout()
    end,
    PerformLayout = function(self, w, h)
        local x = w - PAD
        for _, panel in ipairs(self.side) do
            if panel:IsVisible() then
                x = x - panel:GetWide()
                panel:SetPos(x, math.floor((h - panel:GetTall()) / 2))
                x = x - 6
            end
        end
        local left = PAD + self.indent
        local top = self.help and 7 or math.floor((h - 18) / 2)
        if self.left then
            self.left:SetPos(left, top + 1)
            left = left + INDENT
        end
        self.title:SetPos(left, top)
        self.title:SetWide(math.max(x - left, 10))
        if self.help then
            self.help:SetPos(left, top + 18)
            self.help:SetWide(math.max(x - left, 10))
        end
    end,
    Think = function(self)
        local tall = self.help and 25 + self.help:GetTall() + 7 or LINE
        for _, panel in ipairs(self.side) do tall = math.max(tall, panel:GetTall() + 8) end
        if tall ~= self:GetTall() then self:SetTall(tall) end
    end,
})

function UI.Line(title, help)
    return vgui.Create("BLR.Line"):Setup(title, help)
end

function UI.Icon(name)
    local image = vgui.Create("DImage")
    image:SetSize(16, 16)
    image:SetImage("icon16/" .. name .. ".png")
    return image
end

-- Lines that belong together.
register("Group", "DPanel", {
    Init = function(self)
        self.tall = 0
        self:DockPadding(0, 1, 0, 1)
    end,
    Add = function(self, line)
        line:SetParent(self)
        line:Dock(TOP)
        return line
    end,
    -- Lines change height when their help wraps or a light opens.
    Think = function(self)
        local tall = 2
        for _, line in ipairs(self:GetChildren()) do tall = tall + line:GetTall() end
        if tall == self.tall then return end
        self.tall = tall
        self:SetTall(tall)
        if self.category then self.category:InvalidateLayout() end
    end,
    PaintOver = function(self, w)
        surface.SetDrawColor(UI.Colors.divider)
        for i, line in ipairs(self:GetChildren()) do
            if i > 1 then surface.DrawRect(1, line:GetY(), w - 2, 1) end
        end
    end,
})

-- Scrolling column that every page is built in.
register("Page", "DScrollPanel", {
    Init = function(self)
        self:GetCanvas():DockPadding(12, 10, 8, 10)
        self:GetVBar():SetHideButtons(true)
        self:GetVBar():SetWide(10)
    end,
    Place = function(self, panel, gap)
        self:AddItem(panel)
        panel:Dock(TOP)
        panel:DockMargin(0, 0, 0, gap or 10)
        return panel
    end,
    Heading = function(self, text)
        local label = vgui.Create("DLabel")
        label:SetFont("BLR.Bold")
        label:SetText(text)
        label:SetTall(22)
        return self:Place(label, 2)
    end,
    -- With a title the group folds away; with an id it stays that way next time.
    Group = function(self, title, id)
        local group = vgui.Create("BLR.Group")
        if not title then return self:Place(group) end
        local category = vgui.Create("DCollapsibleCategory")
        category:SetSkin(UI.SkinName)
        category:SetLabel(title)
        category:SetAnimTime(0)
        category:SetHeaderHeight(30)
        category.Header:SetFont("BLR.Bold")
        category.Header:SetTextInset(12, 0)
        group:SetPaintBackground(false)
        self:Place(category)
        category:SetContents(group)
        group.category = category
        if id then category:SetCookieName("blr_group_" .. id) end
        return group
    end,
    Note = function(self, text, icon)
        local note = vgui.Create("DPanel")
        note:SetPaintBackground(false)
        local label = vgui.Create("DLabel", note)
        label:SetFont("BLR.Text")
        label:SetWrap(true)
        label:SetAutoStretchVertical(true)
        label:SetText(text)
        label:SetPos(icon and 24 or 2, 2)
        if icon then
            local image = UI.Icon(icon)
            image:SetParent(note)
            image:SetPos(2, 1)
        end
        note.PerformLayout = function(_, w) label:SetWide(w - label:GetX() - 2) end
        note.Think = function(panel)
            local tall = math.max(label:GetTall() + 4, icon and 18 or 0)
            if tall ~= panel:GetTall() then panel:SetTall(tall) end
        end
        return self:Place(note)
    end,
    Buttons = function(self, list)
        local row = vgui.Create("DPanel")
        row:SetPaintBackground(false)
        row:SetTall(26)
        for _, spec in ipairs(list) do
            local button = vgui.Create("BLR.Button", row)
            table.Merge(button:GetTable(), spec)
            button:Fit()
            button:Dock(LEFT)
            button:DockMargin(0, 0, 6, 0)
        end
        return self:Place(row)
    end,
})
