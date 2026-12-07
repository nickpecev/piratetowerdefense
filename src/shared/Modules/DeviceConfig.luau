--!strict
-- One device classification shared by every client system.
-- PreferredInput remains reliable in Studio's device emulator, where KeyboardEnabled
-- can become true even while the emulated device is touch-first.
-- Touch and gamepad players share the easier mobile layout, tuning, and collision paths.
local UserInputService = game:GetService("UserInputService")

local Shared = {}

function Shared.isMobile(): boolean
	local preferredInput = UserInputService.PreferredInput
	return preferredInput == Enum.PreferredInput.Touch or preferredInput == Enum.PreferredInput.Gamepad
end

return Shared
