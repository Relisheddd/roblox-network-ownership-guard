-- Sample application: only validate server-observed snapshots before gameplay effects.
local Fence=require("../scripts/owner_fence")
local policy={maxSpeed=30,tolerance=4,maxElapsed=0.5}
local function allowPickup(serverSample)
 local decision=Fence.check(serverSample,policy)
 if not decision.accepted then return false end
 -- Real game effect belongs after server-side validation.
 return true
end
local base={owner=42,expectedOwner=42,anchored=false,serverOwned=false,elapsed=.25,
 previous={x=0,y=0,z=0},current={x=5,y=0,z=0}}
assert(allowPickup(base)==true)
local teleport={owner=42,expectedOwner=42,anchored=false,serverOwned=false,elapsed=.25,
 previous={x=0,y=0,z=0},current={x=500,y=0,z=0}}
assert(allowPickup(teleport)==false)
print("owner fence sample: impossible movement blocked before effect")
