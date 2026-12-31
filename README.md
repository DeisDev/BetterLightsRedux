# Better Lights Redux

> [!WARNING]
> **Not released yet.** This addon is still in development. Things may change or break before 1.0.0.

Better Lights Redux adds light to the things in Garry's Mod that should give it off: gunfire, explosions, fire, Combine machines, energy weapons and more. It also replaces the flashlight.

It is a rewrite of [Better Lights](https://steamcommunity.com/sharedfiles/filedetails/?id=3597784225). Turn the original off before using this one, or every light is drawn twice.

## What it does

- Muzzle flashes come from the real muzzle, for players, NPCs and turrets. Melee weapons and fists never flash.
- The flashlight has seven lenses, custom textures, shadows, bounced light, sway and glare. Its spot shrinks and brightens as you walk up to a wall.
- Explosions, bullet impacts, rocket launches and energy blasts light up their surroundings.
- Combine soldiers, mines, turrets, manhacks, creatures, projectiles and pickups glow. Machines show their real state, so a hacked mine changes colour.
- Scanner and helicopter searchlights light what they point at.
- Map shadows: the map's own lights can cast real-time shadows from players, NPCs and props. Off unless you turn it on or pick the Cinematic preset.
- TFA, ArcCW, ARC9, Customizable Weaponry 2, Tactical RP, M9K, Modern Warfare Base, Sandstorm SWEP Base, FA:S 2.0, Draconic Base, VJ Base and JMod guns are supported.
- Every option is in one searchable window, with key binds, presets, profiles and share codes.
- Admins can force settings for everyone on a server.

## Install

Put this folder in `garrysmod/addons` with a lowercase name such as `betterlights_redux`, then restart the game.

To change settings, hold C and click the Better Lights Redux icon, or type `blr_menu` in the console.

## Multiplayer

Almost everything runs on your own computer. A server without the addon has to allow client Lua (`sv_allowcslua 1`) for it to load at all. Servers that run the addon send it to everyone, and also get shared flashlight looks, custom switch sounds and forced settings.

## Documentation

- [Installation](docs/wiki/Installation.md)
- [Settings](docs/wiki/Settings.md)
- [Flashlight](docs/wiki/Flashlight.md)
- [Weapon addons](docs/wiki/Weapon-addons.md)
- [Running a server](docs/wiki/Servers.md)
- [Troubleshooting](docs/wiki/Troubleshooting.md)
- [API for other addons](docs/wiki/API.md)
- [Translating](docs/wiki/Translating.md)
- [Code layout](docs/wiki/Development.md)
- [Changelog](CHANGELOG.md)

## License

Better Lights Redux is free software under the [GNU General Public License](LICENSE), version 3 or any later version.

Map shadows are based on the idea of [DLaS - Dynamic Lights and Shadows](https://steamcommunity.com/sharedfiles/filedetails/?id=3843858320) by Vuthakral. None of its code or files are used.

The interface uses the Silk icons by Mark James that come with Garry's Mod. CAMI keeps its own license, at the top of `lua/blr/vendor/cami.lua`.
