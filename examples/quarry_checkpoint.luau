-- Specific example: the fictional Quarry Carts practice course has flat lanes,
-- a configured 48 studs/s cart cap, no jumps/boosts/teleports on this checkpoint
-- segment, and server samples normally arrive every 0.1-0.2 seconds.
-- Numbers are design-derived starting limits, not measurements or a guarantee.
local Fence = require("../scripts/owner_fence")

local MAX_CART_SPEED = 48
local POLICY = {
	maxSpeed = MAX_CART_SPEED * 1.10, -- 10% design margin: 52.8 studs/s
	tolerance = 6, -- burst allowance to be calibrated from legitimate latency traces
	maxElapsed = 0.25, -- larger gaps are not interpolated; caller retries/suspends the check
}

local function vector3ToPlain(position)
	-- Roblox Vector3 is a userdata; the pure core intentionally consumes plain numbers.
	return { x = position.X, y = position.Y, z = position.Z }
end

local function checkFlatCheckpoint(options)
	-- Inputs must come from the server adapter: GetNetworkOwner(), Anchored,
	-- server-recorded previous/current positions, and server elapsed time.
	local previous = vector3ToPlain(options.previousPosition)
	local current = vector3ToPlain(options.currentPosition)
	-- The marked route is flat. Ignore vertical drift for this checkpoint only;
	-- this does not validate jumping, ramps, vehicle handling, or other actions.
	previous.y = 0
	current.y = 0
	local decision = Fence.check({
		owner = options.actualOwner,
		expectedOwner = options.expectedOwner,
		anchored = options.anchored,
		serverOwned = options.serverOwned,
		previous = previous,
		current = current,
		elapsed = options.elapsed,
	}, POLICY)
	return decision
end

return { checkFlatCheckpoint = checkFlatCheckpoint, policy = POLICY }
