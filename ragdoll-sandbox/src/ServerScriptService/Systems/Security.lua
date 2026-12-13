local Security = {}

local buckets = {}

function Security.checkRate(player, key, maxPerSecond)
	local id = player.UserId .. "_" .. key
	local now = os.clock()
	local bucket = buckets[id]
	if not bucket then
		bucket = { tokens = math.max(1, maxPerSecond), last = now }
		buckets[id] = bucket
	end
	bucket.tokens = math.min(maxPerSecond, bucket.tokens + (now - bucket.last) * maxPerSecond)
	bucket.last = now
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens = bucket.tokens - 1
	return true
end

function Security.resetPlayer(player)
	for key in pairs(buckets) do
		if key:sub(1, #tostring(player.UserId) + 1) == tostring(player.UserId) .. "_" then
			buckets[key] = nil
		end
	end
end

local function isFiniteVector(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z
		and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end

function Security.validPosition(pos, origin, maxDistance)
	if not isFiniteVector(pos) then return false end
	if origin then
		if not isFiniteVector(origin) then return false end
		if (pos - origin).Magnitude > (maxDistance or 250) then return false end
	end
	return true
end

function Security.validString(s, maxLen)
	return type(s) == "string" and #s <= (maxLen or 64)
end

function Security.validNumber(n, min, max)
	return type(n) == "number" and n == n and n >= (min or -math.huge) and n <= (max or math.huge)
end

function Security.isPrivateServerOwner(player)
	local ok, ownerId = pcall(function() return game.PrivateServerOwnerId end)
	return ok and ownerId == player.UserId
end

return Security
