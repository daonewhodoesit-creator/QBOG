-- ServerScriptService.QuaternityServer.RateLimiter (ModuleScript)
-- Per-player minimum time between requests.

local RateLimiter = {}
RateLimiter.__index = RateLimiter

function RateLimiter.new()
	return setmetatable({ _last = setmetatable({}, { __mode = "k" }) }, RateLimiter)
end

-- True (and starts the interval again) if the player may act now.
function RateLimiter:try(player, interval)
	local now = os.clock()
	local last = self._last[player]
	if last and now - last < interval then
		return false
	end
	self._last[player] = now
	return true
end

return RateLimiter
