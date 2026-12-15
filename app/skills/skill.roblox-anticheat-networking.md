---
name: roblox-anticheat-networking
description: Secure Roblox games against exploiters - remote validation, server authority, rate limits, movement/combat checks, sanity checks. Use when writing RemoteEvents or anything exploiters could abuse.
license: MIT
---
# Roblox security & anti-exploit

Exploiters control their client completely: they can fire any remote with any arguments, change their character, read all client scripts and ReplicatedStorage. Design for that.

## Server authority
- The server decides money, damage, cooldowns, inventory, hits, purchases, XP. The client only requests.
- Never accept values like `damage`, `price`, `amount` from the client - look them up server-side from the item/weapon id.

## Validate every remote
```luau
Remotes.RequestPurchase.OnServerEvent:Connect(function(player, itemId)
    if typeof(itemId) ~= "string" then return end
    local item = ShopConfig[itemId]; if not item then return end
    if not RateLimit.check(player, "purchase", 0.5) then return end
    -- ownership, balance, distance to shop, game state...
end)
```
- Type-check (`typeof`), range-check, check existence, ownership, distance (`(hrp.Position - target.Position).Magnitude`), cooldown, game state (alive? in round?).
- Ignore malformed calls silently (or log/flag), don't error.

## Combat
Server-side hit validation: raycast or range check from the server's view of positions, max fire rate, ammo tracked server-side. Client-side hit detection only as a hint.

## Movement
Sanity checks on the server: speed over time vs WalkSpeed (with tolerance for lag), teleport distance, noclip through anchored walls, flying time. Flag and correct before kicking (false positives hurt real players).

## Other
- Don't put secrets/admin logic in ReplicatedStorage or client scripts.
- RemoteFunctions: never `InvokeClient`.
- Log suspicious events with player id; ban via server logic (Ban API / DataStore), not client.
