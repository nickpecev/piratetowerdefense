local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- ByteNetMax must initialize the shared namespace on the server before clients join.
require(ReplicatedStorage.Shared.Networking)

local ModuleLoader = require(ReplicatedStorage.Shared.ModuleLoader)
ModuleLoader()
