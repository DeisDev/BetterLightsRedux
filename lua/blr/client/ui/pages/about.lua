local UI = BLR.UI
local L = BLR.L

-- The number at the end of the addon's Workshop address. The Steam link stays hidden until it is filled in.
local WORKSHOP_ID = ""
local REPOSITORY = BLR.News.Page

local AUTHOR = { name = "Catsniffer", steamID = "76561199216202475", url = "https://steamcommunity.com/id/catsniffermeow/" }

-- Everyone else who helped: { name = "...", url = "...", role = "blr.about.role.code" }. The url is optional.
-- Roles are phrases, so add one to the .properties file for a new kind of help.
local CONTRIBUTORS = {}

local function addLink(group, spec)
    local line = group:Add(UI.Line(spec.title, spec.help))
    line:SetLeft(UI.Icon(spec.icon))
    if not spec.url then return end
    local button = line:AddSide(vgui.Create("BLR.Button"))
    button.text = L("blr.action.open")
    button.onClick = function() gui.OpenURL(spec.url) end
    button:SetTooltip(spec.url)
    button:Fit()
end

local function addAuthor(page)
    local panel = vgui.Create("DPanel")
    panel:SetPaintBackground(false)
    panel:SetTall(64)
    local avatar = vgui.Create("AvatarImage", panel)
    avatar:SetSize(64, 64)
    avatar:SetSteamID(AUTHOR.steamID, 64)
    local labels = {}
    local function label(text, font, y)
        local control = vgui.Create("DLabel", panel)
        control:SetFont(font)
        control:SetText(text)
        control:SetTall(20)
        control:SetPos(78, y)
        labels[#labels + 1] = control
    end
    label(L("blr.about.version", { version = BLR.Version }), "BLR.Bold", 11)
    label(L("blr.about.author", { name = AUTHOR.name }), "BLR.Text", 33)
    local button = vgui.Create("BLR.Button", panel)
    button.text = L("blr.about.profile")
    button.onClick = function() gui.OpenURL(AUTHOR.url) end
    button:Fit()
    -- In line with the buttons of the groups below.
    panel.PerformLayout = function(_, w, h)
        button:SetPos(w - button:GetWide() - 12, (h - button:GetTall()) / 2)
        for _, control in ipairs(labels) do control:SetWide(button:GetX() - 78 - 12) end
    end
    page:Place(panel)
end

UI.SetBuilder("about", function(page)
    addAuthor(page)
    page:Note(L("blr.about.text"))

    if #CONTRIBUTORS > 0 then
        local people = page:Group(L("blr.about.contributors"), "about_contributors")
        for _, person in ipairs(CONTRIBUTORS) do
            addLink(people, { title = person.name, help = L(person.role), icon = "user", url = person.url })
        end
    end

    local links = page:Group(L("blr.about.links"), "about_links")
    if WORKSHOP_ID ~= "" then
        addLink(links, {
            title = L("blr.about.steam"), help = L("blr.about.steam.help"), icon = "world",
            url = "https://steamcommunity.com/sharedfiles/filedetails/?id=" .. WORKSHOP_ID,
        })
    end
    addLink(links, { title = L("blr.about.github"), help = L("blr.about.github.help"), icon = "page_white_code", url = REPOSITORY })
    addLink(links, { title = L("blr.about.issues"), help = L("blr.about.issues.help"), icon = "bug", url = REPOSITORY .. "/issues" })
    addLink(links, { title = L("blr.about.license"), help = L("blr.about.license.help"), icon = "page_white_text", url = REPOSITORY .. "/blob/main/LICENSE" })
    addLink(links, { title = "NWMPublisher", help = L("blr.about.nwmpublisher.help"), icon = "betterlights_redux/icon16/nwmpublisher.png", url = "https://github.com/DeisDev/nwmpublisher" })
end)
