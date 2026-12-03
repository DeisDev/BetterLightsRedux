-- The changelog and news posts, read from the project's repository, and what
-- the player has already seen. Downloads are only ever shown as plain text.

local News = BLR.News or {}
BLR.News = News

local FOLDER = "betterlights_redux"
local REPOSITORY = "DeisDev/BetterLightsRedux"
local RAW = "https://raw.githubusercontent.com/" .. REPOSITORY .. "/main/"
local MAX_BYTES = 256 * 1024
-- GitHub serves a cached copy for five minutes, so asking sooner is pointless.
local FRESH_FOR = 300
local CHECK_EVERY = 86400

News.Page = "https://github.com/" .. REPOSITORY

News.Feeds = {
    changelog = { url = RAW .. "CHANGELOG.md", file = FOLDER .. "/changelog.txt" },
    news = { url = RAW .. "NEWS.md", file = FOLDER .. "/news.txt" },
}

-- Markdown to plain text. Links are collected so the page can offer them as buttons.
local function plain(line, links)
    line = string.gsub(line, "%[([^%]]+)%]%((%S-)%)", function(text, url)
        if links and string.match(url, "^https://") then links[#links + 1] = { text = text, url = url } end
        return text
    end)
    return (string.gsub(string.gsub(line, "%*%*", ""), "`", ""))
end

local function lines(text)
    return ipairs(string.Explode("\n", (string.gsub(text, "\r", ""))))
end

-- Adds a line to a list of paragraphs, joining the ones that were wrapped by hand.
local function append(list, line, fresh)
    if fresh or #list == 0 then list[#list + 1] = line else list[#list] = list[#list] .. " " .. line end
end

--- Reads a changelog: { { version, date, groups = { { title, lines } } } }, newest first.
function News.ParseChangelog(text)
    local releases, release, group = {}, nil, nil
    for _, raw in lines(text) do
        local line = string.Trim(raw)
        if string.StartsWith(line, "## ") then
            local version, date = string.match(line, "^## %[([^%]]+)%]%s*%-?%s*(.*)$")
            release, group = nil, nil
            if version and string.lower(version) ~= "unreleased" then
                release = { version = version, date = date, groups = {} }
                releases[#releases + 1] = release
            end
        elseif release and string.StartsWith(line, "### ") then
            group = { title = string.sub(line, 5), lines = {} }
            table.insert(release.groups, group)
        elseif group and line ~= "" and not string.match(line, "^%[[^%]]+%]:") then
            local item = string.match(line, "^[%-%*] (.+)$")
            append(group.lines, plain(item or line), item ~= nil)
        end
    end
    return releases
end

--- Reads news posts: { { id, date, title, lines, links } }, in the order written.
function News.ParseNews(text)
    local posts, post, gap = {}, nil, true
    for _, raw in lines(text) do
        local line = string.Trim(raw)
        if string.StartsWith(line, "## ") then
            local date, title = string.match(line, "^## (%d%d%d%d%-%d%d%-%d%d)%s*%-%s*(.+)$")
            post, gap = nil, true
            if date then
                post = { id = date .. " " .. title, date = date, title = plain(title), lines = {}, links = {} }
                posts[#posts + 1] = post
            end
        elseif line == "" then
            gap = true
        elseif post then
            local item = string.match(line, "^[%-%*] (.+)$")
            append(post.lines, plain(item and "• " .. item or line, post.links), gap or item ~= nil)
            gap = false
        end
    end
    return posts
end

--- The last downloaded text of a feed, or nil if there has never been one.
function News.Saved(id)
    local feed = News.Feeds[id]
    if feed.text == nil then feed.text = file.Read(feed.file, "DATA") or false end
    return feed.text or nil
end

--- Downloads a feed. done(ok, changed) runs once it has arrived or failed.
function News.Fetch(id, done)
    local feed = News.Feeds[id]
    if feed.fetched and RealTime() - feed.fetched < FRESH_FOR then done(true, false) return end
    feed.waiting = feed.waiting or {}
    table.insert(feed.waiting, done)
    if #feed.waiting > 1 then return end

    local function finish(ok, changed)
        local waiting = feed.waiting
        feed.waiting = nil
        for _, callback in ipairs(waiting) do callback(ok, changed) end
    end
    http.Fetch(feed.url, function(body, _, _, code)
        -- Error pages also arrive here. Both files start with a heading.
        if code ~= 200 or #body > MAX_BYTES or not string.StartsWith(body, "# ") then finish(false, false) return end
        feed.fetched = RealTime()
        local changed = body ~= News.Saved(id)
        if changed then
            feed.text = body
            file.CreateDir(FOLDER)
            file.Write(feed.file, body)
        end
        finish(true, changed)
    end, function() finish(false, false) end)
end

local SEEN_VERSION, SEEN_POST, CHECKED = "blr_seen_version", "blr_seen_post", "blr_news_checked"

local function latestPost()
    if News.latestFor ~= News.Saved("news") then
        News.latestFor = News.Saved("news")
        News.latest = News.latestFor and News.ParseNews(News.latestFor)[1]
    end
    return News.latest
end

local function unreadPost()
    local post = latestPost()
    return post and cookie.GetString(SEEN_POST, "") ~= post.id and post or nil
end

--- Whether there is a version or a news post the player hasn't looked at.
function News.Unread()
    return cookie.GetString(SEEN_VERSION, "") ~= BLR.Version or unreadPost() ~= nil
end

function News.MarkRead()
    cookie.Set(SEEN_VERSION, BLR.Version)
    local post = latestPost()
    if post then cookie.Set(SEEN_POST, post.id) end
end

local function say(key, args)
    chat.AddText(Color(255, 180, 84), BLR.L("blr.name") .. ": ", color_white, BLR.L(key, args))
end

--- Looks for a new post, at most once a day, and mentions it in chat.
-- quiet marks what is there as seen: a first install has nothing to catch up on.
function News.Check(quiet)
    if not BLR.General.checkNews.value then return end
    if os.time() - cookie.GetNumber(CHECKED, 0) < CHECK_EVERY then return end
    News.Fetch("news", function(ok)
        if not ok then return end
        cookie.Set(CHECKED, os.time())
        local post = unreadPost()
        if not post then return end
        if quiet then cookie.Set(SEEN_POST, post.id) else say("blr.notice.news", { title = post.title }) end
    end)
end

hook.Add("InitPostEntity", "BLR_News", function()
    timer.Simple(6, function()
        local seen = cookie.GetString(SEEN_VERSION, "")
        local first = seen == ""
        if seen ~= BLR.Version and BLR.General.announceUpdates.value then
            say(first and "blr.notice.welcome" or "blr.notice.updated", { version = BLR.Version })
        end
        if first then cookie.Set(SEEN_VERSION, BLR.Version) end
        News.Check(first)
    end)
end)
