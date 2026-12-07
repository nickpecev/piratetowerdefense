--!strict
local RunService = game:GetService("RunService")

local Shared = {}

-- Extra UserIds allowed to use Cmdr outside Studio (place owner is always allowed).
Shared.ALLOWED_USER_IDS = {
	-- e.g. 123456789,
} :: { number }

function Shared.isAuthorized(player: Player): boolean
	if RunService:IsStudio() then
		return true
	end

	for _, userId in Shared.ALLOWED_USER_IDS do
		if player.UserId == userId then
			return true
		end
	end

	if game.CreatorType == Enum.CreatorType.User then
		return player.UserId == game.CreatorId
	end

	-- Group-owned place: only the group owner rank.
	local ok, rank = pcall(player.GetRankInGroup, player, game.CreatorId)
	return ok and rank >= 255
end

return Shared
