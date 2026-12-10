---
name: vicitech-sop-architecture
description: Lock ViciTech Bench Lab PRD v2.6 gameplay, safety, diagnostic, scoring, and monetization invariants. Use whenever implementing or auditing SOPValidator, Multimeter/POST/Stress Test logic, Exam vs Practice mode, red herrings, or Pro Lab Pass gating.
---

# ViciTech Bench Lab — SOP & Architecture Invariants (PRD v2.6)

Enforce these architectural locks in every server and client script.

## 1. Security & Storage Placement
- **Server-only (`ServerStorage/Data/`):** `Scenarios.lua`, `BaseBuilds.lua`, `ActionRegistry.lua`, `GlobalSOPRules.lua`, `RootCauses.lua`.
- **Client-visible (`ReplicatedStorage/Data/`):** `Components.lua`, `LocalizationStrings.lua` only.
- **Rate Limit:** Reject > 5 `RemoteEvent` actions/second per player.

## 2. State-Based SOP Validation (Not Fragile History)
- Evaluate all actions marked `internal = true` in `ActionRegistry` against **live session state at the exact instant of execution**:
  - `psu_switch_on == false` (else **FATAL -50**, `SOP_ERR_LIVE_PSU_TOUCH`)
  - `ac_cord_plugged == false` (else **FATAL -50**, `SOP_ERR_STANDBY_5VSB`)
- `BUILD_EMPTY_BENCH` always starts with `psu_switch_on = false` and `ac_cord_plugged = false` so assembly scenarios never trigger false FATAL penalties.
- Use `sequence_rules` only for true physical order (`INSTALL_STANDOFFS -> INSTALL_MOBO`, `APPLY_THERMAL_PASTE -> INSTALL_COOLER`, `REMOVE_COOLER_PLASTIC -> INSTALL_COOLER`, `PLUG_AC -> PSU_ON -> RUN_STRESS_TEST`).
- For `RootCauses`, evaluate non-rigid `required_actions` + `required_order_pairs` (never punish safe alternative cable unplug orders).

## 3. Diagnostic Rules & Anti-Double-Penalty
- **Multimeter `0.00V` Rule:** Server returns `diagnostic_readings.multimeter` **only when `psu_switch_on == true` AND `ac_cord_plugged == true`**. Otherwise always return `0.00V` on all rails.
- **Non-Stacking Penalty:** If replacing a healthy part matches `red_herring.wrong_action`, apply **only** the red herring `-10` penalty and `feedback_key` — skip generic `SOP_ERR_UNCHECKED_REPLACE`.
- **`checked_targets` Verification Map:** Mark `session.checked_targets[slot] = true` only when the player uses a valid tool for that category (PSU/cables -> Multimeter while powered; GPU/Display -> POST Card, Multimeter VCore, or Visual Inspect; RAM/Storage -> POST Card or Visual Inspect; CPU/Cooler/VRM -> Visual Inspect or Stress Test/ESP32 Probe).

## 4. Scoring, Modes & Assembly Scope
- Base score `100`, floor `0`, repeat penalties counted, pass threshold `>= 80` (1 FATAL `-50` intentionally prevents passing).
- **`PRACTICE`:** No time limit; FATAL shows educational feedback and lets player finish learning, though final status is `FAILED` until retried.
- **`EXAM`:** Time limit `300–600` seconds; any FATAL triggers immediate `FAILED_EXAM` (*Instant Fail*).
- **`PARTIAL` Assembly:** No power-on/POST test; verified when player clicks `UI_BTN_VERIFY_ASSEMBLY`. **`FULL` Assembly:** Requires power-on, `POST_00`, and passing Stress Test.
- Always show `UI_DISCLAIMER_NOT_CERT` on completion reports.

## 5. Monetization, Trial & Classroom Locks
- Never cache Pro Lab Pass (100 Robux) or Pass Free Trial status in `DataStoreService`.
- Query `GetPassOwnershipAsync(player, passId)` live (`.Active` to play, `.Owned` for permanent unlocks) and re-check `.Owned` in `PromptGamePassPurchaseFinished`.
- Classroom Mode (B2S) runs **20 Free scenarios only** in Reserved Servers with anonymous bench numbers; teacher allowlist lives in `Config_Teachers_v1` (zero teacher docs or student PII in Roblox).
