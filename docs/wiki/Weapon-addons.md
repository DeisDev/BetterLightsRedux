# Weapon addons

The game's own weapons, and most scripted weapons that use the standard muzzle flash, work without any special support. These weapon bases have their own way of firing, so each has an adapter:

| Base | Suppressors dim the flash | Mounted flashlight |
|---|---|---|
| TFA | Yes | Yes |
| ArcCW, including JMod guns | Yes | Yes |
| ARC9 | Yes | Yes |
| Customizable Weaponry 2 | Yes | No |
| Tactical RP | Yes | Yes |
| M9K | Yes | No |
| Modern Warfare Base | Yes | Yes |
| Sandstorm SWEP Base | Yes | Yes |
| FA:S 2.0 | Yes | No |
| Draconic Base | No | No |
| VJ Base | No | No |

The Compatibility page shows the bases you have installed and lets you turn each one off.

If a weapon addon draws its own light for a shot, that light is replaced so you don't get two. Turn off "Replace weapon addons' own light" to keep it. A colour the weapon chose is used unless you turn off "Use the weapon's own colour".

Flash hiders do what their weapon base makes them do. They dim the flash in ArcCW and Modern Warfare Base, and remove it in Sandstorm SWEP Base. Guns and attachments that switch the muzzle flash off stay dark here too.

On a server without this addon, other players' M9K suppressors don't dim their flash, because M9K doesn't report them.

GShader Library works alongside this addon. So does ProjectileMod+, if the server runs Better Lights Redux too.

To support another base, see [the API](API#weapon-bases).
