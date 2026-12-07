--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ByteNetMax = require(ReplicatedStorage.Packages.ByteNetMax)

-- Every packet in the game lives in this one namespace. Add new ones under `packets`.
return ByteNetMax.defineNamespace("Game", function()
	local playerData = ByteNetMax.struct({
		coins = ByteNetMax.float64,
		playtimeSeconds = ByteNetMax.float64,
		purchases = ByteNetMax.struct({
			gamepasses = ByteNetMax.map(ByteNetMax.string, ByteNetMax.bool),
		}),
		purchaseIds = ByteNetMax.array(ByteNetMax.string),
	})

	return {
		queries = {},
		structs = {},
		packets = {
			-- Client -> server: ask for the current state (covers the load race).
			Start = ByteNetMax.definePacket({
				value = ByteNetMax.nothing,
			}),
			-- Server -> client: full player data snapshot.
			SetState = ByteNetMax.definePacket({
				value = playerData,
			}),
			-- Server -> client: one UpdateState action to replay locally.
			UpdateState = ByteNetMax.definePacket({
				value = ByteNetMax.struct({
					action = ByteNetMax.string,
					stat = ByteNetMax.string,
					amount = ByteNetMax.optional(ByteNetMax.float64),
					value = ByteNetMax.optional(ByteNetMax.float64),
				}),
			}),
		},
	}
end)
