--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Cmdr = require(ReplicatedStorage.Packages.Cmdr)

local Shared = {}

function Shared.OnStart()
	local cmdrRoot = ServerScriptService.Server:WaitForChild("Cmdr")

	Cmdr:RegisterDefaultCommands()
	Cmdr:RegisterTypesIn(cmdrRoot:WaitForChild("Types"))
	Cmdr:RegisterCommandsIn(cmdrRoot:WaitForChild("Commands"))
	Cmdr:RegisterHooksIn(cmdrRoot:WaitForChild("Hooks"))
end

return Shared
