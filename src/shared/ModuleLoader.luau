local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")

local Janitor = require(ReplicatedStorage.Packages.Janitor)
local Promise = require(ReplicatedStorage.Packages.Promise)

local IsServer = RunService:IsServer()
local RootDirectory = if IsServer
	then ServerScriptService.Server
	else Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Client")
local ModuleDirectory = if IsServer then RootDirectory.Services else RootDirectory:WaitForChild("Controllers")
local LoaderJanitor = Janitor.new()

local StartedModules: { [ModuleScript]: boolean } = {}

local function RequireModule(module: ModuleScript)
	if not module:IsA("ModuleScript") then
		return
	end

	-- Guards against running OnStart twice for the same instance (e.g. DescendantAdded
	-- refiring for a module already caught by the initial GetDescendants() pass), which
	-- would otherwise register duplicate listeners (double-firing sounds, etc.).
	if StartedModules[module] then
		return
	end
	StartedModules[module] = true

	local import = require(module)

	local onStart = import.OnStart
	if onStart then
		-- MIGRATED: task.spawn async startup -> Promise.try chain
		Promise.try(onStart):catch(warn)
	end
end

return function()
	for _, descendant: ModuleScript in ModuleDirectory:GetDescendants() do
		RequireModule(descendant)
	end

	if not IsServer then
		-- MIGRATED: raw RBXScriptConnection lifecycle -> Janitor-managed connection
		LoaderJanitor:Add(
			ModuleDirectory.DescendantAdded:Connect(function(descendant: ModuleScript)
				RequireModule(descendant)
			end),
			"Disconnect"
		)
	end
end
