--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Janitor = require(ReplicatedStorage.Packages.Janitor)
local Network = require(ReplicatedStorage.Shared.Networking)

local PlayerDataTemplate = require(ReplicatedStorage.Shared.Modules.PlayerData)
local UpdateState = require(ReplicatedStorage.Shared.Functions.UpdateState)

export type PlayerData = PlayerDataTemplate.PlayerData
export type StateAction = UpdateState.StateAction

local Shared = {}

local ServiceJanitor = Janitor.new()
local State: PlayerData? = nil

local ClientAccess = {}

-- Fired with no payload whenever state is set or updated; read via Shared.GetState().
Shared.StateChanged = ServiceJanitor:Add(Instance.new("BindableEvent"), "Destroy")

function ClientAccess.SetState(state: PlayerData)
	State = state
	Shared.StateChanged:Fire()
end

function ClientAccess.UpdateState(action: StateAction)
	if not State then
		return
	end

	UpdateState(State, action)
	Shared.StateChanged:Fire()
end

function Shared.GetState(): PlayerData?
	return State
end

function Shared.OnStart()
	ServiceJanitor:Add(Network.packets.SetState.listen(ClientAccess.SetState), true)
	ServiceJanitor:Add(Network.packets.UpdateState.listen(ClientAccess.UpdateState), true)

	-- The server pushes SetState when the profile loads, which can happen before this
	-- controller exists — request the current state to cover that race.
	Network.packets.Start.send(nil)
end

return Shared
