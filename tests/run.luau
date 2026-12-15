--!strict
local Config = require("../src/shared/Config")
local Net = require("../src/shared/Net")
local Round = require("../src/server/Round")
local Limit = require("../src/server/RateLimit")

local function test(name: string, body: () -> ())
	body()
	print("PASS", name)
end

test("intent shape and finite integer bounds", function()
	assert(Net.valid("Charge", 1), 'Net.valid("Charge", 1)')
	assert(
		not Net.valid("Award", 1) and not Net.valid({}, 1),
		'not Net.valid("Award", 1) and not Net.valid({}, 1)'
	)
	assert(not Net.valid("Charge", nil), 'not Net.valid("Charge", nil)')
	local invalid: { unknown } = { false, {}, "1", 0, -1, 0.5, math.huge, 0 / 0, 2147483648 }
	for _, id in invalid do
		assert(not Net.valid("Charge", id), 'not Net.valid("Charge", id)')
	end
end)

test("burst, refill, backward clock and connection isolation", function()
	local a, b = Limit.new(0, 2, 2), Limit.new(0, 2, 2)
	assert(Limit.allow(a, 0), "Limit.allow(a, 0)")
	assert(Limit.allow(a, 0), "Limit.allow(a, 0)")
	assert(not Limit.allow(a, 0) and Limit.allow(b, 0), "not Limit.allow(a, 0) and Limit.allow(b, 0)")
	assert(
		not Limit.allow(a, -1) and not Limit.allow(a, 0.25),
		"not Limit.allow(a, -1) and not Limit.allow(a, 0.25)"
	)
	assert(Limit.allow(a, 0.5) and not Limit.allow(a, 0.5), "Limit.allow(a, 0.5) and not Limit.allow(a, 0.5)")
	assert(Limit.allow(a, 100), "Limit.allow(a, 100)")
	assert(Limit.allow(a, 100), "Limit.allow(a, 100)")
	assert(not Limit.allow(a, 100), "not Limit.allow(a, 100)")
end)

test("late joins and departures keep a stable objective", function()
	local s = Round.new(Config)
	assert(not Round.advance(s, 0, 0), "not Round.advance(s, 0, 0)")
	assert(Round.advance(s, 1, 2), "Round.advance(s, 1, 2)")
	assert(
		not Round.advance(s, 2, 3) and not Round.advance(s, 3, 1),
		"not Round.advance(s, 2, 3) and not Round.advance(s, 3, 1)"
	)
	assert(s.target == 2 * Config.pulsesPerPlayer, "s.target == 2 * Config.pulsesPerPlayer")
	assert(Round.charge(s, 7, 1, 3) == "OK", 'Round.charge(s, 7, 1, 3) == "OK"')
	assert(Round.charge(s, 7, 1, 3) == "Cooldown", 'Round.charge(s, 7, 1, 3) == "Cooldown"')
	assert(
		Round.charge(s, 8, 1, 3) == "OK" and s.score == 2,
		'Round.charge(s, 8, 1, 3) == "OK" and s.score == 2'
	)
	assert(Round.advance(s, 4, 0) and s.score == 0, "Round.advance(s, 4, 0) and s.score == 0")
	assert(Round.advance(s, 5, 1) and s.id == 2, "Round.advance(s, 5, 1) and s.id == 2")
	assert(Round.charge(s, 7, 1, 5) == "Stale", 'Round.charge(s, 7, 1, 5) == "Stale"')
end)

test("deadline rejects a late pulse before the timer tick", function()
	local s = Round.new(Config)
	Round.advance(s, 0, 1)
	assert(Round.charge(s, 1, 1, s.endsAt) == "Closed", 'Round.charge(s, 1, 1, s.endsAt) == "Closed"')
	assert(
		Round.advance(s, s.endsAt, 1) and s.phase == "Expired",
		'Round.advance(s, s.endsAt, 1) and s.phase == "Expired"'
	)
	assert(not Round.advance(s, s.endsAt - 0.1, 1), "not Round.advance(s, s.endsAt - 0.1, 1)")
	assert(Round.advance(s, s.endsAt, 1) and s.id == 2, "Round.advance(s, s.endsAt, 1) and s.id == 2")
end)

test("two players win once, reject extras and start a clean round", function()
	local s = Round.new(Config)
	Round.advance(s, 0, 2)
	for i = 1, Config.pulsesPerPlayer do
		for user = 1, 2 do
			assert(Round.charge(s, user, 1, i * 0.5) == "OK", 'Round.charge(s, user, 1, i * 0.5) == "OK"')
		end
	end
	assert(s.phase == "Won" and s.score == s.target, 's.phase == "Won" and s.score == s.target')
	assert(Round.charge(s, 1, 1, s.endsAt - 1) == "Closed", 'Round.charge(s, 1, 1, s.endsAt - 1) == "Closed"')
	assert(Round.advance(s, s.endsAt, 1) and s.score == 0, "Round.advance(s, s.endsAt, 1) and s.score == 0")
	assert(next(s.nextPulse) == nil and s.id == 2, "next(s.nextPulse) == nil and s.id == 2")
end)
