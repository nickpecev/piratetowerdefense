# Roblox game template

Barebones Rojo + Wally game: ModuleLoader, ByteNetMax networking, ProfileStore player data, Cmdr admin commands, and ExpressivePrompts.

Add gameplay as new Services (server) and Controllers (client).

## Start a new game

1. On GitHub, click **Use this template**, or run:

   ```bash
   gh repo create MyGame --private --template nickpecev/roblox-game-template --clone
   ```

2. Rename the place:
   - `default.project.json` → `"name"`
   - `wally.toml` → `[package].name`
   - `src/client/Controllers/CmdrController.luau` → `Cmdr:SetPlaceName("...")`
   - `docs/GAME_DESIGN.md` → fill in the design doc
3. Install tools and packages, then sync into Studio:

   ```bash
   rokit install
   wally install
   rojo serve
   ```

   In Studio, connect the Rojo plugin to the serve session. To build a place file instead:

   ```bash
   rojo build -o "Game.rbxlx"
   ```

4. Add your UserId to `src/shared/Modules/AdminConfig.luau` if you need Cmdr outside Studio. The place owner (or group rank 255) is already allowed. Press **F2** to open Cmdr. `setstat` can set `coins` and `playtimeSeconds`.

## Conventions

**Auto-start.** `ModuleLoader` requires every ModuleScript under `src/server/Services` (server) and `src/client/Controllers` (client). If the export has `OnStart`, it runs. Drop a new module in those folders; no registry to update.

```lua
local Shared = {}

function Shared.OnStart()
	-- runs automatically
end

return Shared
```

**Networking.** Packets live in `src/shared/Networking/init.luau` as one ByteNetMax namespace. Both `init.server` and `init.client` require that module so the schema exists on each side.

```lua
-- shared: add a packet in Networking/init.luau
Buy = ByteNetMax.definePacket({
	value = ByteNetMax.struct({
		itemId = ByteNetMax.string,
	}),
}),

-- server
local Network = require(ReplicatedStorage.Shared.Networking)
Network.packets.Buy.listen(function(data, player)
	-- validate on the server; schemas are not a security boundary
end)
Network.packets.Refresh.sendTo(catalog, player)

-- client
Network.packets.Buy.send({ itemId = "sword" })
```

**Player data.** The schema lives in `src/shared/Modules/PlayerData.luau`. Mutations go through `src/shared/Functions/UpdateState.luau` so server and client stay in sync.

- Server: `PlayerDataService.GetState(player)` / `PlayerDataService.UpdateState(player, action)`
- Client: `PlayerDataController.GetState()` / `PlayerDataController.StateChanged`
- Receipts: `PlayerDataService.ProcessPurchaseAsync` for developer-product de-dupe

To add a field: add it to the schema, add a reducer action in `UpdateState`, and add it to the `playerData` struct (and the `UpdateState` packet if the action carries new fields) in `Networking`. A field missing from the ByteNetMax struct won't reach the client.

**Proximity prompts.** `init.client` calls `ExpressivePrompts.Init()`, which restyles every ProximityPrompt. Set `ExpressivePrompts.Config.*` values before `Init` to change fonts and colors.

**Cmdr.** The server registers commands from `src/server/Cmdr/`. Auth is `AdminConfig.isAuthorized`. Studio is always allowed.

**Editor rules.** `.cursor/rules/` holds the coding and anti-exploit standards. `design-reference` points the editor at `docs/GAME_DESIGN.md`.

## Layout

```
src/
  client/          init + Controllers (auto-started)
  server/          init + Services (auto-started) + Cmdr
  shared/          ModuleLoader, Networking, PlayerData, UpdateState
docs/              GAME_DESIGN.md
```

Wally packages: ByteNetMax, Cmdr, Promise, Janitor, ExpressivePrompts, ProfileStore.
