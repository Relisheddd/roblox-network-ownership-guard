local Fence = require("../scripts/owner_fence")
local passed, failed = 0, 0
local function test(name, fn)
	local ok, err = pcall(fn)
	if ok then passed += 1 else failed += 1; print("FAIL " .. name .. ": " .. tostring(err)) end
end
local function eq(actual, expected) assert(actual == expected, tostring(actual) .. " ~= " .. tostring(expected)) end
local policy = { maxSpeed = 10, tolerance = 1, maxElapsed = 2 }
local function sample(overrides)
	local result = { owner = 7, expectedOwner = 7, anchored = false, serverOwned = false, previous = { x = 0, y = 0, z = 0 }, current = { x = 5, y = 0, z = 0 }, elapsed = 0.5 }
	if overrides then for key, value in pairs(overrides) do result[key] = value end end
	return result
end

test("normal movement accepted", function() local result = Fence.check(sample(), policy); eq(result.accepted, true); eq(result.action, "accept") end)
test("tolerance boundary accepted", function() eq(Fence.check(sample({ current = { x = 6, y = 0, z = 0 } }), policy).accepted, true) end)
test("impossible displacement rejected", function() local result = Fence.check(sample({ current = { x = 7, y = 0, z = 0 } }), policy); eq(result.accepted, false); eq(result.reason, "displacement_exceeded") end)
test("unexpected owner rejected", function() local result = Fence.check(sample({ owner = 8 }), policy); eq(result.accepted, false); eq(result.reason, "unexpected_owner") end)
test("anchored and server-owned samples fail closed", function()
	for _, override in ipairs({ { anchored = true }, { serverOwned = true } }) do
		local result = Fence.check(sample(override), policy); eq(result.accepted, false); eq(result.action, "skip")
	end
end)
test("malformed state and vectors rejected", function()
	local broken = sample(); broken.anchored = nil; eq(Fence.check(broken, policy).accepted, false)
	local result = Fence.check(sample({ current = { x = 0, y = 1 } }), policy); eq(result.accepted, false); eq(result.reason, "invalid_position")
end)
test("NaN and infinities rejected", function()
	for _, value in ipairs({ 0 / 0, math.huge, -math.huge }) do eq(Fence.check(sample({ current = { x = value, y = 0, z = 0 } }), policy).accepted, false) end
end)
test("negative, zero, non-finite, and excessive elapsed rejected", function()
	for _, elapsed in ipairs({ 0, -0.1, 0 / 0, math.huge, 2.1 }) do eq(Fence.check(sample({ elapsed = elapsed }), policy).accepted, false) end
end)
test("overflowing displacement rejected", function() eq(Fence.check(sample({ current = { x = 1e308, y = 1e308, z = 1e308 } }), policy).accepted, false) end)
test("invalid thresholds rejected", function()
	for _, badPolicy in ipairs({ { maxSpeed = -1, tolerance = 0, maxElapsed = 2 }, { maxSpeed = 10, tolerance = -1, maxElapsed = 2 }, { maxSpeed = 10, tolerance = 0, maxElapsed = 0 }, { maxSpeed = math.huge, tolerance = 0, maxElapsed = 2 } }) do
		eq(Fence.check(sample(), badPolicy).accepted, false)
	end
end)
test("high-latency allowance is configurable", function()
	local highLatency = { maxSpeed = 20, tolerance = 3, maxElapsed = 1 }; eq(Fence.check(sample({ elapsed = 0.8, current = { x = 18, y = 0, z = 0 } }), highLatency).accepted, true)
end)
test("nil arguments and missing owner fail closed", function()
	eq(Fence.check(nil, policy).accepted, false); eq(Fence.check(sample(), nil).accepted, false)
	local noOwner = sample(); noOwner.owner = nil
	local result = Fence.check(noOwner, policy); eq(result.accepted, false); eq(result.reason, "unexpected_owner")
end)
test("throwing metatables fail closed", function()
	local poison = setmetatable({}, { __index = function() error("hostile read") end })
	eq(Fence.check(poison, policy).accepted, false); eq(Fence.check(sample(), poison).accepted, false)
	local badVector = setmetatable({}, { __index = function() error("hostile vector read") end })
	eq(Fence.check(sample({ current = badVector }), policy).accepted, false)
	local eqPoison = setmetatable({}, { __eq = function() error("hostile equality") end })
	local result = Fence.check(sample({ owner = eqPoison, expectedOwner = setmetatable({}, getmetatable(eqPoison)) }), policy)
	eq(result.accepted, false); eq(result.reason, "unexpected_owner")
end)

test("Quarry Carts flat-checkpoint integration uses its declared speed cap and gates effects", function()
	local Quarry = require("../examples/quarry_checkpoint")
	local function position(x, y, z) return { X = x, Y = y, Z = z } end
	local function check(currentX, elapsed, anchored)
		return Quarry.checkFlatCheckpoint({
			actualOwner = "driver-7", expectedOwner = "driver-7", anchored = anchored or false,
			serverOwned = false, elapsed = elapsed,
			previousPosition = position(0, 50, 0), currentPosition = position(currentX, 900, 0),
		})
	end
	local valid = check(12, 0.25)
	eq(valid.accepted, true)
	local teleport = check(30, 0.25)
	eq(teleport.accepted, false); eq(teleport.reason, "displacement_exceeded")
	local tooOld = check(2, 0.3)
	eq(tooOld.accepted, false); eq(tooOld.reason, "elapsed_out_of_range")
	local outOfScope = check(1, 0.1, true)
	eq(outOfScope.action, "skip")
	-- The adapter must not treat skip/reject as permission to award a checkpoint.
	local function canAward(decision) return decision.action == "accept" end
	eq(canAward(valid), true); eq(canAward(teleport), false); eq(canAward(outOfScope), false)
end)

print(string.format("%d passed, %d failed", passed, failed))
if failed > 0 then error("owner fence suite failed") end
