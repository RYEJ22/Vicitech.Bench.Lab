# WORKFLOW_SKILLS (16 Synchronized GameDev SOPs)

Load only the SOP that matches your current task. When an SOP names skills, read `.claude/skills/<skill>/SKILL.md` (see `docs/ai/SKILL_ROUTER.md` for precedence rules). Never bulk-read all `references/` folders at once.

---

## SOP-01: Start Module
**Trigger:** Starting a new module or phase from `docs/ROADMAP.md`.
**Skills:** `roblox-studio-workflow` (if editing an existing place).
**Steps:**
1. Read `docs/ai/CORE_CONTEXT.md`, `CODING_STANDARDS.md`, `docs/ai/INTEGRATION_POLICY.md`, and **only** the active module in `docs/ROADMAP.md`.
2. Verify schema/asset dependencies exist before coding.
3. Present a 5-bullet plan (files to touch, server/client split, skills loaded, verification plan).
**Output Checklist:** Plan matches module DoD; zero out-of-scope rewrites.

## SOP-02: Vertical Slice Build
**Trigger:** Building or verifying a minimal end-to-end playable slice (Phase 2).
**Skills:** `luau-expert`, `roblox-dev`, `roblox-mobile-ui-perf`, `roblox-analytics-instrumentation`.
**Steps:**
1. Scope strictly to 1 bench, 1 complete scenario end-to-end, `Tap-to-Socket` + `Click-to-Snap`, state-based SOP scoring, and result screen.
2. Wire `AnalyticsService` progression/custom events immediately.
3. Verify on Studio Device Emulator (720p Android) AND real phone.
**Output Checklist:** Full loop playable on PC & touch; 60 FPS; 0 Output errors; analytics logged.

## SOP-03: Data Pipeline & Scenario Content Update
**Trigger:** Adding/editing components, base builds, SOP rules, root causes, scenarios, or localization strings.
**Skills:** `vicitech-data-pipeline` *(if installed)*, `roblox-localization-accessibility` *(optional extended)*.
**Steps:**
1. Edit only `data/data_schema_master.json`, `data/scenarios_master_template.csv`, or `data/localization_id_template.csv`. Never hand-edit generated `.lua` files.
2. Run `python tools/validator_otomatis_tahap_1.py data/data_schema_master.json data/scenarios_master_template.csv data/localization_id_template.csv` (add `--allow-partial` only during draft work).
3. Export fresh modules with `--export-luau ./src` and verify Rojo sync.
**Output Checklist:** Validator exit code `0`; 0 missing keys; 0 leaked internal tokens.

## SOP-04: Server-Authoritative Gameplay & SOP Validation
**Trigger:** Writing or changing assembly checks, troubleshooting evaluation, diagnostic tool readings, or scoring rules.
**Skills:** `luau-expert`, `roblox-dev`, `vicitech-sop-architecture` *(if installed)*.
**Patterns:** `docs/ai/PATTERNS.md` Section 3.
**Steps:**
1. Keep all scenario definitions and session states inside `ServerStorage` / `ServerScriptService`.
2. Evaluate hardware safety preconditions against live session state (`psu_switch_on == false`, `ac_cord_plugged == false`).
3. Enforce Multimeter `0.00V` rule whenever PSU is OFF or AC is unplugged.
4. Enforce non-stacking penalties for red herrings vs. unchecked healthy part replacement (`checked_targets`).
**Output Checklist:** Server rejects illegal actions; hidden fault data never replicated early.

## SOP-05: RemoteEvent, Networking Security & External Bridge
**Trigger:** Creating or modifying any client <-> server remote or `HttpService` integration.
**Skills:** `roblox-networking`, `roblox-cloud`, `luau-expert`.
**Patterns:** `docs/ai/PATTERNS.md` Sections 2 & 7.
**Steps:**
1. Inventory existing remotes first; validate every argument with runtime `typeof(...)` checks and enforce per-player rate limits (`<= 5 actions/sec`).
2. Never use `RemoteFunction:InvokeClient()`.
3. For `HttpService`, use Roblox Secrets (`HttpService:GetSecret`), queue with exponential backoff (< 500 req/min/server), one-time burn codes, and 5-failure lockout per `UserId`.
**Output Checklist:** Malformed remote payloads cannot crash server; zero secrets in client containers.

## SOP-06: Mobile-First HUD, Tap-to-Socket & Reactive UI
**Trigger:** Building or revising `ScreenGui`, component tray, diagnostic overlays, tooltips, or touch controls.
**Skills:** `roblox-ui`, `game-ui-ux`, `roblox-mobile-ui-perf` *(load `roblox-ui-fusion` ONLY if the project uses Fusion 0.3)*.
**Patterns:** `docs/ai/PATTERNS.md` Section 4.
**Steps:**
1. Follow tokens and `>= 44x44` px touch targets in `DESIGN.md`; set `CoreUISafeInsets`.
2. Implement **Tap-to-Select -> Tap-to-Socket** with valid socket highlights.
3. Pull all text from `LocalizationStrings.lua` and keep technical tooltips concise.
**Output Checklist:** Playable on 720p touch without 3D drag; zero hardcoded UI strings.

## SOP-07: Blender Low-Poly Asset & Studio Import
**Trigger:** Modeling or optimizing 3D hardware parts, tools, or workshop environment via Blender MCP.
**Skills:** `blender-lowpoly-mcp`, `roblox-studio-workflow` *(optional extended: `create-game-assets`, `game-feel`, `camera-systems`, `audio-design`)*.
**Steps:**
1. Check remaining triangle budget (`<= 15,000` tris total active bench).
2. Model clean stylized low-poly silhouette; apply transforms (`Ctrl+A`); place origin at exact snap anchor.
3. Keep textures `256x256`–`512x512` px; disable `CastShadow` on small screws/cables/pins.
**Output Checklist:** Asset fits socket pivot accurately; poly/draw-call/texture budgets respected.

## SOP-08: DataStore Persistence & Schema Migration
**Trigger:** Saving/loading player profiles, progression, or dynamic teacher configs.
**Skills:** `roblox-data`, `roblox-monetization-datastore`, `roblox-dev`.
**Patterns:** `docs/ai/PATTERNS.md` Section 5.
**Steps:**
1. Use `UpdateAsync` under key `User_{UserId}` with `schema_version = 1`.
2. Wrap calls in `pcall` with retry/backoff; save on milestone, periodic interval, `PlayerRemoving`, and `BindToClose`.
3. Never write Pass or Trial ownership status into `DataStore`.
**Output Checklist:** Rejoin preserves progress; zero `SetAsync` calls on player profiles.

## SOP-09: Monetization, Pass Free Trial & Classroom Mode
**Trigger:** Implementing Pro Lab Pass, Pass Free Trial gating, or B2S Reserved Server classroom sessions.
**Skills:** `roblox-monetization-datastore`, `roblox-policy-compliance`, `roblox-data` *(optional extended: `roblox-security-economy`, `roblox-simulator-economy`)*.
**Patterns:** `docs/ai/PATTERNS.md` Section 6.
**Steps:**
1. Gate Pro play access with live `GetPassOwnershipAsync(player, passId).Active`; gate permanent unlocks/saves with `.Owned`.
2. Connect `PromptGamePassPurchaseFinished` and re-verify `.Owned` inside the handler.
3. Keep Classroom Mode strictly on Free content via `TeleportOptions.ReservedServerId` + `MemoryStoreHashMap` (3h TTL) + `Config_Teachers_v1`.
**Output Checklist:** Trial ends cleanly with zero cached access; full Roblox policy compliance.

## SOP-10: Performance Profiling & Mobile Optimization
**Trigger:** Before Checkpoint #1, closed playtest, or public release.
**Skills:** `luau-performance`, `roblox-mobile-ui-perf` *(optional extended: `roblox-performance-optimization`)*.
**Steps:**
1. Audit MicroProfiler, Developer Console (`F9` Memory & Scripts), draw calls, and triangle counts.
2. Verify `StreamingEnabled`, `CastShadow = false` on small parts, and throttled telemetry loops.
3. Run a 10-minute session on a 3–4 GB RAM Android phone verifying flat memory across restarts.
**Output Checklist:** Stable 60 FPS; zero connection leaks.

## SOP-11: Analytics & Validation Instrumentation
**Trigger:** Adding funnel, progression, or custom diagnostic telemetry.
**Skills:** `roblox-analytics-instrumentation`.
**Patterns:** `docs/ai/PATTERNS.md` Section 8.
**Steps:**
1. Log progression start/complete/fail per scenario and custom events for SOP violations (`FATAL`, `MAJOR`, `MINOR`, `FAILED_EXAM`).
2. Log funnel steps for Free Trial -> Purchase.
3. Confirm zero PII in any custom field.
**Output Checklist:** Events fire once per transition and appear in Creator Hub.

## SOP-12: Debugging (Server & Client)
**Trigger:** Fixing a bug, replication mismatch, or nil error.
**Skills:** `roblox-studio-workflow`, `roblox-dev` *(optional extended: `roblox-debugging-bugfix`)*.
**Steps:**
1. Reproduce with exact steps and capture Output logs from **both** Server and Client views.
2. Identify root cause before patching; avoid speculative rewrites.
3. Add a guard or Lune unit test preventing regression.
**Output Checklist:** Root cause verified; clean Output on server and client.

## SOP-13: Refactoring & Third-Party Asset Audits
**Trigger:** Cleaning technical debt or inspecting Creator Store models/plugins.
**Skills:** `luau-expert`, `roblox-dev` *(optional extended: `roblox-creator-store-security-audit`)*.
**Steps:**
1. Follow `docs/ai/INTEGRATION_POLICY.md`: refactor only scoped files while preserving public contracts.
2. Run `stylua --check`, `selene`, and playtest after each small commit.
**Output Checklist:** Zero behavioral regressions; strict typing preserved.

## SOP-14: Playtesting, QA & Cohort Readiness
**Trigger:** Preparing for closed SMK cohort tests (Batch 1 / Batch 2) or demo days.
**Skills:** `roblox-playtest-qa`, `roblox-mobile-playtest`, `roblox-studio-workflow`.
**Steps:**
1. Confirm school/parent consent and lab/mobile fallback plan.
2. Run a 2-client local server test in Studio (concurrent joins, resets, leaves, Exam Instant Fail, retry).
3. Verify UI disclaimer (`UI_DISCLAIMER_NOT_CERT`) and every tooltip/error string.
**Output Checklist:** All scenarios in active batch pass end-to-end; QA report ready.

## SOP-15: Toolchain, Git & CI Verification
**Trigger:** Before committing, opening a PR, or updating Rojo/Rokit configs.
**Skills:** `roblox-toolchain`.
**Steps:**
1. Run `python tools/validator_otomatis_tahap_1.py ...` if `data/` changed.
2. Run `python scripts/validate-toolkit-skills.py` if `.claude/skills/` changed.
3. Run `stylua --check src`, `selene src`, and `rojo build default.project.json -o build/test.rbxl`.
**Output Checklist:** All CI checks green locally and on GitHub Actions.

## SOP-16: Release, Bridge A & Post-Launch Operations
**Trigger:** Deploying a milestone build or connecting `Bridge A` (Web -> Roblox).
**Skills:** `roblox-cloud`, `roblox-policy-compliance` *(optional extended: `roblox-release-operations`)*.
**Steps:**
1. Verify Roblox Secrets (`VICITECH_BRIDGE_SECRET`) and `HttpService` settings in Creator Hub.
2. Test `VT-XXXX` happy path, expired code, one-time burn, and 5-failure lockout.
3. Update `docs/ROADMAP.md` DoD checkboxes and `CHANGELOG.md`.
**Output Checklist:** End-to-end Web -> Roblox build spawn verified; rollback place version recorded.
