--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Foundation
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Round = require(script.Round)
local Limit = require(script.RateLimit)

-- This example is entirely UI driven. Remove this line for avatar-based games.
Players.CharacterAutoLoads = false
local state = Round.new(Config)
local buckets: { [Player]: Limit.Bucket } = {}
local count = 0
local remote = Instance.new("RemoteEvent")
remote.Name = Net.name

local function publish()
	-- Replicated attributes give late joiners a snapshot without a ready handshake.
	remote:SetAttribute("Target", state.target)
	remote:SetAttribute("Score", state.score)
	remote:SetAttribute("Players", count)
	remote:SetAttribute("EndsAt", state.endsAt)
	remote:SetAttribute("Phase", state.phase)
	remote:SetAttribute("RoundId", state.id)
end

local function join(player: Player)
	if buckets[player] or player.Parent ~= Players then
		return
	end
	buckets[player] = Limit.new(os.clock(), Config.requestBurst, Config.requestsPerSecond)
	count += 1
	Round.advance(state, workspace:GetServerTimeNow(), count)
	publish()
end

Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(function(player)
	if not buckets[player] then
		return
	end
	buckets[player] = nil
	count -= 1
	Round.advance(state, workspace:GetServerTimeNow(), count)
	publish()
end)
for _, player in Players:GetPlayers() do
	join(player)
end

remote.OnServerEvent:Connect(function(player: Player, action: unknown, id: unknown)
	local bucket = buckets[player]
	if not bucket or not Limit.allow(bucket, os.clock()) then
		return
	end
	if not Net.valid(action, id) then
		return
	end
	local now = workspace:GetServerTimeNow()
	local changed = Round.advance(state, now, count)
	local result = Round.charge(state, player.UserId, id :: number, now)
	if changed or result == "OK" then
		publish()
	end
	remote:FireClient(player, result, state.id)
end)
publish()
remote.Parent = Shared
while true do
	task.wait(0.1)
	if Round.advance(state, workspace:GetServerTimeNow(), count) then
		publish()
	end
end
