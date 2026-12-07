local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
-- ByteNetMax must initialize the same namespace module on the client.
require(Shared:WaitForChild("Networking"))

-- Restyles every ProximityPrompt. Tweak ExpressivePrompts.Config.* here before Init.
local Packages = ReplicatedStorage:WaitForChild("Packages")
local ExpressivePrompts = require(Packages:WaitForChild("ExpressivePrompts"))
ExpressivePrompts.Init()

local ModuleLoader = require(Shared:WaitForChild("ModuleLoader"))
ModuleLoader()
