# CORE_CONTEXT: ViciTech Bench Lab

## Project Purpose
ViciTech Bench Lab: Simulator perakitan PC, diagnosa kerusakan hardware, dan kepatuhan SOP keselamatan bengkel berbasis Roblox untuk siswa SMK TKJ & magang service center.
- **Genre:** First-Person / Orbital Hardware Assembly, Diagnostics & Workshop Simulation
- **Target Platforms:** Roblox (Android, iOS, Windows, macOS)
- **End Goal:** Rilis v2.6 sebelum ASAT Genap (30 Mei 2027) dengan 20 skenario gratis, 20 skenario Pro (100 Robux), Classroom Mode B2S, dan Bridge A (Web -> Roblox)
- **Monetization:** Freemium: 20 Skenario Gratis + Pro Lab Pass (100 Robux, Pass Free Trial) + Classroom Mode B2S (20 Skenario Gratis)
- **Connected Web Ecosystem:** https://vic-itech-6qrs.vercel.app

## Visual Identity & Budgets (Details in `DESIGN.md`)
- **Theme:** Minimalis Kartunis Pixel / Stylized Industrial Workshop (oranye-gelap, garis tegas, monitor diagnostik hijau-oranye)
- **Tokens:** surface `#141619`, ink `#F4F1EA`, accent `#F97316`.
- **Performance Budgets:** 60 FPS (Android RAM 3-4 GB, 720p) | <= 15.000 tris per bench scene | < 150 draw calls | < 150 MB (tekstur aset 256x256 - 512x512 px).

## Tech Stack & Toolchain
- **Engine & Language:** Roblox Engine, Luau (`--!strict` via `.luaurc`).
- **Sync & Toolchain:** Rokit (`rokit.toml`), Rojo (`default.project.json` with `$ignoreUnknownInstances: true`), StyLua (`stylua.toml`), Selene (`selene.toml` with `std = "roblox"`), optional Lune (`lune`) for headless tests.
- **3D Pipeline:** Blender 5.x + Blender MCP (`ahujasid/mcp-for-blender`) exporting low-poly stylized assets.
- **Data Pipeline (Single Source of Truth):** Python 3 validator + Luau generator (`tools/validator_otomatis_tahap_1.py`) compiling `data/data_schema_master.json` + CSV sheets into `ModuleScript` files.
- **External Bridge (Optional / Phase 6):** `HttpService:RequestAsync` -> HTTPS Next.js/Supabase endpoint secured with Roblox Secrets (`pre-shared secret header`) and exponential backoff queue.

## Standard Repository Structure (Rojo-Managed)
```text
data/                                # Single Source of Truth (JSON schema + CSV master sheets)
  data_schema_master.json
  scenarios_master_template.csv
  localization_id_template.csv
tools/                               # Python validator & Luau exporter
  validator_otomatis_tahap_1.py
src/
  ReplicatedStorage/
    Data/                            # AUTO-GENERATED public catalogs (Components.lua, LocalizationStrings.lua)
    Shared/                          # Shared types, pure helper modules, Remotes definitions
  ServerStorage/
    Data/                            # AUTO-GENERATED secret/authoritative data (Scenarios, BaseBuilds, ActionRegistry, GlobalSOPRules, RootCauses)
    ServerModules/                   # Game logic modules (SOPValidator, SessionManager, DataStoreManager, MonetizationGuard)
  ServerScriptService/               # Server entrypoints (*.server.luau)
  StarterPlayer/
    StarterPlayerScripts/            # Client controllers (*.client.luau): TapToSocket, BenchCamera, HUDController
docs/
  ROADMAP.md                         # Single source for technical module status & DoD
  ai/                                # CORE_CONTEXT, CODING_STANDARDS, WORKFLOW_SKILLS, PATTERNS, SKILL_ROUTER, INTEGRATION_POLICY
  business/                          # GDD, PRD, Monetization plan
.claude/skills/                      # Canonical Agent Skills (mirrored to .agents/skills/ & .github/skills/)
.claude/shared/integration-policy.md # Shared non-rewrite & style-matching policy
```

## Security & Replication Boundary (Never Violate)
| Container | Visible to Client? | What Goes Here |
|---|---|---|
| `ServerStorage` | **NO** | Answers, `Scenarios`, `BaseBuilds`, `RootCauses`, `GlobalSOPRules`, `ActionRegistry`, server business logic, private configs |
| `ServerScriptService` | **NO** | Server entry scripts, `RemoteEvent` handlers, `HttpService` bridge, `DataStoreService`, `MarketplaceService` checks |
| `ReplicatedStorage` | **YES** | Public `Components` specs, `LocalizationStrings`, `RemoteEvent`/`RemoteFunction` instances, pure shared types |
| `StarterPlayerScripts` | **YES** | Input handling (`Tap-to-Socket`, desktop camera), UI rendering, audio/VFX playback — **zero authoritative scoring** |

## Architectural Constraints (Never Violate)
1. **Server-Authoritative Always:** Never trust client payloads, scores, timer completion, or unlock flags. Validate every `RemoteEvent` argument with runtime `typeof` checks and enforce a per-player rate limit (`<= 5 actions/sec`).
2. **Zero Answer Leaks:** Keep scenario faults, root causes, and diagnostic readings exclusively in `ServerStorage`. Send a diagnostic reading to the client *only* when the server verifies the player probed that target.
3. **Single Source of Truth Data:** Never hand-edit auto-generated `.lua` files inside `*/Data/`. Edit `data/data_schema_master.json` or CSVs, then run the Python validator + `--export-luau`.
4. **State-Based Safety Validation:** Evaluate hardware safety rules against live session state (`psu_switch_on == false` and `ac_cord_plugged == false`), not fragile one-time action histories.
5. **No Pass/Trial Caching:** Never store Gamepass or Pass Free Trial ownership in `DataStoreService` or assume it stays true for a whole session; query `MarketplaceService:GetPassOwnershipAsync` on access and re-check `.Owned` inside `PromptGamePassPurchaseFinished`.
6. **DataStore Safety:** Always use `UpdateAsync` (never `SetAsync`) with `schema_version`, periodic autosave, `PlayerRemoving`, and `game:BindToClose`.
7. **Mobile-First Controls & 60 FPS:** Every core interaction must work via **Tap-to-Select -> Tap-to-Socket** on touchscreens without mandatory 3D drag. Stay inside `<= 15.000 tris per bench scene`, `< 150 draw calls`, and `< 150 MB (tekstur aset 256x256 - 512x512 px)`.
8. **Localization & Honesty:** All UI text in Bahasa Indonesia (istilah teknis hardware tetap Bahasa Inggris + tooltip) via `LocalizationStrings` keys; never leak raw internal tokens. Clearly label practice records as non-official simulation reports.
9. **Privacy (UU PDP / COPPA):** Never store student PII (real name, email, NIK) or teacher verification documents inside Roblox DataStores.
10. **Integration Policy & Precedence:** Follow `docs/ai/INTEGRATION_POLICY.md` (do not rewrite untouched working code) and `docs/ai/SKILL_ROUTER.md` (project locks override generic upstream skills).

## How to Start Work
1. Read this file, `CODING_STANDARDS.md`, and only the active module in `docs/ROADMAP.md`.
2. Check `docs/ai/SKILL_ROUTER.md` and load **only** the 1–3 `SKILL.md` files needed for the active SOP.
3. Present a brief implementation plan before writing code, then run static checks (`stylua --check`, `selene`, validator) before reporting done.
