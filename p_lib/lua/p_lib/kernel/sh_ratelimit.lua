local RateLimit = {}
PLib.RateLimit = RateLimit

local meta = {}
meta.__index = meta

function RateLimit.New(burst, refillPerSecond)
    assert(type(burst) == "number" and burst >= 1 and type(refillPerSecond) == "number" and refillPerSecond > 0, "RateLimit.New(burst >= 1, refill > 0)")
    return setmetatable({
        burst = burst,
        refill = refillPerSecond,
        buckets = setmetatable({}, { __mode = "k" }),
    }, meta)
end

function meta:Take(key, cost)
    cost = cost or 1
    local now = SysTime()
    local bucket = self.buckets[key]
    if not bucket then
        bucket = { tokens = self.burst, at = now }
        self.buckets[key] = bucket
    else
        bucket.tokens = math.min(self.burst, bucket.tokens + (now - bucket.at) * self.refill)
        bucket.at = now
    end
    if bucket.tokens < cost then
        return false, (cost - bucket.tokens) / self.refill
    end
    bucket.tokens = bucket.tokens - cost
    return true
end

function meta:Reset(key)
    self.buckets[key] = nil
end
