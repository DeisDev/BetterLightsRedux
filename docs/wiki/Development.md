# Code layout

`lua/autorun/betterlights_redux.lua` lists every file in load order.

| Folder in `lua/blr` | Contents |
|---|---|
| `core` | Settings, permissions, server policy and the light registry |
| `settings` | The options on each page |
| `lights` | One entry per glow and flash |
| `compat` | One file per addon that needs special support |
| `client/render` | The pools that share out engine lights and beams |
| `client/detect` | Finds shots, explosions, impacts and launches |
| `client/weapons` | One adapter per weapon base |
| `client/flashlight` | The flashlight and other beams |
| `client/maplights` | Reads the map's lights and gives them shadows |
| `client/ui` | The settings window |
| `server` | Forced settings, shared looks, and facts only the server knows |

To add a light, add an entry to a file in `lights` and its name to the `.properties` file. Its settings, search entry, console variables and server control are created for you.

## How shots are detected

A shot can be reported in three ways. The most precise one a weapon has shown is used, so each shot makes one flash.

1. The weapon base plays its muzzle effect.
2. The engine's `m_nMuzzleFlashParity` counter changes on the weapon. It changes once per shot, and not for melee weapons or fists.
3. Bullets leave the weapon. The server reports these for other players and NPCs.

Two engine details matter when changing the renderer:

- `dlight.brightness` loses its fraction, so fading it directly shows steps. `Lights.Submit` picks a whole number and puts the rest in the colour.
- Always call `DynamicLight` and `ProjectedTexture` as globals, never through a local copy. GShader Library replaces them.

## Changelog

Add changes to `CHANGELOG.md`. The What's new page downloads it from the `main` branch on GitHub, so it isn't part of the Workshop upload. Changes under Unreleased aren't shown in the game.

## News

Posts in `NEWS.md` appear above the changelog on the same page. They don't need a new version. Put the newest first:

```markdown
## 2026-01-31 - Title of the post

A paragraph. A [link](https://example.com) becomes a button below the post.

- A list item
```

Players who haven't seen the newest post get one chat message. The page shows the five newest posts. Changing the date or title of the newest post announces it again.

GitHub can take about five minutes to show a change. Both files have to start with a `# ` heading and stay under 256 KB, or the game ignores them.
