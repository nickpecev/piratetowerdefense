--!strict

local Shared = {}

export type Purchases = {
	gamepasses: { [string]: boolean },
}

export type PlayerData = {
	coins: number,
	playtimeSeconds: number,
	purchases: Purchases,
	-- Developer product receipts already granted, newest last. Server-only
	-- bookkeeping for ProcessReceipt de-duplication; capped by PlayerDataService.
	purchaseIds: { string },
}

Shared.DEFAULT_PLAYER_DATA = {
	coins = 0,
	playtimeSeconds = 0,
	purchases = {
		gamepasses = {},
	},
	purchaseIds = {},
} :: PlayerData

return Shared
