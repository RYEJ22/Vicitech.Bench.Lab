# CODING_STANDARDS (Roblox Luau & GameDev)

## 1. General Principles
- **Small, single-purpose modules:** Keep each `ModuleScript` focused on one domain (e.g., `SOPValidator`, `CompatibilityChecker`, `MultimeterService`).
- **Explicit over clever:** Prefer readable control flow and explicit state transitions over hidden metatable magic.
- **No dead code or debug spam:** Remove stray `print()` statements before commit; gate verbose diagnostics behind a single `DEBUG_MODE` flag.
- **Immutability for static data:** Call `table.freeze()` on loaded static tables (`Components`, `BaseBuilds`, `ActionRegistry`) where practical so runtime bugs cannot mutate shared definitions.

## 2. Typed Luau (`--!strict`)
- Put `--!strict` at the top of every new `.luau` / `.lua` script (except auto-generated data modules if `--!nocheck` is preferred). Project-wide default is set in `.luaurc`.
- Export clear public types (`export type SessionState = { ... }`) for cross-module contracts.
- Never silence type errors with `:: any` unless narrowing an untrusted `unknown` payload from a `RemoteEvent` or `HttpService:JSONDecode` — and always validate runtime types with `typeof(...)` immediately.
- Use modern Luau idioms:
  - `task.wait()`, `task.spawn()`, `task.defer()`, `task.delay()` — **never** deprecated `wait()`, `spawn()`, `delay()`.
  - `if cond then a else b` expressions instead of `cond and a or b` (avoids falsy trap).
  - String interpolation (`` `Score: {score}` ``) for clean formatting.
  - Generalized iteration (`for key, value in tbl do`) instead of unnecessary `pairs()`/`ipairs()`.

## 3. Roblox Instance & Lifecycle Hygiene
- Always fetch services at the top of the file via `game:GetService("ServiceName")`, never `game.Players` or `game.Workspace`.
- **Set properties BEFORE `Parent`:** When creating `Instance.new(...)`, configure all properties and children first, then assign `.Parent` last so replication and property signals fire once.
- **Own every `RBXScriptConnection`:** Store connections in a cleanup list / Janitor / Trove and disconnect them when a session ends, UI closes, or player leaves (`PlayerRemoving`). Use `:Once()` for one-shot events.
- Remember that `ModuleScript` state is **per execution context** (server vs. each client separately), never magically shared across the network.

## 4. Server Authority & Networking (`RemoteEvent` / `RemoteFunction`)
- **Zero trust on client inputs:** Every `RemoteEvent.OnServerEvent(player, ...)` handler must:
  1. Check per-player rate limit (`<= 5 actions/sec`; drop excess silently and log anomaly if repeated).
  2. Validate argument count and exact `typeof(...)` (watch out for `NaN`/`inf` on numbers via `x == x and math.abs(x) < math.huge`, max string lengths, and allowlisted action/slot IDs).
  3. Verify the player actually owns an active session and is permitted to perform that action in the current state.
- **Avoid `RemoteFunction:InvokeClient()`:** A malicious or disconnected client can yield the server thread forever. Push updates server -> client via `RemoteEvent:FireClient()`.
- **Minimal payload replication:** Send only what the client needs to render (e.g., localized message key + score delta + single tool reading), never the full server session or `Scenarios` entry.

## 5. Data Pipeline & Single Source of Truth
- `data/data_schema_master.json` + CSV master files are canonical.
- **Never manually edit** generated files under `src/ReplicatedStorage/Data/` or `src/ServerStorage/Data/`.
- Every data edit must pass `python tools/validator_otomatis_tahap_1.py ...` with exit code `0` before regenerating Luau files via `--export-luau`.
- Always read/save CSVs as **UTF-8** (`utf-8-sig` tolerant for Excel BOM). Prefix numeric-looking codes (e.g., `POST_00`) so spreadsheets never coerce them to `0`.

## 6. DataStoreService & Persistence
- Always wrap `DataStore` calls in `pcall` with bounded retry + backoff.
- Use **`UpdateAsync`**, never `SetAsync`, for player profile writes (`User_{UserId}`) to prevent lost updates across server hops.
- Include `schema_version = 1` in every saved profile and write pure forward migration helpers when incrementing it.
- Save on: meaningful progression checkpoints (scenario completed), periodic interval (e.g., every 3–5 min if dirty), `Players.PlayerRemoving`, and `game:BindToClose` (respecting the 30-second shutdown window).
- **Never cache** Gamepass or Pass Free Trial entitlement in `DataStoreService`. Progress earned during a trial may be saved under `pro_progress`, while play access remains gated by live ownership checks.

## 7. Monetization & Platform Policy Compliance
- Use `MarketplaceService:GetPassOwnershipAsync(player, passId)`:
  - Check `.Active` to allow playing Pro content (covers permanent purchase + active Pass Free Trial).
  - Check `.Owned` strictly for permanent unlocks/saves (e.g., persisting Dream Setup layout or granting permanent badges).
- Always connect `MarketplaceService.PromptGamePassPurchaseFinished` on the server for instant runtime unlock, **and re-check `GetPassOwnershipAsync(...).Owned` inside the handler** (because the event also fires with `wasPurchased = true` when a Free Trial starts).
- Never unlock paid Robux Pass features via off-platform promo codes. Partner/Classroom modes must only use free content or Roblox-compliant features.

## 8. External HTTP (`HttpService`) & Privacy
- `HttpService` runs on the **server only**. Never expose secrets in `ReplicatedStorage` or `StarterPlayerScripts`.
- Store endpoint secret headers in **Roblox Secrets** (`HttpService:GetSecret(...)`).
- Respect Roblox's **500 requests/minute per game server** limit via a server-side queue with exponential backoff.
- Validate redemption codes (`VT-XXXX`) server-side with expiry, one-time burn, and max 5 failed attempts per `UserId`.
- **Privacy (UU PDP / COPPA):** Zero student PII in Roblox. Classroom scoreboards use anonymous bench/seat numbers only.

## 9. Mobile UI, Controls & 60 FPS Performance
- **Dual-mode controls:** Every interaction must work with mouse clicks (Desktop) AND **Tap-to-Select -> Tap-to-Socket** (Mobile). No mandatory 3D drag on touchscreens.
- **Responsive HUD:** Use `UDim2.fromScale` with `UIAspectRatioConstraint`, `UISizeConstraint`, and `CoreUISafeInsets`. Keep touch buttons >= `44x44` px.
- **Performance budgets:**
  - `Workspace.StreamingEnabled = true`
  - Scene geometry `<= 15,000` tris per active bench
  - `< 150` draw calls, `< 150 MB` texture memory (`256x256`–`512x512` px textures)
  - `CastShadow = false` on small parts (screws, cables, pins, labels)
  - Avoid per-frame `RunService.RenderStepped` heavy work or allocations; throttle telemetry HUD updates (e.g., 2–4 Hz instead of 60 Hz).

## 10. Localization & UI Honesty
- Never hardcode player-facing Indonesian/English sentences inside Luau logic; reference keys from `LocalizationStrings.lua`.
- Never leak internal enums or debug tokens (`POST_00`, `ALL_NOMINAL`, `MISSING_PCIE_6PLUS2PIN_POWER`) into player UI text.
- Display the simulation disclaimer (`UI_DISCLAIMER_NOT_CERT`) on all completion reports.

## 11. Git, Rojo & Code Review
- Filesystem is canonical for scripts; keep `"$ignoreUnknownInstances": true` in `default.project.json` so Studio-placed 3D models are never wiped on sync.
- Commit `rokit.toml`, `default.project.json`, `stylua.toml`, `selene.toml`, and `.luaurc`. Never commit `.rbxl` binaries or `.env` secrets.
- Every PR must pass CI: Python data validator, `stylua --check`, `selene`, and `rojo build`.
- Use conventional commits (`feat:`, `fix:`, `data:`, `art:`, `chore:`, `docs:`).
