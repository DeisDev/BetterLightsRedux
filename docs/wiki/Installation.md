# Installation

1. Turn off the original Better Lights if you have it. With both running, every light is drawn twice.
2. Put the addon folder in `garrysmod/addons`. Use a lowercase folder name.
3. Restart the game.

Hold C and click the Better Lights Redux icon to check that it loaded.

## Joining servers

| The server | What you get |
|---|---|
| Runs the addon | Everything |
| Doesn't run it, `sv_allowcslua 1` | Every light, but none of the server extras below |
| Doesn't run it, `sv_allowcslua 0` | Nothing. The game won't load your own Lua there, and an addon can't change that |

The server extras are:

- Other players see the lens, colour, width and brightness you chose.
- Your flashlight uses the custom switch sounds.
- Forced settings.
- Flashes from some weapons that only the server can see firing, such as a pulse rifle held by an NPC.
- Whether a turret, manhack or mine was hacked before it came into view, and glowing eyes that carry over to corpses reliably.

Options that need the server are greyed out with the reason when it doesn't have the addon. You also get one chat message when you join.
