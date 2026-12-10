---
name: vicitech-data-pipeline
description: Enforce ViciTech Bench Lab's Single Source of Truth data pipeline (data_schema_master.json + CSVs -> Python validator -> auto-generated Luau ModuleScripts). Use whenever adding or modifying components, base builds, SOP rules, root causes, scenarios, or Indonesian localization strings.
---

# ViciTech Bench Lab — Data Pipeline Skill

`data/data_schema_master.json` is the **Single Source of Truth** for all hardware schemas, base builds, action registries, global SOP rules, root causes, and validation rules.

## Non-Negotiable Rules
1. **Never edit generated `.lua` files by hand.** Files under `ReplicatedStorage/Data/` (`Components.lua`, `LocalizationStrings.lua`) and `ServerStorage/Data/` (`BaseBuilds.lua`, `ActionRegistry.lua`, `GlobalSOPRules.lua`, `RootCauses.lua`, `Scenarios.lua`) are generated strictly by `tools/validator_otomatis_tahap_1.py --export-luau`.
2. **Validate on every data change:** After editing `data/data_schema_master.json`, `data/scenarios_master_template.csv`, or `data/localization_id_template.csv`, always run:
   ```bash
   # Strict mode (DoD Tahap 1 — requires all FREE_01..FREE_20):
   python tools/validator_otomatis_tahap_1.py \
     data/data_schema_master.json \
     data/scenarios_master_template.csv \
     data/localization_id_template.csv \
     --export-luau ./src

   # Draft mode (only while Content Curator is still filling rows):
   python tools/validator_otomatis_tahap_1.py \
     data/data_schema_master.json \
     data/scenarios_master_template.csv \
     data/localization_id_template.csv \
     --allow-partial --export-luau ./src
   ```
3. **CSV Hygiene (UTF-8):** Keep `.csv` extension (never `.md`), read/write UTF-8 (`utf-8-sig` handles Excel BOM), always prefix POST codes with `POST_` (`POST_00`, `POST_d6`, `POST_NONE`) so Google Sheets/Excel never turns `00` into `0`.
4. **Unified Mutation Grammar:** Use only `path=value` (`SET`) or `!installed_parts.<Slot>` (`DEL`) separated by `;`. Never invent ad-hoc keys outside `mutation_schema`.
5. **Unified Connector & Action Naming:** Always use `PCIe_6plus2pin` (not `PCIe_8pin`) and `CONNECT_DISPLAY` (not `MOVE_DISPLAY_TO_GPU`).
6. **Zero Token Leaks in Localization:** Never put raw internal tokens (`POST_00`, `POST_d6`, `ALL_NOMINAL`, `NONE`) or spoiler diagnosis answers inside player-facing titles/symptoms/feedback in `localization_id_template.csv`.
7. **Separated Readings:** Keep voltage values in `multimeter_readings` (`NONE`, `ALL_NOMINAL`, or `rail=volt`) and temperatures/wattage/display output strictly in `stress_test_readings`.

## Verification Checklist
- [ ] Validator returns exit code `0` with 0 errors.
- [ ] All 7 Luau `ModuleScript`s regenerated cleanly via `--export-luau`.
- [ ] `git diff` confirms zero manual drift between JSON/CSV and generated `.lua`.
