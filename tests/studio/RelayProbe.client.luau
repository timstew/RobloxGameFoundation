--!strict
-- Only included by the Studio test build. Exercise the production remote.
if not game:GetService("RunService"):IsStudio() then
	return
end
local storage = game:GetService("ReplicatedStorage")
local target = 2 * require(storage.Foundation.Config).pulsesPerPlayer
local probe = storage:WaitForChild("RelayReport") :: RemoteEvent
local remote = storage:WaitForChild("Foundation"):WaitForChild("Pulse") :: RemoteEvent
local player = game:GetService("Players").LocalPlayer
player:WaitForChild("PlayerGui"):WaitForChild("PulseRelay")
local confirmed = 0
remote.OnClientEvent:Connect(function(result: string)
	if result == "OK" then
		confirmed += 1
	end
end)
local function number(key: string): number
	local v = remote:GetAttribute(key)
	return if typeof(v) == "number" then v else 0
end
while number("Players") ~= 2 or remote:GetAttribute("Phase") ~= "Active" or number("Target") ~= target do
	task.wait(0.1)
end
local id = number("RoundId")
while number("RoundId") == id and remote:GetAttribute("Phase") == "Active" do
	remote:FireServer("Charge", id)
	task.wait(0.5)
end
if remote:GetAttribute("Phase") == "Won" and number("Score") == target and confirmed > 0 then
	probe:FireServer(id, confirmed)
end
