-- The window's look: a dark Derma skin in the style of GitHub's. Only this
-- addon's own window uses it, so the rest of the game keeps the player's skin.

local UI = BLR.UI or {}
BLR.UI = UI

local C = {
    canvas = Color(13, 17, 23),
    raised = Color(22, 27, 34),
    border = Color(48, 54, 61),
    divider = Color(33, 38, 45),
    button = Color(33, 38, 45),
    hover = Color(48, 54, 61),
    grip = Color(72, 79, 88),
    text = Color(201, 209, 217),
    bright = Color(240, 246, 252),
    muted = Color(139, 148, 158),
    disabled = Color(110, 118, 129),
    accent = Color(88, 166, 255),
    fill = Color(31, 111, 235),
    selected = Color(31, 41, 55),
    tab = Color(247, 129, 102),
    danger = Color(218, 54, 51),
}
UI.Colors = C

surface.CreateFont("BLR.Text", { font = "Roboto", size = 15, weight = 400, extended = true })
surface.CreateFont("BLR.Bold", { font = "Roboto Medium", size = 15, weight = 500, extended = true })
surface.CreateFont("BLR.Title", { font = "Roboto Medium", size = 18, weight = 500, extended = true })
-- The symbol font the engine ships for its own windows.
surface.CreateFont("BLR.Symbols", { font = "Marlett", size = 14, symbol = true })
local CHECK, CLOSE, DOWN, RIGHT = "a", "r", "6", "4"

local function box(x, y, w, h, fill, border, radius)
    radius = radius or 6
    draw.RoundedBox(radius, x, y, w, h, border)
    draw.RoundedBox(math.max(radius - 2, 0), x + 1, y + 1, w - 2, h - 2, fill)
end

local function symbol(which, x, y, color)
    draw.SimpleText(which, "BLR.Symbols", x, y, color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

-- One colour for every state of a control's text, with exceptions.
local function states(color, exceptions)
    return setmetatable(exceptions or {}, { __index = function() return color end })
end

local SKIN = {
    colTextEntryText = C.text,
    colTextEntryTextHighlight = C.fill,
    colTextEntryTextCursor = C.text,
    colTextEntryTextPlaceholder = C.muted,
    colNumSliderNotch = C.border,
    Colours = {
        Window = { TitleActive = C.bright, TitleInactive = C.muted },
        Button = states(C.text, { Hover = C.bright, Disabled = C.disabled }),
        Tab = { Active = states(C.bright), Inactive = states(C.muted, { Hover = C.text }) },
        Label = states(C.text, { Bright = C.bright, Highlight = C.accent }),
        Tree = { Lines = C.divider, Normal = C.text, Hover = C.bright, Selected = C.bright },
        Properties = states(C.text),
        Category = { Header = C.bright, Header_Closed = C.muted, Line = states(C.text), LineAlt = states(C.text) },
    },
}

function SKIN:PaintFrame(panel, w, h)
    box(0, 0, w, h, C.canvas, C.border, 8)
    draw.RoundedBoxEx(6, 1, 1, w - 2, 26, C.raised, true, true, false, false)
    surface.SetDrawColor(C.border)
    surface.DrawRect(1, 27, w - 2, 1)
end

function SKIN:PaintPanel(panel, w, h)
    if panel.m_bBackground then box(0, 0, w, h, C.canvas, C.border) end
end

function SKIN:PaintShadow() end

function SKIN:PaintButton(panel, w, h)
    if not panel.m_bBackground then return end
    if panel:GetToggle() then return box(0, 0, w, h, C.selected, C.accent) end
    if not panel:IsEnabled() then return box(0, 0, w, h, C.raised, C.divider) end
    if panel.Depressed or panel:IsSelected() then return box(0, 0, w, h, C.raised, C.muted) end
    box(0, 0, w, h, panel.Hovered and C.hover or C.button, panel.Hovered and C.muted or C.border)
end

SKIN.PaintComboBox = function(_, panel, w, h)
    local lit = panel:IsEnabled() and (panel.Hovered or panel:IsMenuOpen())
    box(0, 0, w, h, panel:IsEnabled() and C.button or C.raised, lit and C.muted or C.border)
end

function SKIN:PaintComboDownArrow(panel, w, h)
    symbol(DOWN, w / 2, h / 2, panel.ComboBox:IsEnabled() and C.muted or C.border)
end

function SKIN:PaintCheckBox(panel, w, h)
    local on, enabled = panel:GetChecked(), panel:IsEnabled()
    if on then
        box(0, 0, w, h, enabled and C.fill or C.border, enabled and C.fill or C.border, 4)
        symbol(CHECK, w / 2, h / 2, enabled and color_white or C.muted)
    else
        box(0, 0, w, h, enabled and C.canvas or C.raised, enabled and panel.Hovered and C.muted or enabled and C.disabled or C.border, 4)
    end
end

function SKIN:PaintTextEntry(panel, w, h)
    if panel.m_bBackground then
        box(0, 0, w, h, panel:IsEnabled() and C.canvas or C.raised, panel:HasFocus() and C.accent or C.border)
    end
    if panel:GetText() == "" and panel:GetPlaceholderText() and not panel:HasFocus() then
        draw.SimpleText(panel:GetPlaceholderText(), panel:GetFont(), 4, h / 2, C.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        return
    end
    panel:DrawTextEntryText(panel:IsEnabled() and C.text or C.disabled, C.fill, C.text)
end

-- The part up to the knob is filled in.
function SKIN:PaintNumSlider(panel, w, h)
    local y, track = math.floor(h / 2) - 2, w - 14
    draw.RoundedBox(2, 7, y, track, 4, C.border)
    draw.RoundedBox(2, 7, y, math.max(track * panel:GetSlideX(), 4), 4, panel:IsEnabled() and C.fill or C.grip)
end

function SKIN:PaintSliderKnob(panel, w, h)
    local size = 12
    local x, y = math.floor((w - size) / 2), math.floor((h - size) / 2)
    local color = not panel:IsEnabled() and C.disabled or (panel.Hovered or panel.Depressed) and color_white or C.text
    draw.RoundedBox(size / 2, x, y, size, size, color)
end

function SKIN:PaintTree(panel, w, h)
    box(0, 0, w, h, C.canvas, C.border)
end

function SKIN:PaintTreeNode() end

function SKIN:PaintTreeNodeButton(panel, w, h)
    if panel.m_bSelected then
        draw.RoundedBox(4, 0, 0, w - 4, h, C.selected)
    elseif panel.Hovered then
        draw.RoundedBox(4, 0, 0, w - 4, h, C.raised)
    end
end

function SKIN:PaintExpandButton(panel, w, h)
    symbol(panel:GetExpanded() and DOWN or RIGHT, w / 2, h / 2 + 2, C.muted)
end

function SKIN:PaintPropertySheet(panel, w)
    local tab = panel:GetActiveTab()
    if not IsValid(tab) then return end
    surface.SetDrawColor(C.border)
    surface.DrawRect(0, tab:GetTall() - 1, w, 1)
end

function SKIN:PaintTab(panel, w, h)
    if panel:IsActive() then
        surface.SetDrawColor(C.tab)
        surface.DrawRect(4, h - 2, w - 8, 2)
    elseif panel.Hovered then
        draw.RoundedBox(6, 2, 2, w - 4, h - 6, C.raised)
    end
end

function SKIN:PaintCollapsibleCategory(panel, w, h)
    local header = panel:GetHeaderHeight()
    local open = panel:GetExpanded()
    box(0, 0, w, h, C.canvas, C.border)
    draw.RoundedBoxEx(4, 1, 1, w - 2, header - (open and 1 or 2), C.raised, true, true, not open, not open)
    if open then
        surface.SetDrawColor(C.border)
        surface.DrawRect(1, header - 1, w - 2, 1)
    end
    symbol(open and DOWN or RIGHT, w - 14, header / 2, C.muted)
end

function SKIN:PaintVScrollBar() end

function SKIN:PaintScrollBarGrip(panel, w, h)
    draw.RoundedBox(3, w - 7, 0, 6, h, (panel.Hovered or panel.Depressed) and C.disabled or C.border)
end

function SKIN:PaintMenu(_, w, h)
    box(0, 0, w, h, C.raised, C.border)
end

function SKIN:PaintMenuOption(panel, w, h)
    if panel:IsEnabled() and (panel.Hovered or panel.Highlight) then draw.RoundedBox(4, 2, 0, w - 4, h, C.fill) end
end

function SKIN:PaintMenuSpacer(_, w, h)
    surface.SetDrawColor(C.border)
    surface.DrawRect(0, 0, w, h)
end

function SKIN:PaintWindowCloseButton(panel, w, h)
    if panel.Hovered then draw.RoundedBox(4, 4, 3, w - 8, h - 6, C.danger) end
    symbol(CLOSE, w / 2, h / 2, panel.Hovered and color_white or C.muted)
end

UI.SkinName = "BetterLightsRedux"
derma.DefineSkin(UI.SkinName, "Better Lights Redux", SKIN)

--- Gives one of this addon's windows its look.
function UI.Style(frame)
    frame:SetSkin(UI.SkinName)
    frame.lblTitle:SetFont("BLR.Bold")
    frame.btnMaxim:SetVisible(false)
    frame.btnMinim:SetVisible(false)
    return frame
end
