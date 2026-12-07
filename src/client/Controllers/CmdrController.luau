--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AdminConfig = require(ReplicatedStorage.Shared.Modules.AdminConfig)

local Shared = {}

function Shared.OnStart()
	local Cmdr = require(ReplicatedStorage:WaitForChild("CmdrClient"))

	Cmdr:SetActivationKeys({ Enum.KeyCode.F2 })
	Cmdr:SetPlaceName("Game")
	Cmdr:SetEnabled(AdminConfig.isAuthorized(Players.LocalPlayer))
end

return Shared
