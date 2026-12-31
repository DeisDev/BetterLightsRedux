-- The settings window: page tree, search, and the switch between the player's
-- own settings and the server's.

local UI = BLR.UI
local L = BLR.L
local S = BLR.Settings

UI.Builders = UI.Builders or {}
UI.tab = UI.tab or {}

--- Replaces the default contents of a page. builder(page, window)
function UI.SetBuilder(id, builder) UI.Builders[id] = builder end

local GROUPS = {
    { id = "lights", icon = "lightbulb" },
    { id = "setup", icon = "wrench" },
    { id = "addons", icon = "plugin" },
    { id = "about", icon = "information" },
}

local developer = GetConVar("developer")

--- Whether the game's own "developer" console variable is on.
function UI.DeveloperMode() return developer:GetInt() >= 1 end

--- Whether a page is offered at the moment.
function UI.IsListed(page)
    -- Forced settings mean nothing when there is only one player.
    if page.id == "server" then return not game.SinglePlayer() end
    if page.id == "developer" then return UI.DeveloperMode() end
    return true
end

local function buildTree(window)
    if IsValid(window.tree) then window.tree:Remove() end
    local tree = vgui.Create("DTree", window.nav)
    window.tree = tree
    tree:Dock(FILL)
    tree:SetLineHeight(24)
    tree:GetVBar():SetHideButtons(true)

    window.nodes = {}
    local function add(parent, page)
        local icon = page.id == "news" and BLR.News.Unread() and "new" or page.icon or "plugin"
        local node = parent:AddNode(L("blr.page." .. page.id), "icon16/" .. icon .. ".png")
        node.Label:SetFont("BLR.Text")
        node.DoClick = function()
            window.rest:RequestFocus()
            if window.current ~= page.id or window.searching then window:Show(page.id) end
            return true
        end
        window.nodes[page.id] = node
    end
    for _, page in ipairs(S.pages) do
        if page.group == "home" then add(tree, page) end
    end
    for _, group in ipairs(GROUPS) do
        local parent
        for _, page in ipairs(S.pages) do
            if (page.group or "addons") == group.id and UI.IsListed(page) then
                if not parent then
                    parent = tree:AddNode(L("blr.group." .. group.id), "icon16/" .. group.icon .. ".png")
                    parent.Label:SetFont("BLR.Text")
                    parent.DoClick = function(self)
                        self:SetExpanded(not self:GetExpanded(), true)
                        -- A click selects the heading, but the open page is still the one to mark.
                        tree:SetSelectedItem(window.nodes[window.current])
                        return true
                    end
                end
                add(parent, page)
            end
        end
        if parent then parent:SetExpanded(true, true) end
    end
end

local MAX_RESULTS = 60

local function search(window, query)
    local words = string.Explode(" ", string.lower(string.Trim(query)))
    local byPage, order, cards, count = {}, {}, {}, 0
    for _, def in ipairs(S.list) do
        local text = string.lower(table.concat({
            UI.Label(def), UI.Help(def) or "", def.title or "", def.card and not def.title and UI.CardTitle(def.card) or "",
            L("blr.page." .. def.page), L("blr.section." .. (def.section or "general")), def.id,
        }, " "))
        local found = true
        for _, word in ipairs(words) do
            if not string.find(text, word, 1, true) then found = false break end
        end
        if found and count < MAX_RESULTS and UI.IsListed(S.pageById[def.page]) then
            if not byPage[def.page] then
                byPage[def.page] = {}
                order[#order + 1] = def.page
            end
            -- A light with one matching setting is shown whole.
            if not def.card then
                count = count + 1
                table.insert(byPage[def.page], def)
            elseif not cards[def.card] then
                cards[def.card] = true
                count = count + 1
                for _, other in ipairs(S.list) do
                    if other.card == def.card then table.insert(byPage[def.page], other) end
                end
            end
        end
    end

    window:SetHeader(L("blr.search.title"))
    local page = window:NewPage()
    if #order == 0 then page:Note(L("blr.search.none", { query = query }), "magnifier") return end
    for _, id in ipairs(order) do UI.FillSettings(page, byPage[id], { title = L("blr.page." .. id) }) end
end

-- Splits settings into the tabs a page asks for: { { id, title, defs } }
local function tabsOf(page, defs)
    local tabs, bySection = {}, {}
    if page.tabs ~= "sections" then
        for i, spec in ipairs(page.tabs) do
            tabs[i] = { id = spec.id, title = L("blr.tab." .. spec.id), defs = {} }
            for _, section in ipairs(spec.sections) do bySection[section] = tabs[i] end
        end
    end
    for _, def in ipairs(defs) do
        local tab = bySection[def.section]
        if not tab and page.tabs == "sections" then
            tab = { id = def.section, title = L("blr.section." .. def.section), defs = {} }
            bySection[def.section] = tab
            tabs[#tabs + 1] = tab
        end
        table.insert((tab or tabs[#tabs]).defs, def)
    end
    return tabs
end

local WIDTH, HEIGHT = 780, 720
local GEOMETRY = "blr_window"

-- Opens on the left, so the crosshair and most of the scene stay in view.
local function place(window)
    local x, y, w, h = string.match(cookie.GetString(GEOMETRY, ""), "^(%-?%d+) (%-?%d+) (%d+) (%d+)$")
    w = math.Clamp(tonumber(w) or WIDTH, math.min(600, ScrW()), ScrW())
    h = math.Clamp(tonumber(h) or math.min(HEIGHT, ScrH() - 60), math.min(400, ScrH()), ScrH())
    window:SetSize(w, h)
    window:SetPos(math.Clamp(tonumber(x) or 24, 0, ScrW() - w), math.Clamp(tonumber(y) or (ScrH() - h) / 2, 0, ScrH() - h))
end

function UI.Open(pageId)
    if IsValid(UI.window) then
        if pageId then UI.window:Show(pageId) end
        return UI.window
    end
    UI.serverMode = false

    local window = vgui.Create("DFrame")
    UI.window = window
    UI.Style(window)
    window:SetTitle(L("blr.name") .. " " .. BLR.Version)
    window:SetIcon("icon16/lightbulb.png")
    window:SetSizable(true)
    window:SetMinWidth(720)
    window:SetMinHeight(400)
    window:SetScreenLock(true)
    place(window)
    window:MakePopup()
    window.OnRemove = function(self)
        local x, y = self:GetPos()
        cookie.Set(GEOMETRY, string.format("%d %d %d %d", x, y, self:GetWide(), self:GetTall()))
    end

    -- Holds the keyboard while nothing is being typed. Without it the search box
    -- takes the focus and swallows every key.
    local rest = vgui.Create("EditablePanel", window)
    window.rest = rest
    rest:SetSize(1, 1)
    rest:SetKeyboardInputEnabled(true)
    rest.OnKeyCodePressed = function(_, key)
        if key == KEY_F and input.IsControlDown() then window.search:RequestFocus() end
    end

    local nav = vgui.Create("DPanel", window)
    window.nav = nav
    nav:SetPaintBackground(false)
    nav:Dock(LEFT)
    nav:SetWide(200)
    nav:DockMargin(3, 3, 0, 3)

    local field = vgui.Create("BLR.TextField", nav)
    window.search = field
    field.live = true
    field:SetPlaceholderText(L("blr.search.placeholder"))
    field:Dock(TOP)
    field:SetTall(28)
    field:DockMargin(0, 0, 0, 6)
    field:SetUpdateOnType(false)
    field.set = function(text)
        window.searching = string.Trim(text) ~= ""
        timer.Create("BLR_Search", 0.1, 1, function()
            if not IsValid(window) then return end
            if window.searching then search(window, text) else window:Show(window.current) end
        end)
    end

    -- Only for people who may change the server's settings.
    local everyone = vgui.Create("DCheckBoxLabel", nav)
    everyone:SetFont("BLR.Text")
    everyone:SetText(L("blr.mode.server"))
    everyone:SetTooltip(L("blr.mode.server.help"))
    everyone:Dock(BOTTOM)
    everyone:DockMargin(2, 6, 0, 2)
    everyone.OnChange = function(_, on)
        if UI.serverMode == on then return end
        UI.serverMode = on
        window:Show(window.current)
    end

    local body = vgui.Create("DPanel", window)
    window.body = body
    body:SetPaintBackground(false)
    body:Dock(FILL)

    local think = window.Think
    window.Think = function(self)
        think(self)
        self:SetAlpha(255 * BLR.General.opacity.value)
        local allowed = BLR.Link.canManage and not game.SinglePlayer()
        if everyone:IsVisible() ~= allowed then
            everyone:SetVisible(allowed)
            nav:InvalidateLayout()
        end
        if self.developer ~= UI.DeveloperMode() then
            self.developer = UI.DeveloperMode()
            buildTree(self)
            if self.current == "developer" then self:Show("home") else self.tree:SetSelectedItem(self.nodes[self.current]) end
        end
        -- Losing the rights drops back to the player's own settings.
        if UI.serverMode and not BLR.Link.canManage then everyone:SetChecked(false) UI.serverMode = false end
    end

    --- Starts the bar above the page. Buttons are added with window:Action.
    function window:SetHeader(title, help)
        if IsValid(self.header) then self.header:Remove() end
        local header = vgui.Create("BLR.Line", body):Setup(title, help)
        self.header = header
        header:Dock(TOP)
        header:SetZPos(-1)
        header.title:SetFont("BLR.Title")
    end

    --- Adds a button beside the title. spec = { text, icon, onClick, disabled }
    function window:Action(spec, tooltip)
        local button = vgui.Create("BLR.Button")
        table.Merge(button:GetTable(), spec)
        button:Fit()
        if tooltip then button:SetTooltip(tooltip) end
        return self.header:AddSide(button)
    end

    function window:NewPage()
        if IsValid(self.sheet) then self.sheet:Remove() end
        if IsValid(self.page) then self.page:Remove() end
        self.page = vgui.Create("BLR.Page", body)
        self.page:Dock(FILL)
        return self.page
    end

    --- Splits the page into its tabs. build(page, defs, tab id) runs when a tab is first opened.
    function window:Tabs(defs, build)
        if IsValid(self.page) then self.page:Remove() end
        local id = self.current
        local sheet = vgui.Create("DPropertySheet", body)
        self.sheet = sheet
        sheet:Dock(FILL)
        sheet:DockMargin(0, 0, 0, 0)
        sheet:SetPadding(0)
        sheet:SetFadeTime(0)
        local function show(tab)
            self.page = tab:GetPanel()
            if self.page.built then return end
            self.page.built = true
            build(self.page, tab.blr.defs, tab.blr.id)
        end
        sheet.OnActiveTabChanged = function(_, _, tab)
            UI.tab[id] = tab.blr.id
            show(tab)
        end
        local chosen
        for _, info in ipairs(tabsOf(S.pageById[id], defs)) do
            local content = vgui.Create("BLR.Page", sheet)
            local tab = sheet:AddSheet(info.title, content).Tab
            content:SetPos(0, 34)
            tab.blr = info
            tab:SetFont("BLR.Text")
            tab.GetTabHeight = function() return 32 end
            if not chosen or UI.tab[id] == info.id then chosen = tab end
        end
        if sheet:GetActiveTab() ~= chosen then sheet:SetActiveTab(chosen) else show(chosen) end
    end

    local function resetPage(id)
        UI.Ask({
            title = L("blr.action.reset_page"), text = L("blr.action.reset_page.confirm", { page = L("blr.page." .. id) }), confirm = L("blr.action.reset_page"),
            onConfirm = function()
                for _, def in ipairs(UI.PageSettings(id, true)) do S.Reset(def) end
            end,
        })
    end

    function window:Show(id)
        local page = S.pageById[id]
        if not page or not UI.IsListed(page) then
            id = "home"
            page = S.pageById[id]
        end
        self.current, self.searching = id, false
        self.search:SetText("")
        self.tree:SetSelectedItem(self.nodes[id])
        local heading = self.nodes[id]:GetParentNode()
        if heading ~= self.tree:Root() and not heading:GetExpanded() then heading:SetExpanded(true, true) end

        local help = "blr.page." .. id .. ".desc"
        self:SetHeader(L("blr.page." .. id), UI.serverMode and L("blr.mode.server.help") or BLR.HasPhrase(help) and L(help) or nil)
        local master = page.master and S.byId[page.master]
        if master then
            self.header:SetLeft(UI.Control(self.header, master))
            self.header.left:SetTooltip(UI.Label(master))
        end
        local settings = UI.PageSettings(id, true)
        if #settings > 0 and not UI.serverMode then
            self:Action({
                text = L("blr.action.reset_page"), icon = "arrow_undo", onClick = function() resetPage(id) end,
                disabled = function()
                    for _, def in ipairs(settings) do if UI.IsChanged(def) then return false end end
                    return true
                end,
            })
        end

        local content = self:NewPage()
        local builder = UI.Builders[id]
        if builder then builder(content, self)
        elseif page.tabs then self:Tabs(UI.PageSettings(id), function(tab, defs) UI.FillSettings(tab, defs) end)
        else UI.FillSettings(content, UI.PageSettings(id)) end
        cookie.Set("blr_page", id)
    end

    window.developer = UI.DeveloperMode()
    buildTree(window)
    window:Show(pageId or cookie.GetString("blr_page", "home"))
    rest:RequestFocus()
    return window
end

function UI.Close()
    if IsValid(UI.picker) then UI.picker:Remove() end
    if IsValid(UI.window) then UI.window:Remove() end
    UI.window = nil
end

function UI.Toggle()
    if IsValid(UI.window) then UI.Close() else UI.Open() end
end

--- A question on top of the window. fields = { title, text, input, confirm, onConfirm }
function UI.Ask(fields)
    if fields.input then
        UI.Style(Derma_StringRequest(fields.title, fields.text, fields.input, fields.onConfirm, nil, fields.confirm, L("blr.action.cancel")))
    else
        UI.Style(Derma_Query(fields.text, fields.title, fields.confirm, fields.onConfirm, L("blr.action.cancel")))
    end
end

hook.Add("OnScreenSizeChanged", "BLR_UI", function() UI.Close() end)

-- Escape closes this window before it opens the game's menu.
hook.Add("OnPauseMenuShow", "BLR_UI", function()
    if not IsValid(UI.window) then return end
    UI.Close()
    return false
end)
