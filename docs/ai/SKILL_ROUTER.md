# SKILL_ROUTER: Unified Skill Map & Conflict Precedence

This toolkit merges curated Roblox & GameDev skills from **5 repositories** into one conflict-free hierarchy. Never bulk-read all skills at once; load **only** the 1–3 skills that match your active task.

## 1. Conflict Resolution & Precedence Order (Highest -> Lowest)
When two documents give competing advice, the higher tier ALWAYS wins:

1. **Project Locks (Highest):** `docs/ai/CORE_CONTEXT.md`, `docs/ai/CODING_STANDARDS.md`, `DESIGN.md`, and project-specific skills (`vicitech-data-pipeline`, `vicitech-sop-architecture`).
   - *Example:* Rojo + Git own Luau scripts and JSON/CSV data; Pro Pass/Free Trial ownership is never cached in `DataStoreService`.
2. **Codebase Integration Policy:** `docs/ai/INTEGRATION_POLICY.md` (`.claude/shared/integration-policy.md`).
   - *Rule:* Never rewrite untouched working code; repo formatter/linter configs (`stylua.toml`, `selene.toml`, `.luaurc`) override generic skill style preferences.
3. **Domain Engineering Skills (Core Tier):** `luau-expert`, `luau-performance`, `roblox-dev`, `roblox-networking`, `roblox-data`, `roblox-cloud`, `roblox-ui`, `roblox-ui-fusion`, `roblox-toolchain`, `roblox-studio-workflow`, `roblox-api`, `roblox-mobile-ui-perf`, `roblox-monetization-datastore`, `blender-lowpoly-mcp`.
4. **Operational & Craft Playbooks (Core QA + Extended Tier):** `game-ui-ux`, `roblox-analytics-instrumentation`, `roblox-policy-compliance`, `roblox-playtest-qa`, `roblox-mobile-playtest`, plus optional extended skills.

## 2. How Upstream Collisions & Bugs Were Resolved
| Issue | Resolution in Toolkit v2.0 |
|---|---|
| `roblox-networking` *(awesome-gamedev vs. luau-skills)* | Kept `awesome-gamedev` `roblox-networking` (actionable anti-exploit + multi-client validation) and merged `luau-skills`' 8 official docs into `roblox-networking/references/luau-docs/`. |
| `roblox-ui` *(awesome-gamedev vs. afrxo Fusion 0.3)* | Kept `awesome-gamedev` as `roblox-ui` (vanilla `ScreenGui`, `UDim2`, safe areas, touch) and renamed `afrxo` to **`roblox-ui-fusion`** (Fusion 0.3 reactive UI + deep `GuiObject` primitives). |
| `roblox-studio-workflow` *(awesome-gamedev vs. AshExplained)* | Kept `awesome-gamedev` (Rojo-safe source-of-truth workflow) and added AshExplained's MCP boot sequence in `references/mcp-session-boot.md` (reconciled with Git/Rojo). |
| `roblox-cloud/SKILL.md` UTF-8 BOM bug | Stripped leading `\xef\xbb\xbf` BOM so strict YAML frontmatter parsers in Claude Code, Cursor, Codex, and Copilot load it cleanly. |
| Overlapping Luau/Data clones | Standardized on `luau-expert` + `luau-performance` and `roblox-data` + `roblox-monetization-datastore`, dropping redundant clones. |

## 3. Task-to-Skill Routing Table

### Tier 1 — Core Skills (Always Installed — 19 Skills)
| Task / Problem | Load These Skill(s) |
|---|---|
| Strict Luau typing, generics, type functions, remote type-narrowing | `luau-expert` |
| Luau hot-loop optimization, memory allocations, MicroProfiler | `luau-performance` |
| Roblox engine lifecycle, services, connections, streaming, buffers, Parallel Luau | `roblox-dev`, `roblox-api` |
| Rojo, Rokit, StyLua, Selene, Wally/Pesde, `luau-lsp`, CI | `roblox-toolchain` |
| `RemoteEvent`/`RemoteFunction`, anti-exploit, rate limits, replication | `roblox-networking` |
| `DataStoreService` (`UpdateAsync`), `MemoryStoreService`, `MessagingService` | `roblox-data`, `roblox-monetization-datastore` |
| Gamepass (`GetPassOwnershipAsync`), Pass Free Trials, Classroom Reserved Servers | `roblox-monetization-datastore`, `roblox-policy-compliance` |
| `HttpService`, Open Cloud API, Roblox Secrets, Web <-> Roblox bridge | `roblox-cloud` |
| Vanilla `ScreenGui`, HUD, safe areas, responsive touch (`Tap-to-Socket`) | `roblox-ui`, `game-ui-ux`, `roblox-mobile-ui-perf` |
| Reactive UI built with **Fusion 0.3** | `roblox-ui-fusion` |
| Live Roblox Studio MCP editing, Rojo sync safety, playtest proof | `roblox-studio-workflow` |
| Blender MCP low-poly 3D assets, pivots, poly/texture budgets | `blender-lowpoly-mcp` |
| `AnalyticsService` progression, funnels, custom telemetry | `roblox-analytics-instrumentation` |
| Multi-client Studio QA & mobile phone playtest checklists | `roblox-playtest-qa`, `roblox-mobile-playtest` |

### Tier 2 — Project Override Skills (`--with-vicitech-skills` — 2 Skills)
| Task / Problem | Load These Skill(s) |
|---|---|
| Editing JSON/CSV schemas, running Python validator, exporting `.lua` | `vicitech-data-pipeline` |
| SOP state rules, Multimeter `0.00V`, red herrings, `checked_targets`, Exam mode | `vicitech-sop-architecture` |

### Tier 3 — Optional Extended Skills (`--with-extended-skills` — 11 Skills)
| Task / Problem | Load These Skill(s) |
|---|---|
| Juice, snappy feedback, camera framing, SFX/audio | `game-feel`, `camera-systems`, `audio-design` |
| Art direction brief, asset manifests, 3D/raster pipeline | `create-game-assets` |
| Simulator progression math & economy security | `roblox-simulator-economy`, `roblox-security-economy` |
| Deep debugging, localization/a11y, Roblox perf tuning, release ops | `roblox-debugging-bugfix`, `roblox-localization-accessibility`, `roblox-performance-optimization`, `roblox-release-operations` |
| Auditing free models / Creator Store plugins for backdoors | `roblox-creator-store-security-audit` |
