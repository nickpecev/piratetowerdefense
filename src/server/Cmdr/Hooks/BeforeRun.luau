--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AdminConfig = require(ReplicatedStorage.Shared.Modules.AdminConfig)

return function(registry)
	registry:RegisterHook("BeforeRun", function(context): string?
		if not AdminConfig.isAuthorized(context.Executor) then
			return "You don't have permission to run this command."
		end
		return nil
	end)
end
