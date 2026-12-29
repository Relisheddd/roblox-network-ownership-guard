---
name: roblox-network-ownership-guard
description: Use when validating Roblox network ownership, vehicle movement, client-owned physics, teleporting parts, or impossible player movement.
---

# OwnerFence movement validation

Apply this workflow to the user's own server-side Roblox code; do not present the helper as a universal movement policy.

1. Inspect the exact assembly/character, ownership assignment, server-observed position source, movement modes, and gameplay actions that trust physics (hits, pickups, checkpoints, damage).
2. Ask for legitimate movement modes, expected owner, speed/acceleration bounds, latency tolerance, transfer grace, and correction/reject policy. False positives can break play.
3. Explain proposed scope/files and ask before editing. If declined, provide review/checklist only.
4. Put only vector/scalar policy in a plain-Luau module with injected snapshots/config. Adapt to server-observed data; never trust client-reported position, time, or claimed ownership.
5. Test valid boundaries, latency allowance, wrong owner, anchored/server-owned out-of-scope behavior, malformed/non-finite vectors, invalid/excessive time, impossible displacement, and invalid thresholds. Rejected or skipped samples must not reach gameplay side effects; permit effects only for `action == "accept"`.
6. Run `luau tests/test.luau`; review false positives/misses against declared movement rules and keep exceptions explicit.
7. Integrate only with approval. This offline policy cannot verify engine ownership or make a game movement system reliable by itself.

Use `scripts/owner_fence.luau` as an injected reference. It screens server-observed snapshots; it does not set ownership or replace server authority. `examples/quarry_checkpoint.luau` shows one bounded game-specific integration: a fictional flat Quarry Carts practice route, with a declared 48 studs/s cart cap, 10% speed margin, 6-stud burst allowance, and a 0.25-second maximum sample gap. It projects positions onto XZ and only accepts in-scope samples before the caller grants a practice checkpoint. These are design-derived starting values, not measured telemetry or a universal movement policy. See README for limitations.
