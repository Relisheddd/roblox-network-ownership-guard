-- Small independent pickup fixture: intentionally trusts a client-reported distance.
local Fence = require("../scripts/owner_fence")
local policy = { maxSpeed = 30, tolerance = 2, maxElapsed = 0.5 }
local function buggyMayCollect(clientReportedDistance)
	return type(clientReportedDistance) == "number" and clientReportedDistance <= 8
end
local actualDistance, claimedDistance = 500, 0
assert(actualDistance > 8 and buggyMayCollect(claimedDistance))
local invariantPassed = pcall(function() assert(not buggyMayCollect(claimedDistance), "client claim authorized remote pickup") end)
assert(not invariantPassed, "the buggy pickup should violate the server-observed-distance invariant")

-- Apply the policy to a server-observed sample; never consume the client claim as a position.
local serverSample = {
	owner = "driver-1", expectedOwner = "driver-1", anchored = false, serverOwned = false,
	elapsed = 0.25, previous = { x = 0, y = 0, z = 0 }, current = { x = actualDistance, y = 0, z = 0 },
}
local decision = Fence.check(serverSample, policy)
assert(decision.accepted == false and decision.reason == "displacement_exceeded")
local outOfScope = Fence.check({ owner = "driver-1", expectedOwner = "driver-1", anchored = true, serverOwned = false,
	elapsed = 0.25, previous = { x = 0, y = 0, z = 0 }, current = { x = 0, y = 0, z = 0 } }, policy)
assert(outOfScope.accepted == false and outOfScope.action == "skip")
print("independent movement probe: client-claim bypass caught; server sample rejects and skip fails closed")
