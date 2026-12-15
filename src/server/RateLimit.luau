--!strict
-- One bucket per connection. Supply a monotonic clock in seconds.
export type Bucket = { tokens: number, updated: number, capacity: number, rate: number }
local Limit = {}

function Limit.new(now: number, capacity: number, rate: number): Bucket
	assert(capacity >= 1 and rate > 0, "Invalid token bucket settings")
	return { tokens = capacity, updated = now, capacity = capacity, rate = rate }
end

function Limit.allow(bucket: Bucket, now: number): boolean
	local elapsed = math.max(0, now - bucket.updated)
	bucket.updated += elapsed
	bucket.tokens = math.min(bucket.capacity, bucket.tokens + elapsed * bucket.rate)
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

return table.freeze(Limit)
