--!strict
-- The client sends an action and the round it saw. Only the server awards progress.
local Net = { name = "Pulse", action = "Charge" }

function Net.valid(action: unknown, roundId: unknown): boolean
	return action == Net.action
		and typeof(roundId) == "number"
		and roundId > 0
		and roundId <= 2147483647
		and roundId % 1 == 0
end

return table.freeze(Net)
