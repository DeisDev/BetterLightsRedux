# Running a server

Install the addon on the server like any other. Players who join receive its Lua. If they don't have the addon themselves, they also need its materials, sounds and text, so add it to your Workshop collection or FastDL.

## Forcing settings

1. Open the settings window and tick "Set for everyone" under the list of pages.
2. Change a setting on any page. It now applies to everyone.
3. Click the lock beside it to let players choose again.

The Server page lists everything you force. "Force my settings" sends your current look to everyone. Performance limits, map shadows and messages always stay with the player.

Players see a lock beside forced settings. Their own values come back when you stop forcing or they leave.

Forced settings are saved in `garrysmod/data/betterlights_redux/server_policy.json` on the server.

## Who can change them

- The host of a listen server
- Superadmins
- Admins, if you set `blr_admins_can_manage 1`
- Anyone your admin mod gives the `betterlights_redux.manage` privilege, if the mod supports [CAMI](https://github.com/glua/CAMI)

The server checks permission and limits for every change. It also logs who made it.
