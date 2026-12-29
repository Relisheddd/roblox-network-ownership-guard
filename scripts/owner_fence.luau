-- Pure movement envelope policy; every sample must be server-observed.
local OwnerFence = {}

local function finite(value)
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function plainTable(value)
	return type(value) == "table" and getmetatable(value) == nil
end

local function vector(value)
	return plainTable(value)
		and finite(rawget(value, "x"))
		and finite(rawget(value, "y"))
		and finite(rawget(value, "z"))
end

local function reject(reason)
	return { accepted = false, action = "reject", reason = reason }
end

function OwnerFence.check(sample, policy)
	if not plainTable(sample) or not plainTable(policy) then
		return reject("invalid_arguments")
	end

	local anchored = rawget(sample, "anchored")
	local serverOwned = rawget(sample, "serverOwned")
	if type(anchored) ~= "boolean" or type(serverOwned) ~= "boolean" then
		return reject("invalid_ownership_state")
	end
	-- Out-of-scope samples must never be treated as permission to perform gameplay effects.
	if anchored or serverOwned then
		return { accepted = false, action = "skip", reason = "not_client_owned" }
	end

	local expectedOwner = rawget(sample, "expectedOwner")
	local owner = rawget(sample, "owner")
	if expectedOwner == nil or owner == nil or not rawequal(owner, expectedOwner) then
		return reject("unexpected_owner")
	end

	local previous = rawget(sample, "previous")
	local current = rawget(sample, "current")
	if not vector(previous) or not vector(current) then
		return reject("invalid_position")
	end
	local elapsed = rawget(sample, "elapsed")
	if not finite(elapsed) or elapsed <= 0 then
		return reject("invalid_elapsed")
	end

	local maxElapsed = rawget(policy, "maxElapsed")
	local maxSpeed = rawget(policy, "maxSpeed")
	local tolerance = rawget(policy, "tolerance")
	if not finite(maxElapsed) or maxElapsed <= 0 or elapsed > maxElapsed then
		return reject("elapsed_out_of_range")
	end
	if not finite(maxSpeed) or maxSpeed < 0 or not finite(tolerance) or tolerance < 0 then
		return reject("invalid_policy")
	end

	local dx = current.x - previous.x
	local dy = current.y - previous.y
	local dz = current.z - previous.z
	local distance = math.sqrt(dx * dx + dy * dy + dz * dz)
	local limit = maxSpeed * elapsed + tolerance
	if not finite(distance) then
		return reject("invalid_displacement")
	end
	if not finite(limit) then
		return reject("invalid_policy")
	end
	if distance > limit then
		return reject("displacement_exceeded")
	end
	return { accepted = true, action = "accept", reason = "within_envelope", distance = distance, limit = limit }
end

return OwnerFence
