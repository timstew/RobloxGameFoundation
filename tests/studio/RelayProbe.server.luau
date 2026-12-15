--!strict
if not game:GetService("RunService"):IsStudio() then
	return
end
local service = game:GetService("StudioTestService")
local storage = game:GetService("ReplicatedStorage")
local target = 2 * require(storage.Foundation.Config).pulsesPerPlayer
local report = Instance.new("RemoteEvent")
report.Name = "RelayReport"
local seen: { [Player]: boolean } = {}
local clients = 0
local finished = false
local function finish(passed: boolean)
	if finished then
		return
	end
	finished = true
	local result = game:GetService("HttpService"):JSONEncode({ passed = passed, clients = clients })
	print("Relay test", result)
	service:EndTest(result)
end
report.OnServerEvent:Connect(function(player: Player, id: number, accepted: number)
	local remote = storage.Foundation:FindFirstChild("Pulse")
	if not remote or not remote:IsA("RemoteEvent") then
		return
	end
	if seen[player] or remote:GetAttribute("RoundId") ~= id or accepted <= 0 then
		return
	end
	if remote:GetAttribute("Score") ~= target or remote:GetAttribute("Phase") ~= "Won" then
		return
	end
	seen[player] = true
	clients += 1
	if clients == 2 then
		finish(true)
	end
end)
report.Parent = storage
task.delay(60, function()
	finish(false)
end)
