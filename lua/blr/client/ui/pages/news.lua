local UI = BLR.UI
local L = BLR.L
local News = BLR.News

local MAX_POSTS = 5

local function title(page, text, date, tag)
    page:Heading(table.concat({ text, date, tag }, "  |  "))
end

local function show(page, posts, releases)
    for i = 1, math.min(#posts, MAX_POSTS) do
        local post = posts[i]
        title(page, post.title, post.date)
        for _, line in ipairs(post.lines) do page:Note(line) end
        local buttons = {}
        for _, link in ipairs(post.links) do
            buttons[#buttons + 1] = { text = link.text, icon = "world_link", onClick = function() gui.OpenURL(link.url) end }
        end
        if #buttons > 0 then page:Buttons(buttons) end
    end
    if #releases > 0 and #posts > 0 then page:Heading(L("blr.news.changelog")) end
    for _, release in ipairs(releases) do
        title(page, release.version, release.date, release.version == BLR.Version and L("blr.news.installed") or nil)
        for _, group in ipairs(release.groups) do
            page:Note(group.title)
            for _, line in ipairs(group.lines) do page:Note("• " .. line) end
        end
    end
end

-- status: "loading" until both downloads finish, then "ok" or "failed".
local function build(page, status)
    local posts = News.ParseNews(News.Saved("news") or "")
    local releases = News.ParseChangelog(News.Saved("changelog") or "")
    local empty = #posts == 0 and #releases == 0
    if status == "failed" then
        page:Note(L(empty and "blr.news.failed" or "blr.news.offline"), "error")
        page:Buttons({ { text = L("blr.news.open"), icon = "world_link", onClick = function() gui.OpenURL(News.Page) end } })
    elseif empty then
        page:Note(L(status == "loading" and "blr.news.loading" or "blr.news.none"), "information")
    end
    show(page, posts, releases)
    News.MarkRead()
end

UI.SetBuilder("news", function(page, window)
    build(page, "loading")
    local left, allOk, anyChanged = 2, true, false
    local wasEmpty = not (News.Saved("news") or News.Saved("changelog"))
    local function done(ok, changed)
        left, allOk, anyChanged = left - 1, allOk and ok, anyChanged or changed
        if left > 0 or not IsValid(page) or window.page ~= page then return end
        if allOk and not anyChanged and not wasEmpty then return end
        build(window:NewPage(), allOk and "ok" or "failed")
    end
    News.Fetch("news", done)
    News.Fetch("changelog", done)
end)
