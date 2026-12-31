# Settings

Open the window by holding C and clicking the icon, or with `blr_menu`. A few basic switches are also in the spawn menu under Utilities > User.

| Command | What it does |
|---|---|
| `blr_menu` | Opens or closes the window |
| `blr_menu flashlight` | Opens a page. Press Tab in the console to see the others |
| `blr_toggle` | Turns all lights on or off |

The search box looks through every setting on every page. An arrow appears beside anything you have changed; click it to go back to the default. "Reset page" does the same for a whole page.

On the Explosions & impacts and World lights pages, the small arrow beside a light opens the rest of its options. The eye button there, and "Try it" on the Muzzle flashes page, set off a flash so you can see a change straight away.

## Keys and window

Under Keys on the Preferences page you can pick keys for opening the window, turning all lights on or off, and changing the flashlight lens. Click a key, then press the one you want. Right-click to clear it.

"Window opacity" on the same page makes the window see-through, so you can watch a change as you make it.

## Presets and profiles

The Home page has three presets: Balanced, Performance and Cinematic. A preset replaces your current settings, so save a profile first if you want them back.

The Profiles page saves your settings under a name. It also turns them into a share code that starts with `BLR1-`. Anyone can paste that code to get the same settings. Keys and window opacity aren't included.

Profiles and codes from the original Better Lights don't work here.

## Map shadows

A map's lighting is fixed when the map is made, so players and props cast no real shadows from its lamps. The Map shadows page adds a shadowed beam to the lights around you that matter most. It is off by default because each beam costs about as much as a flashlight with shadows. The Cinematic preset turns it on.

- These beams share "Beams at once" and "Beams with shadows" on the Performance page with flashlights. A map light that can't get a shadow isn't drawn.
- Lights that shine all around aim at whatever moves near them, because a beam can only point one way.
- "Choose" lets you turn off single lights that look wrong. Look at a light bulb and press primary attack, then secondary attack when you're done.
- The brightness and the lights you turn off are remembered for each map, in `garrysmod/data/betterlights_redux/maplights.json`.
- Lights that the map can switch on and off are left out, because the game doesn't tell players which ones are on.
- For sharper shadows, start the game with a higher `r_flashlightdepthres`, such as `2048`.

## News

The What's new page downloads the news and changelog from GitHub when you open it, and keeps the last copy for when you're offline. The game also checks for news once a day. You can turn that off with "Check for news once a day" on the Preferences page.

## Console variables

Each setting is also a console variable. Its name is `blr_`, then the setting's id with underscores in place of dots, so `flashlight.fov` is `blr_flashlight_fov`. Colours are written as `"255 176 98"`.

## Performance

The game can only show 32 dynamic lights at once, shared by every addon. Better Lights Redux ranks lights by how bright they look from where you stand and shows the ones that matter most.

If your frame rate drops, change these first:

1. Lower "Beams with shadows". Shadowed beams cost the most.
2. Turn off "Shadows from my own shots" on the Muzzle flashes page.
3. Lower "Lasting lights".

Turning off Map shadows also helps a lot, if you have them on.

Servers can't force the settings on the Performance and Map shadows pages.
