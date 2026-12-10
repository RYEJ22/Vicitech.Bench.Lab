---
name: roblox-monetization-datastore
description: Implement safe Roblox DataStore persistence, MarketplaceService Gamepass & Pass Free Trial verification, and B2S Reserved Server classroom sessions. Use when writing save systems, paywalls, trial gating, or reserved-server teleports.
---

# Roblox Monetization, DataStore & Classroom Compliance

## DataStoreService Rules
1. Use **`UpdateAsync`** (never `SetAsync`) under key `User_{UserId}` with `schema_version = 1`.
2. Wrap all calls in `pcall` with bounded retry/backoff; save on milestone completion, periodic interval if dirty, `Players.PlayerRemoving`, and `game:BindToClose`.
3. Never store student PII (real names, emails, IDs) or teacher verification documents inside Roblox DataStores.

## Gamepass & Pass Free Trial Rules
1. Query `MarketplaceService:GetPassOwnershipAsync(player, passId)`:
   - `.Active` grants access to play Pro content (permanent purchase **or** active Pass Free Trial).
   - `.Owned` grants permanent ownership privileges (saving Sandbox layouts, permanent badges).
2. Connect `MarketplaceService.PromptGamePassPurchaseFinished` on the server for instant runtime unlock, **and re-check `GetPassOwnershipAsync(...).Owned` inside the handler** (this event also fires with `wasPurchased = true` when a Free Trial starts).
3. **Never cache Pass or Trial ownership** in `DataStoreService` or assume it persists all session — no event fires when a Free Trial expires, and passes can be refunded.
4. Saving score progress earned during a trial under `pro_progress` is allowed, as long as replaying Pro content stays locked once `.Active == false`.

## Classroom / Partner Mode (Policy Compliance)
1. Never unlock paid Robux Pass content via off-platform promo codes (violates Roblox Promo Offers rules).
2. Keep partner/school sessions on Free content inside isolated Reserved Servers (`TeleportOptions.ReservedServerId` via `HttpService:GenerateGUID(false)` mapped via `MemoryStoreService:GetHashMap` with 3-hour TTL).
3. Store dynamic teacher allowlists (`{ user_id, school_code, expires_at }`) in a server `DataStore` (`Config_Teachers_v1`), never hardcoded in scripts.

## Verification Checklist
- [ ] Zero `SetAsync` calls on player profiles; `schema_version` present.
- [ ] Zero Pass/Trial ownership booleans written to `DataStore`.
- [ ] `PromptGamePassPurchaseFinished` re-checks `.Owned`.
- [ ] Classroom Mode uses only Free scenarios and anonymous seat/bench IDs.
