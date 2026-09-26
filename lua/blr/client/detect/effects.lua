-- Watches the Lua effects and methods that weapon bases run once per shot.
--
-- The original always runs, once, with its original arguments. Wrapping happens
-- after every addon has loaded and covers the shared base, not each weapon.

local E = BLR.Effects or { originals = {}, watchers = {} }
BLR.Effects = E

E.installed = E.installed or {}

local U = BLR.Util
local W = BLR.Weapons

local function effectNames()
    local names = {}
    local files, folders = file.Find("effects/*", "LUA")
    for _, name in ipairs(files) do names[#names + 1] = string.StripExtension(name) end
    for _, name in ipairs(folders) do names[#names + 1] = name end
    return names
end

--- Calls fn(data, name) whenever a Lua effect whose name matches the pattern starts.
-- Lights the effect creates itself are replaced; their colour is passed as the third argument.
function BLR.WatchEffect(pattern, fn)
    E.watchers[pattern] = fn
    if BLR.Ready then E.Install() end
end

local function wrap(name, fn)
    local original = E.originals[name]
    if not original then
        local effect = effects.Create(name)
        if not (effect and effect.Init) then return end
        original = effect.Init
        E.originals[name] = original
    end
    local effect = effects.Create(name)
    effect.Init = function(self, data)
        -- EffectData is reused by the engine, so read it before the effect does anything.
        local shot = {
            entity = data:GetEntity(), attachment = data:GetAttachment(), surface = data:GetSurfaceProp(),
            hitbox = data:GetHitBox(), origin = data:GetOrigin(), normal = data:GetNormal(), scale = data:GetScale(),
        }
        if not BLR.Active() then return original(self, data) end
        shot.color = W.CaptureLight(original, self, data)
        U.CallForeign("effect " .. name, fn, shot, name)
    end
    effects.Register(effect, name)
end

local function wrapMethod(target, name, id, handler)
    local key = id .. "." .. name
    local original = E.originals[key] or target[name]
    if not isfunction(original) then return end
    E.originals[key] = original
    target[name] = function(self, ...)
        if not BLR.Active() then return original(self, ...) end
        local results
        local args, count = { ... }, select("#", ...)
        local color = W.CaptureLight(function() results = { original(self, unpack(args, 1, count)) } end)
        U.CallForeign(key, handler, self, color, ...)
        return unpack(results or {}, 1, table.maxn(results or {}))
    end
end

function E.Install()
    for _, name in ipairs(effectNames()) do
        for pattern, fn in pairs(E.watchers) do
            if string.find(string.lower(name), pattern) then wrap(string.lower(name), fn) break end
        end
    end

    for _, adapter in ipairs(W.adapters) do
        if adapter.install and not E.installed[adapter.id] and W.IsInstalled(adapter) then
            E.installed[adapter.id] = true
            U.CallForeign(adapter.id .. " install", adapter.install)
        end
        for _, base in ipairs(adapter.bases or {}) do
            local stored = weapons.GetStored(base)
            for name, read in pairs(stored and adapter.methods or {}) do
                wrapMethod(stored, name, base, function(wep, color, ...)
                    local shot = read(wep, ...)
                    if not shot then return end
                    shot.color = color
                    BLR.Muzzle.Fire(wep, "effect", shot)
                end)
            end
        end
        for class, methods in pairs(adapter.entityMethods or {}) do
            local stored = scripted_ents.GetStored(class)
            for name, read in pairs(stored and methods or {}) do
                wrapMethod(stored.t, name, class, function(ent, color, ...)
                    local wep, shot = read(ent, ...)
                    if not IsValid(wep) then return end
                    shot.color = color
                    BLR.Muzzle.Fire(wep, "effect", shot)
                end)
            end
        end
    end
end

local function watchAdapters()
    for _, adapter in ipairs(W.adapters) do
        for _, pattern in ipairs(adapter.effects or {}) do
            E.watchers[pattern] = function(shot, name)
                shot.effect = name
                local wep = shot.entity
                if not (IsValid(wep) and wep:IsWeapon()) then return end
                if adapter.effectsSkipFirstPerson and W.InFirstPerson(wep:GetOwner()) then return end
                BLR.Muzzle.Fire(wep, "effect", shot)
            end
        end
    end
end

hook.Add("InitPostEntity", "BLR_Effects", function()
    watchAdapters()
    E.Install()
end)
