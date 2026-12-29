# Roblox Network Ownership Guard

OwnerFence is a pure-Luau policy helper for checking whether a server-observed movement sample fits an expected owner and displacement envelope. It does not call Roblox APIs or set assembly ownership. Samples outside its scope return `accepted = false`, including anchored and server-owned parts; consumers should permit gameplay effects only when `action == "accept"`.

## Intended use

Use this for regression tests around your own server-side vehicle, physics-object, or movement code. Configure thresholds and exemptions from your actual movement rules; the included fixture is not a universal movement policy.

## Use

Keep this package available to your coding agent, then apply the workflow in `SKILL.md` to your existing project. Do not overwrite project files without approval.

## Example prompts

- “Review my Roblox vehicle code for client-owned physics teleport bugs and add offline tests.”
- “Check whether my server validates movement before granting pickups.”
- “Test my validator for NaN positions, owner changes, and high-ping movement.”

## Limitations

The module checks caller-supplied numeric snapshots. It cannot determine actual Roblox assembly ownership, reproduce collisions or vehicle physics, infer fair thresholds, or guarantee that all relevant gameplay effects are gated. Strict checks can reject legitimate movement. Use server-observed data and keep consequential decisions server-side.

## Worked game-specific integration

`examples/quarry_checkpoint.luau` is a narrow integration sketch for a fictional flat Quarry Carts practice route. Its project declares a 48 studs/s cart cap, uses a 10% margin (52.8), allows a 6-stud burst, and rejects sample gaps above 0.25 seconds. The route excludes jumps, ramps, boosts, and teleports, so the adapter projects positions onto XZ. It consumes server-observed ownership and positions and permits the practice-checkpoint effect only for `action == "accept"`.

These thresholds are derived from the example's stated design assumptions, not measured Studio/live telemetry. Before adopting a similar policy, record legitimate movement under latency and physics variation, check all movement modes, and revise the values or exempt those modes explicitly. This example does not establish robust movement validation or engine ownership behavior.

## Roblox Creator Hub references

- [Network ownership](https://create.roblox.com/docs/physics/network-ownership) — ownership behavior and client-owned physics risks.
- [Network ownership, movement validation, and physics](https://create.roblox.com/docs/scripting/security/network-ownership) — movement-validation limitations and latency considerations.
- [Securing the client-server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary) — validate client data and gameplay context server-side.
