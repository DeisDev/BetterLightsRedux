local UI = BLR.UI
local L = BLR.L
local P = BLR.Profiles

local function copyCode(values)
    SetClipboardText(P.Encode(values))
    notification.AddLegacy(L("blr.profiles.copied"), NOTIFY_GENERIC, 3)
end

UI.SetBuilder("profiles", function(page, window)
    local function refresh() window:Show("profiles") end

    page:Buttons({
        {
            text = L("blr.profiles.save"), icon = "add",
            onClick = function()
                UI.Ask({
                    title = L("blr.profiles.save"), text = L("blr.profiles.save.help"), input = "", confirm = L("blr.action.save"),
                    onConfirm = function(name) if P.Save(name) then refresh() end end,
                })
            end,
        },
        { text = L("blr.profiles.copy"), icon = "page_copy", onClick = function() copyCode(P.Capture()) end },
        {
            text = L("blr.profiles.import"), icon = "page_paste",
            onClick = function()
                UI.Ask({
                    title = L("blr.profiles.import"), text = L("blr.profiles.import.help"), input = "", confirm = L("blr.action.apply"),
                    onConfirm = function(code)
                        local values = P.Decode(code)
                        if values then P.Apply(values) end
                        notification.AddLegacy(L(values and "blr.profiles.imported" or "blr.profiles.bad_code"), values and NOTIFY_GENERIC or NOTIFY_ERROR, 4)
                    end,
                })
            end,
        },
    })

    local names = P.Names()
    if #names == 0 then page:Note(L("blr.profiles.empty"), "information") return end
    local group = page:Group()
    for _, name in ipairs(names) do
        local line = group:Add(UI.Line(name, L("blr.profiles.changes", { count = table.Count(P.Get(name)) })))
        line:SetLeft(UI.Icon("disk"))
        local function icon(image, tip, onClick)
            local b = line:AddSide(vgui.Create("BLR.IconButton"))
            b.icon, b.onClick = image, onClick
            b:SetTooltip(L(tip))
        end
        local apply = line:AddSide(vgui.Create("BLR.Button"))
        apply.text = L("blr.action.apply")
        apply.onClick = function()
            P.Apply(P.Get(name))
            notification.AddLegacy(L("blr.profiles.applied", { name = name }), NOTIFY_GENERIC, 3)
        end
        apply:Fit()
        icon("page_copy", "blr.profiles.copy_this", function() copyCode(P.Get(name)) end)
        icon("page_save", "blr.profiles.overwrite", function()
            UI.Ask({
                title = L("blr.profiles.overwrite"), text = L("blr.profiles.overwrite.confirm", { name = name }), confirm = L("blr.action.save"),
                onConfirm = function() P.Save(name) refresh() end,
            })
        end)
        icon("bin", "blr.action.delete", function()
            UI.Ask({
                title = L("blr.action.delete"), text = L("blr.profiles.delete.confirm", { name = name }), confirm = L("blr.action.delete"),
                onConfirm = function() P.Delete(name) refresh() end,
            })
        end)
    end
end)
