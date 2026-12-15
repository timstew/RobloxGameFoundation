--!strict
-- Pure state machine. The service owns membership, clocks and replication.
type Rules = {
	read roundSeconds: number,
	read resultsSeconds: number,
	read pulseCooldown: number,
	read pulsesPerPlayer: number,
}
type Phase = "Waiting" | "Active" | "Won" | "Expired"
export type State = {
	id: number,
	phase: Phase,
	endsAt: number,
	score: number,
	target: number,
	nextPulse: { [number]: number },
	rules: Rules,
}

local Round = {}

function Round.new(rules: Rules): State
	assert(
		rules.roundSeconds > 0 and rules.resultsSeconds > 0 and rules.pulseCooldown > 0,
		"Timers must be positive"
	)
	assert(
		rules.pulsesPerPlayer >= 1 and rules.pulsesPerPlayer % 1 == 0,
		"Expected a positive integer target"
	)
	return {
		id = 0,
		phase = "Waiting",
		endsAt = 0,
		score = 0,
		target = 0,
		nextPulse = {},
		rules = table.clone(rules),
	}
end

function Round.advance(s: State, now: number, players: number): boolean
	if players == 0 then
		if s.phase == "Waiting" then
			return false
		end
		s.phase, s.endsAt, s.score, s.target = "Waiting", 0, 0, 0
		table.clear(s.nextPulse)
	elseif s.phase == "Waiting" or (s.phase ~= "Active" and now >= s.endsAt) then
		s.id += 1
		s.phase, s.endsAt = "Active", now + s.rules.roundSeconds
		s.score, s.target = 0, players * s.rules.pulsesPerPlayer
		table.clear(s.nextPulse)
	elseif s.phase == "Active" and now >= s.endsAt then
		s.phase, s.endsAt = "Expired", now + s.rules.resultsSeconds
	else
		return false
	end
	return true
end

function Round.charge(s: State, userId: number, roundId: number, now: number): string
	if roundId ~= s.id then
		return "Stale"
	end
	if s.phase ~= "Active" or now >= s.endsAt then
		return "Closed"
	end
	if now < (s.nextPulse[userId] or 0) then
		return "Cooldown"
	end
	s.nextPulse[userId] = now + s.rules.pulseCooldown
	s.score += 1
	if s.score >= s.target then
		s.phase, s.endsAt = "Won", now + s.rules.resultsSeconds
	end
	return "OK"
end

return table.freeze(Round)
