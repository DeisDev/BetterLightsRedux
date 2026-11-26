local UI = BLR.UI
local L = BLR.L

UI.SetBuilder("compatibility", function(page)
    local installed, missing = {}, {}
    for _, adapter in ipairs(BLR.Weapons.adapters) do
        local target = BLR.Weapons.IsInstalled(adapter) and installed or missing
        target[#target + 1] = adapter
    end

    if #installed == 0 then page:Note(L("blr.compatibility.none"), "information") end
    local bases = #installed > 0 and page:Group(L("blr.section.bases"), "compatibility_bases")
    for _, adapter in ipairs(installed) do
        bases:Add(UI.Row(adapter.enabled))
        if adapter.flashlightEnabled then bases:Add(UI.Row(adapter.flashlightEnabled)) end
    end
    if #missing > 0 then
        local names = {}
        for i, adapter in ipairs(missing) do names[i] = adapter.name end
        page:Note(L("blr.compatibility.supported", { names = table.concat(names, ", ") }), "plugin")
    end

    local found
    for _, compat in ipairs(BLR.Compat.list) do
        if compat.present then
            found = found or page:Group(L("blr.section.addons"), "compatibility_addons")
            found:Add(UI.Row(compat.enabled))
        end
    end
    if not found then page:Note(L("blr.compatibility.no_addons"), "information") end
end)
