-- SPDX-License-Identifier: GPL-3.0-or-later
-- Better Lights Redux loader. Files load in the order listed here.

BLR = BLR or {}
BLR.Version = "1.0.0"
BLR.Protocol = 1

local ROOT = "blr/"

local SHARED = {
    "vendor/cami",
    "core/util",
    "core/settings",
    "core/access",
    "core/policy",
    "core/registry",
    "core/compat",

    "settings/general",
    "settings/flashlight",
    "settings/muzzle",
    "settings/maplights",
    "settings/performance",

    "lights/fire",
    "lights/flashes",
    "lights/combine",
    "lights/creatures",
    "lights/weapons",
    "lights/projectiles",
    "lights/pickups",

    "compat/projectilemod",
}

local CLIENT_FILES = {
    "client/i18n",
    "client/server_link",
    "client/render/lights",
    "client/render/glows",
    "client/render/flashes",
    "client/render/projectors",
    "client/render/beams",

    "client/weapons/registry",
    "client/weapons/engine",
    "client/weapons/tfa",
    "client/weapons/cw2",
    "client/weapons/arccw",
    "client/weapons/arc9",
    "client/weapons/tacrp",
    "client/weapons/m9k",
    "client/weapons/mwbase",
    "client/weapons/sandstorm",
    "client/weapons/fas2",
    "client/weapons/draconic",
    "client/weapons/vjbase",

    "client/detect/effects",
    "client/detect/muzzle",
    "client/detect/explosions",
    "client/detect/impacts",
    "client/detect/entities",

    "client/flashlight/cookies",
    "client/flashlight/mount",
    "client/flashlight/players",
    "client/flashlight/bounce",
    "client/flashlight/look",
    "client/flashlight/searchlights",
    "client/flashlight/npcs",

    "client/maplights/worldlights",
    "client/maplights/shadows",
    "client/maplights/body",
    "client/maplights/picker",

    "client/actions",
    "client/profiles",
    "client/news",
    "client/ui/skin",
    "client/ui/controls",
    "client/ui/rows",
    "client/ui/window",
    "client/ui/pages/home",
    "client/ui/pages/maplights",
    "client/ui/pages/profiles",
    "client/ui/pages/compatibility",
    "client/ui/pages/server",
    "client/ui/pages/about",
    "client/ui/pages/news",
    "client/ui/pages/developer",
    "client/ui/entrypoints",
}

local SERVER_FILES = {
    "server/policy",
    "server/npc_state",
    "server/shots",
    "server/flashlight",
    "server/vjbase",
    "server/m9k",
}

for _, name in ipairs(SHARED) do
    AddCSLuaFile(ROOT .. name .. ".lua")
    include(ROOT .. name .. ".lua")
end

if SERVER then
    for _, name in ipairs(CLIENT_FILES) do AddCSLuaFile(ROOT .. name .. ".lua") end
    for _, name in ipairs(SERVER_FILES) do include(ROOT .. name .. ".lua") end
else
    for _, name in ipairs(CLIENT_FILES) do include(ROOT .. name .. ".lua") end
end

-- Other addons register lights, weapon bases and settings from this hook,
-- whichever of the two addons happened to load first.
hook.Add("Initialize", "BLR_Register", function()
    hook.Run("BLR_Register", BLR)
    BLR.Ready = true
    hook.Run("BLR_Loaded", BLR)
end)
