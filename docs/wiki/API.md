# API

Other addons can add lights, flashes, lenses, keys, weapon bases and support for other addons. Register them from the `BLR_Register` hook, which runs once at `Initialize` and works whichever addon loads first. If Better Lights Redux isn't installed, the hook never runs, so you don't need to check for it.

```lua
hook.Add("BLR_Register", "MyAddon", function(BLR)
    -- register things here
end)
```

Put the file in `lua/autorun` so it runs on both the client and the server. Glows, flashes, settings and addon support have to exist on the server too, or it can't force their settings. `BLR.ReportShot` is server only. Everything else on this page is client only, so wrap it in `if CLIENT then`.

## Glows

A glow is a light that stays on an entity. Registering one also adds its settings to the World lights page.

```lua
BLR.RegisterGlow({
    id = "my_lamp",
    title = "My lamp",
    classes = { "my_lamp_entity" },
    colors = { on = Color(255, 200, 120), broken = Color(255, 60, 40) },
    main = "on",
    size = 180,
    intensity = 3,
    flicker = 0.1,
    anchors = { { attachment = "bulb" } },
    state = function(ent, cfg, light)
        return ent:Health() > 0 and "on" or "broken"
    end,
})
```

| Field | Meaning |
|---|---|
| `id`, `classes`, `size` | Required. `size` is the reach in units |
| `title` | Name in the settings window. Leave it out to use the phrase `blr.light.glow.<id>` |
| `page`, `section` | Where its settings go. Defaults to `world` and `other` |
| `color` | One colour |
| `colors`, `main` | Several named colours, and the one that stands for the light in menus |
| `intensity` | 1 is a dim eye, 4 is a lamp. Defaults to 1 |
| `anchors` | Where the light sits. Each is `{ attachment = name }`, `{ bone = name }`, or `{ pos = function(ent, light) return Vector() end }`. The first two take an optional `offset`. Defaults to the entity's centre |
| `state` | Return `false` for off, `true` for on, or a colour name. A second and third result scale intensity and size |
| `flicker` | Default flicker from 0 to 1. Adds a slider |
| `ragdoll` | `true` keeps the light on the NPC's corpse for a while |
| `priority` | Multiplies its importance when lights compete for a place |
| `settings` | Extra settings, available in `state` as `cfg.<name>.value` |
| `enabled` | `false` leaves it off by default |

`state` runs often, so keep it cheap. Remove a glow with `BLR.UnregisterGlow(id)`.

## Flashes

```lua
BLR.RegisterFlash({
    id = "my_zap",
    title = "My zap",
    page = "effects",
    color = Color(120, 180, 255),
    size = 200,
    intensity = 6,
    duration = 0.2,
    curve = "blast",
})
```

Then fire it on the client:

```lua
BLR.EmitFlash("my_zap", pos, { scale = 1.5 })
```

The options are `color`, `scale` (brightness), `sizeScale` and `follow(flash)`, which can move `flash.pos` every frame.

Curves are `spark` (fades quickly), `blast` (sharp peak, then a longer glow) and `linger` (slow fade). Set `cools = true` to make the flash redden as it fades.

## Explosions

The engine's own explosion effect is picked up automatically. For anything else:

```lua
BLR.Explode(pos, { scale = 1.5, sizeScale = 1.2 })
BLR.RegisterExplosionEffect("^my_explosion$")
```

`RegisterExplosionEffect` takes a Lua pattern that matches the name of a Lua effect. Use it instead of changing the effect's code.

To react to an effect without lighting an explosion:

```lua
BLR.WatchEffect("^my_effect$", function(data, name)
    BLR.EmitFlash("my_zap", data.origin)
end)
```

`data` has `entity`, `attachment`, `surface`, `hitbox`, `origin`, `normal`, `scale`, and `color` if the effect created its own light.

## Weapon bases

Weapons that call `self:ShootEffects()` or `owner:MuzzleFlash()` already work. An adapter is for bases that play their own muzzle effect or move the muzzle.

```lua
BLR.RegisterWeaponBase({
    id = "my_base",
    name = "My weapon base",
    bases = { "my_gun_base" },
    effects = { "^my_muzzle$" },
    suppressed = function(wep) return wep.Suppressed end,
})
```

| Field | Meaning |
|---|---|
| `id`, `name` | Required |
| `bases` | Base classes. Every weapon derived from them is covered |
| `prefixes` | Class name prefixes, for packs without a shared base |
| `effects` | Patterns for Lua effects that play once per shot. The effect's entity must be the weapon |
| `methods` | `{ Name = function(wep, ...) return {} end }`. Runs after the base's method. Return a table for a shot, or `false` for none |
| `effectsSkipFirstPerson` | `true` when `methods` already covers the shooter's own view |
| `muzzle` | `function(wep, firstPerson, shot) return pos, ang end`, if the standard attachments are wrong |
| `install` | Runs once if the base is present, for anything the other fields can't do |
| `reportsShots` | `true` when `install` calls `BLR.Muzzle.Fire(wep, "effect", shot)` for each shot |
| `suppressed` | `function(wep, shot)`. Return `true` to dim the flash. `shot.effect` names the effect that played |
| `silent` | Return `true` for things that never flash and have no barrel, such as knives and grenades |
| `flashOff` | Return `true` while the gun or one of its attachments has switched its flash off |
| `defaultLight` | The base's stock light colour, which is ignored when copying a weapon's colour |
| `flashlight` | `function(wep, firstPerson) return pos, ang end` while its mounted light is on, otherwise nothing |
| `stopFlashlight` | Turns off the base's own beam |
| `flashlightMethods` | Weapon methods that draw that beam. `stopFlashlight` runs in their place |

If a callback raises an error, it is reported once in the console and the weapon falls back to its standard muzzle. The files in `lua/blr/client/weapons` are working examples.

## Lenses

```lua
BLR.RegisterCookie("my_lens", "my_addon/my_lens", { warmup = 0.05 })
```

The texture is a VTF, white on black, with a black border and the clamp flags set. `warmup` is how many seconds the bulb takes to light. Players who don't have your addon see the LED lens instead.

To list a folder of flashlight textures on the Flashlight page without making each one a lens:

```lua
BLR.RegisterFlashlightTextures({ folder = "effects/my_pack" })
BLR.RegisterFlashlightTextures({ folder = "effects", pattern = "my_beam" })
```

Subfolders are included. `pattern` is a Lua pattern that file names have to match. Textures your addon adds to `list.Get("FlashlightTextures")` or `list.Get("LampTextures")` are found without this.

## Keys

```lua
BLR.RegisterAction({
    id = "my_action",
    title = "Do my thing",
    key = "F8",
    run = function() print("pressed") end,
})
```

This adds a key picker to the Preferences page. `run` is called once per press, and not while the player is typing. `key` is the default and can be left out. Leave out `title` to use the phrase `blr.setting.key.<id>`.

## Supporting another addon

Most addons need nothing. The flashlight uses the game's own on and off state, so addons that read `ply:FlashlightIsOn()`, call `ply:Flashlight(false)` or use the `PlayerSwitchFlashlight` hook work as they are.

For anything the rest of this page doesn't cover:

```lua
BLR.RegisterCompat({
    id = "my_addon",
    name = "My addon",
    detect = function() return MyAddon ~= nil end,
    install = function(compat)
        hook.Add("MyAddon_Fired", "BLR", function(shooter)
            if compat.enabled.value then BLR.ReportShot(shooter) end
        end)
    end,
})
```

`detect` and `install` run once every addon has loaded, and `install` only if `detect` returned `true`. The addon gets a switch on the Compatibility page, which you read with `compat.enabled.value`.

`BLR.ReportShot(shooter)` makes a muzzle flash for a player, NPC or machine. Use it on the server if your addon replaces bullets, so that the game never sees them. A shooter makes at most one flash per tick, so you can call it for every pellet.

`lua/blr/compat/projectilemod.lua` is a working example.

## Lights and beams

These share the player's performance limits with the rest of the addon.

```lua
local light = BLR.Lights.Create({ pos = pos, size = 200, intensity = 2, r = 255, g = 120, b = 60 })
light.pos = newPos
light.on = false
light:Remove()

local beam = BLR.Projectors.Create({
    on = true, pos = pos, ang = ang, fov = 40, far = 600, brightness = 2,
    texture = "effects/flashlight001", shadows = true,
    update = function(self, dt) self.pos = lamp:GetPos() end,
})
beam:Remove()
```

You can change the fields at any time. Remove lights and beams when you are done with them.

## Settings

```lua
local option = BLR.Settings.Add({
    id = "world.my_option", page = "world", section = "other",
    default = true, label = "My option",
})

if option.value then ... end
```

`option.value` is always the value in effect, including anything the server forces. The type comes from `default`: a boolean, number (with `min`, `max` and `decimals`), `Color`, or string. Add `choices` for a list, or `type = "key"` for a key picker. Set `personal = true` for things that belong to the player, such as keys. Servers can't force those, and they are left out of profiles and share codes.

`BLR.Settings.Get(id)`, `Set(id, value)` and `OnChange(option, name, fn)` also work.

## Hooks

All of these run on the client except `BLR_PlayerReady`.

| Hook | Notes |
|---|---|
| `BLR_Register(BLR)` | Shared. Register things here |
| `BLR_Loaded(BLR)` | Shared. Everything is registered |
| `BLR_PreMuzzleFlash(info)` | Return `false` to stop it. `info` has `weapon`, `owner`, `source`, `suppressed`, and `color`, `intensity`, `size` and `duration`, which you can change |
| `BLR_PostMuzzleFlash(info)` | Adds `pos`, `ang` and `firstPerson` |
| `BLR_PreExplosion(pos, options)` | Return `false` to stop it |
| `BLR_PreImpact(pos, surface)` | Return `false` to stop it |
| `BLR_FlashlightShouldDraw(ply)` | Return `false` to hide a player's beam |
| `BLR_FlashlightChanged(ply, on)` | A player's beam went on or off |
| `BLR_SettingChanged(id, new, old)` | Client and server |
| `BLR_PolicyChanged()` | Client and server. Forced settings changed |
| `BLR_ServerLink(present)` | Whether the server runs the addon |
| `BLR_PlayerReady(ply)` | Server only. A player's copy has finished loading |

```lua
hook.Add("BLR_PreMuzzleFlash", "MyAddon", function(info)
    if info.weapon:GetClass() == "my_laser" then info.color = Color(255, 40, 40) end
end)
```
