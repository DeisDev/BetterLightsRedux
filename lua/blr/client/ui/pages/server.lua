local UI = BLR.UI
local L = BLR.L
local S = BLR.Settings

UI.SetBuilder("server", function(page, window)
    local link = BLR.Link
    if not link.present then page:Note(L("blr.server.absent"), "information") return end
    if not link.compatible then page:Note(L("blr.server.mismatch", { server = link.version, client = BLR.Version }), "error") end

    local forced = {}
    for _, def in ipairs(S.list) do if S.IsForced(def) then forced[#forced + 1] = def end end

    if link.canManage then
        page:Note(L("blr.server.manage"), "server")
        page:Buttons({
            {
                text = L("blr.server.force_mine"), icon = "server_go",
                onClick = function()
                    UI.Ask({
                        title = L("blr.server.force_mine"), text = L("blr.server.force_mine.confirm"), confirm = L("blr.action.apply"),
                        onConfirm = function()
                            local edits = {}
                            for _, def in ipairs(S.list) do
                                if def.forcible then edits[def.id] = def.codec.encode(def, S.Local(def)) end
                            end
                            link.Edit(edits)
                        end,
                    })
                end,
            },
            {
                text = L("blr.server.clear"), icon = "bin",
                onClick = function()
                    UI.Ask({
                        title = L("blr.server.clear"), text = L("blr.server.clear.confirm"), confirm = L("blr.server.clear"),
                        onConfirm = function()
                            local edits = {}
                            for id in pairs(S.forced) do edits[id] = false end
                            link.Edit(edits)
                        end,
                    })
                end,
            },
        })
    else
        page:Note(L("blr.server.viewer"), "lock")
    end

    page:Heading(L("blr.server.forced", { count = #forced }))
    if #forced == 0 then page:Note(L("blr.server.none_forced")) return end
    for _, group in ipairs(S.pages) do
        local defs = {}
        for _, def in ipairs(forced) do if def.page == group.id then defs[#defs + 1] = def end end
        if #defs > 0 then
            UI.FillSettings(page, defs, { title = L("blr.page." .. group.id), single = true })
        end
    end

    hook.Add("BLR_PolicyChanged", page, function()
        -- The list only changes shape here; values update by themselves.
        local count = table.Count(S.forced)
        if count ~= #forced and window.current == "server" and not window.searching then timer.Simple(0, function() if IsValid(window) then window:Show("server") end end) end
    end)
end)
