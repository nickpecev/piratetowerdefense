--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerData = require(ReplicatedStorage.Shared.Modules.PlayerData)

export type PlayerData = PlayerData.PlayerData
export type NumberStat = "coins" | "playtimeSeconds"

export type UpdateNumberStat = {
	action: "UpdateNumberStat",
	stat: NumberStat,
	amount: number,
}

export type SetNumberStat = {
	action: "SetNumberStat",
	stat: NumberStat,
	value: number,
}

export type StateAction = UpdateNumberStat | SetNumberStat

local NUMBER_STATS: { [string]: boolean } = {
	coins = true,
	playtimeSeconds = true,
}

local function setNumberStat(playerData: PlayerData, stat: string, value: number)
	if not NUMBER_STATS[stat] then
		warn(`Unknown player data stat: {stat}`)
		return
	end

	playerData[stat] = value
end

local function updateNumberStat(playerData: PlayerData, stat: string, amount: number)
	setNumberStat(playerData, stat, (playerData[stat] or 0) + amount)
end

return function(playerData: PlayerData, action: StateAction)
	if action.action == "UpdateNumberStat" then
		updateNumberStat(playerData, action.stat, action.amount)
	elseif action.action == "SetNumberStat" then
		setNumberStat(playerData, action.stat, action.value)
	end
end
