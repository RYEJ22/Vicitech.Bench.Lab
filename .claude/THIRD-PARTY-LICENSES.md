# Third-Party Licenses & Attribution

This unified toolkit bundles curated Roblox & GameDev Agent Skills from four open-source repositories. Each upstream license is preserved below.

---

## 1. `afrxo/roblox-agent-skills` — MIT License
- **Copyright:** Copyright (c) 2026 afrxo
- **Included skills & docs:** `luau-expert`, `roblox-dev`, `roblox-toolchain`, `roblox-ui-fusion` *(folder & frontmatter renamed from `roblox-ui` to resolve collision with vanilla `roblox-ui`)*, and `shared/integration-policy.md`.
- **License:** MIT License.

## 2. `luumenlabs/luau-skills` — MIT License
- **Copyright:** Copyright (c) 2026 luumenlabs
- **Included skills & references:** `luau-performance`, `roblox-data`, `roblox-cloud` *(stripped leading UTF-8 BOM for strict YAML frontmatter parsers)*, `roblox-api`, and `roblox-networking/references/luau-docs/*`.
- **License:** MIT License.

## 3. `gamedev-skills/awesome-gamedev-agent-skills` — Apache License 2.0
- **Copyright:** Copyright 2026 Abhishek Barali and the awesome-gamedev-agent-skills contributors
- **Included skills:**
  - Core: `roblox-networking`, `roblox-ui`, `roblox-studio-workflow`, `game-ui-ux`
  - Extended (`--with-extended-skills`): `game-feel`, `camera-systems`, `audio-design`, `create-game-assets`, `roblox-simulator-economy`
- **Modifications:** Added `roblox-networking/references/luau-docs/` (from `luau-skills`) and `roblox-studio-workflow/references/mcp-session-boot.md` (Rojo-safe MCP session checklist). Original `SKILL.md` files preserved.
- **Upstream NOTICE:**
```text
awesome-gamedev-agent-skills
Copyright 2026 Abhishek Barali and the awesome-gamedev-agent-skills contributors

This product is licensed under the Apache License, Version 2.0 (see LICENSE).

All skills in this repository are original works. They were authored from primary
documentation (engine and framework docs, language references, and platform
specifications). Third-party sources and other skill collections were studied for
general patterns only; no text or code was copied from them.

Game engine, framework, and platform names referenced in this repository
(including but not limited to Godot, Unity, Unreal Engine, Phaser, PixiJS,
three.js, Babylon.js, Bevy, GameMaker, LÖVE, and MonoGame) are trademarks of
their respective owners and are used for identification and descriptive purposes
only. Their use does not imply any affiliation with or endorsement by those owners.
```

## 4. `AshExplained/roblox-skills` — MIT License
- **Copyright:** Copyright (c) 2026 AshExplained
- **Included skills:**
  - Core: `roblox-analytics-instrumentation`, `roblox-policy-compliance`, `roblox-playtest-qa`, `roblox-mobile-playtest`
  - Extended (`--with-extended-skills`): `roblox-debugging-bugfix`, `roblox-localization-accessibility`, `roblox-performance-optimization`, `roblox-security-economy`, `roblox-release-operations`, `roblox-creator-store-security-audit`
- **License:** MIT License.
