--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Janitor = require(ReplicatedStorage.Packages.Janitor)
local Network = require(ReplicatedStorage.Shared.Networking)
local ProfileStore = require(ServerScriptService.ServerPackages.ProfileStore)
local Promise = require(ReplicatedStorage.Packages.Promise)

local PlayerDataTemplate = require(ReplicatedStorage.Shared.Modules.PlayerData)
local UpdateState = require(ReplicatedStorage.Shared.Functions.UpdateState)

export type PlayerData = PlayerDataTemplate.PlayerData
export type StateAction = UpdateState.StateAction
export type NumberStat = UpdateState.NumberStat

local DataStoreKey = "Production"
if RunService:IsStudio() then
	DataStoreKey = "Test"
end

local PlayerStore = ProfileStore.New(DataStoreKey, PlayerDataTemplate.DEFAULT_PLAYER_DATA)
local Profiles: { [Player]: any } = {}

local PlayerJanitors: { [Player]: any } = {}
local LoadingProfiles: { [Player]: boolean } = {}
local ServiceJanitor = Janitor.new()

-- Leaderstat writes are coalesced: UpdateState marks the player dirty and a
-- 1 Hz flush applies the latest values.
local LEADERSTAT_FLUSH_SECONDS = 1
local DirtyLeaderstats: { [Player]: boolean } = {}

-- Receipts already granted are kept on the profile so a redelivered PurchaseId is a
-- no-op. Oldest ids are dropped first; Roblox stops redelivering long before this.
local MAX_PURCHASE_IDS = 50
-- How long ProcessReceipt waits for the granting write to reach the DataStore before
-- reporting "not processed yet" so Roblox redelivers the receipt.
local PURCHASE_SAVE_TIMEOUT = 30

local Local = {}
local Shared = {}

Shared.ProfileLoaded = ServiceJanitor:Add(Instance.new("BindableEvent"), "Destroy")
Shared.ProfileRemoving = ServiceJanitor:Add(Instance.new("BindableEvent"), "Destroy")
Shared.StateUpdated = ServiceJanitor:Add(Instance.new("BindableEvent"), "Destroy")

function Shared.OnStart()
	ServiceJanitor:Add(
		Network.packets.Start.listen(function(_data, player: Player)
			local state = Shared.GetState(player)
			if state then
				Network.packets.SetState.sendTo(state, player)
			end
		end),
		true
	)

	-- Connect before the catch-up pass: a player who joins between the two would
	-- otherwise be in neither, and would never get a profile at all.
	ServiceJanitor:Add(
		Players.PlayerAdded:Connect(function(player: Player)
			Local.LoadProfile(player):catch(warn)
		end),
		"Disconnect"
	)
	ServiceJanitor:Add(Players.PlayerRemoving:Connect(Local.RemoveProfile), "Disconnect")

	for _, player in Players:GetPlayers() do
		Local.LoadProfile(player):catch(warn)
	end

	task.spawn(Local.LeaderstatFlushLoop)
end

function Local.LeaderstatFlushLoop()
	while true do
		task.wait(LEADERSTAT_FLUSH_SECONDS)

		for player in DirtyLeaderstats do
			if player.Parent == Players then
				Local.SyncLeaderstats(player)
			end
		end
		table.clear(DirtyLeaderstats)
	end
end

function Shared.GetState(player: Player): PlayerData?
	local profile = Profiles[player]
	if profile then
		return profile.Data
	end

	return nil
end

function Shared.UpdateState(player: Player, action: StateAction)
	local profile = Profiles[player]
	if not profile then
		return
	end

	UpdateState(profile.Data, action)
	Network.packets.UpdateState.sendTo(action, player)

	DirtyLeaderstats[player] = true
	Shared.StateUpdated:Fire(player, action)
end

function Local.ApplyDefaults(data, defaults)
	for key, defaultValue in pairs(defaults) do
		if data[key] == nil then
			data[key] = Local.DeepCopy(defaultValue)
		elseif type(data[key]) == "table" and type(defaultValue) == "table" then
			Local.ApplyDefaults(data[key], defaultValue)
		end
	end
end

function Local.ReconcilePlayerData(data: PlayerData)
	Local.ApplyDefaults(data, PlayerDataTemplate.DEFAULT_PLAYER_DATA)

	if type(data.purchases) ~= "table" then
		data.purchases = { gamepasses = {} }
	elseif type(data.purchases.gamepasses) ~= "table" then
		data.purchases.gamepasses = {}
	end

	if type(data.purchaseIds) ~= "table" then
		data.purchaseIds = {}
	end
end

function Local.SetLeaderstat(player: Player, name: string, value: number)
	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then
		return
	end

	local stat = leaderstats:FindFirstChild(name)
	if not stat or not stat:IsA("IntValue") then
		return
	end

	stat.Value = value
end

function Local.SyncLeaderstats(player: Player)
	local data = Shared.GetState(player)
	if not data then
		return
	end

	Local.SetLeaderstat(player, "Coins", math.floor(data.coins or 0))
end

local LEADERSTAT_NAMES = { "Coins" }

function Local.CreateLeaderstats(player: Player)
	-- Reuse an existing folder rather than parenting a second one: two "leaderstats"
	-- folders show duplicate columns and SetLeaderstat would only ever find the first.
	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then
		local created = Instance.new("Folder")
		created.Name = "leaderstats"
		created.Parent = player
		leaderstats = created
	end

	local folder = assert(leaderstats)

	for _, name in LEADERSTAT_NAMES do
		local stat = folder:FindFirstChild(name)
		if not stat or not stat:IsA("IntValue") then
			if stat then
				stat:Destroy()
			end
			local created = Instance.new("IntValue")
			created.Name = name
			created.Parent = folder
		end
	end

	Local.SyncLeaderstats(player)
end

function Local.RemoveProfile(player: Player)
	LoadingProfiles[player] = nil
	DirtyLeaderstats[player] = nil

	local profile = Profiles[player]
	if profile ~= nil then
		-- Services can checkpoint session data before EndSession performs the final save.
		Shared.ProfileRemoving:Fire(player)
		Profiles[player] = nil
		profile:EndSession()
	end

	local playerJanitor = PlayerJanitors[player]
	if playerJanitor then
		playerJanitor:Cleanup()
		PlayerJanitors[player] = nil
	end
end

function Local.LoadProfile(player: Player)
	return Promise.try(function()
		-- PlayerAdded and the OnStart catch-up pass can both reach the same player;
		-- loading twice would start a second session and duplicate leaderstats.
		if Profiles[player] or LoadingProfiles[player] then
			return
		end
		LoadingProfiles[player] = true

		local ok, profile = pcall(function()
			return PlayerStore:StartSessionAsync(`{player.UserId}`, {
				Cancel = function()
					return player.Parent ~= Players
				end,
			})
		end)
		LoadingProfiles[player] = nil

		if not ok then
			player:Kick("Profile failed to load. Rejoin please.")
			error(profile)
		end

		if profile == nil then
			player:Kick("Profile failed to load. Rejoin please.")
			return
		end

		profile:AddUserId(player.UserId)
		profile:Reconcile()
		Local.ReconcilePlayerData(profile.Data)

		local playerJanitor = PlayerJanitors[player]
		if not playerJanitor then
			playerJanitor = Janitor.new()
			PlayerJanitors[player] = playerJanitor
		end

		playerJanitor:Add(
			profile.OnSessionEnd:Connect(function()
				Profiles[player] = nil
				player:Kick("Profile session ended. Please rejoin.")
			end),
			"Disconnect",
			"ProfileSessionEnd"
		)

		local isInGame = player.Parent == Players
		if isInGame then
			Profiles[player] = profile
		else
			profile:EndSession()
		end

		Local.CreateLeaderstats(player)

		Network.packets.SetState.sendTo(profile.Data, player)
		Shared.ProfileLoaded:Fire(player)
	end)
end

function Shared.GetData(player: Player): PlayerData?
	local profile = Profiles[player]
	if not profile then
		return
	end

	return profile.Data
end

--[[
	Grants a developer product exactly once per PurchaseId and only reports success
	once that grant is confirmed written to the DataStore.

	`grant` runs at most once and must return true when the reward was applied.

	Returns:
		true  — granted and durably saved; caller should return PurchaseGranted
		false — `grant` declined (unknown/invalid product); caller decides
		nil   — could not be confirmed; caller should return NotProcessedYet so
		        Roblox redelivers the receipt instead of consuming it
]]
function Shared.ProcessPurchaseAsync(player: Player, purchaseId: string, grant: () -> boolean): boolean?
	local profile = Profiles[player]
	if not profile or not profile:IsActive() then
		return nil
	end

	local data = profile.Data
	if type(data.purchaseIds) ~= "table" then
		data.purchaseIds = {}
	end
	local purchaseIds = data.purchaseIds

	if table.find(purchaseIds, purchaseId) == nil then
		if grant() ~= true then
			return false
		end

		table.insert(purchaseIds, purchaseId)
		while #purchaseIds > MAX_PURCHASE_IDS do
			table.remove(purchaseIds, 1)
		end
	end

	-- The receipt is only safe to consume once the id is in what the DataStore holds;
	-- until then a crash would lose the reward but keep the Robux.
	local function isSaved(): boolean
		local savedData = profile.LastSavedData
		local savedIds = savedData and savedData.purchaseIds
		return type(savedIds) == "table" and table.find(savedIds, purchaseId) ~= nil
	end

	if isSaved() then
		return true
	end

	profile:Save()

	local deadline = os.clock() + PURCHASE_SAVE_TIMEOUT
	while os.clock() < deadline do
		if isSaved() then
			return true
		end
		if not profile:IsActive() then
			return nil
		end
		task.wait(0.25)
	end

	return nil
end

function Local.DeepCopy(value)
	if type(value) ~= "table" then
		return value
	end

	local copy = {}
	for key, child in pairs(value) do
		copy[key] = Local.DeepCopy(child)
	end

	return copy
end

return Shared
