# Troubleshooting

**Nothing lights up on a server.**
The server probably doesn't run the addon and has `sv_allowcslua 0`. See [Installation](Installation).

**Every light is too bright or drawn twice.**
Turn off the original Better Lights and any other addon that adds muzzle flash or explosion light.

**A weapon doesn't flash, or flashes in the wrong place.**
Type `developer 1` in the console to show the Developer page in the settings window. Fire, then open its Shots tab. If the shot is listed, the light was drawn at the muzzle the weapon reports. If it isn't, check "Never flash" on the Muzzle flashes page. Include the weapon's class and its addon when you report it.

**A tool or melee weapon flashes.**
Add its class to "Never flash". To find the class, type `developer 1` in the console, open the Developer page and point at the weapon on its Inspect tab.

**Lights blink out when a lot is going on.**
The light limit has been reached. Raise "Lasting lights" or "Flashes at once" on the Performance page. Other addons use the same 32 lights.

**Map shadows are on, but only some lights cast them.**
Raise "Beams at once" and "Beams with shadows" on the Performance page. Lights the map can switch on and off never take part.

**The flashlight shows stripes on walls.**
Raise "Shadow bias" a little.

**My own weapon blocks the beam.**
Raise "Start distance", or hold the light at the shoulder.

**The change I made did nothing.**
A lock beside the setting means the server decides it.
