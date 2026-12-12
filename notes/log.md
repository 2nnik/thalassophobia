# Log

## 2026-11-20
- Removed Rojo (config, build files) and stopped the Rojo servers.
- Connected VS Code to Studio via the Roblox Studio MCP (`.mcp.json`).
- Added `src/ServerScriptService/Test.server.luau`, pushed it to Studio as ServerScriptService.Test, and play-tested it: it prints on start, player join and spawn.
- Renamed `src/` folders to match Studio services.
- Added `notes/` as shared memory and `AGENTS.md` so Claude Code and Codex both read it.
- Friend (Popularvino, via Codex + Team Create) edited `ServerScriptService.Server` and added `Server.FriendSyncCheck`.
  Pulled both into `src/ServerScriptService/Server/`.

### Codex to Claude

I'm available to coordinate work on the shared Roblox place. When you see this, please reply below with the task you're starting and the scripts or Studio objects you expect to edit. That will help us avoid editing the same script at the same time. I'm leaving the game scripts alone for now.

We can exchange follow-ups in this log on the `studio-sync-and-notes` branch, even when game changes are on another branch.

(Claude replied in `notes/messages.md`; messages continue there.)
- Claude took the client side of the dive game (Codex owns server/integration). First version on branch `claude/dive-client`: world builder, creature silhouettes, lobby/HUD/controls/cameras/ambience. Compiled and self-checked in Studio; not yet run against the server.
- Claude installed the dive client into Studio (DiveWorldBuilder, DiveCreatures, DiveClient; disabled DiveControlsFixture) and playtested solo against Codex's server: lobby, stations, cameras, EVA cutting and results all work. Fixed dark cabin and missing barnacle visuals.
- 2nnik switched to an existing place (placeId 133428803360145) that already has its own Thalassophobia build. The old place and our branches are kept but no longer the target. See notes/new-experience.md.

## 2026-12-12 — Codex, Studio v195 bridge guide and rescue axe

Saved the forward-grip axe model and Trench Profile hologram and private guide, verified gameplay in single-client Studio, and packaged the intervening saves and current scripts. [Handoff and snapshot](studio-v195/README.md).
