-- Deliberately flawed fixture: server trusts a client-reported distance for a pickup.
local function mayCollect(clientReportedDistance)
 return type(clientReportedDistance)=="number" and clientReportedDistance<=8
end
local actualDistance=500
local clientReportedDistance=0
assert(actualDistance>8 and mayCollect(clientReportedDistance))
print("reproduced defect: client claim authorized pickup at actual distance "..actualDistance)
