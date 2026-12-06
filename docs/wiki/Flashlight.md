# Flashlight

The new flashlight uses your normal flashlight key. If a game mode takes your flashlight away, this one goes too.

## How the light behaves

The beam is a cone that starts at your weapon, so its spot shrinks as you get closer to a wall. With Realistic falloff it also dims with the square of the distance, which is why a near wall is much brighter than a far one. Very close up the brightness stops rising, to keep walls from turning plain white. Soft falloff reaches further and dims more evenly.

"Bounced light" adds a weak glow where the beam lands, tinted by the surface.

## Lenses

| Lens | Look |
|---|---|
| LED | Even and white with a soft edge |
| Tactical | Tight, bright centre |
| Bulb | Uneven rings and a slow warm-up |
| Halogen | Bright centre with faint rings |
| Flood | Wide and flat |
| Worn | Scratched and dirty |
| Clean | A plain circle |
| Custom | Any texture you choose |

### Custom textures

Type a texture's path under "Custom texture", without `materials/` or the file ending, such as `effects/flashlight001`. Below it is a list of flashlight textures found in your game and addons, including Flashlights with Lightspill. Click one to use it.

Other players see your texture if they have it too. Otherwise they see the LED lens.

## Where it is held

"Weapon" puts the light at the barrel, and it swings with reload and inspect animations. Weapons without a barrel use the shoulder. You can also always hold it at the shoulder or head. If one weapon looks wrong, add its class to "Always use the shoulder for".

First person has its own position settings. Third person has separate ones, which are also used for the other players you see.

If the light is on your weapon and you push the barrel into a wall, the light moves back so that it stays outside the wall.

## Weapon-mounted lights

With TFA, ArcCW, ARC9, Tactical RP, Modern Warfare Base and Sandstorm SWEP Base, switching on a light attached to the weapon uses this flashlight's beam in place of the weapon addon's own. You can turn that off for each base on the Compatibility page.

## Battery addons

Addons that drain or switch off the normal flashlight work with this one. Simple Flashlight Battery System has been tested.
