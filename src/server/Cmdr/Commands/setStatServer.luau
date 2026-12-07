--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local PlayerDataService = require(ServerScriptService.Server.Services.PlayerDataService)
local UpdateState = require(ReplicatedStorage.Shared.Functions.UpdateState)

return function(_context, players: { Player }, stat: UpdateState.NumberStat, value: number)
	local updated = 0

	for _, player in players do
		local data = PlayerDataService.GetState(player)
		if not data then
			continue
		end

		PlayerDataService.UpdateState(player, {
			action = "SetNumberStat",
			stat = stat,
			value = math.max(0, value),
		})

		updated += 1
	end

	if updated == 0 then
		return "No players had loaded data."
	end

	return `Set {stat} to {value} for {updated} player(s).`
end
