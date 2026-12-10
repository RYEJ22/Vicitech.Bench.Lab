# Studio MCP Session Boot Checklist (Synchronized with Rojo)

Use this checklist at the start of any live Roblox Studio MCP session (adapted from `AshExplained/roblox-skills`, reconciled with Rojo Git ownership):

1. Run `list_roblox_studios` first to identify active Studio instances.
2. If more than one Studio window is open, call `set_active_studio` before editing.
3. Run `get_studio_state` to confirm Edit vs. Play mode and available DataModel contexts.
4. **Source-of-Truth Rule (Rojo + Studio Hybrid):**
   - **Scripts & generated Data (`src/`, `data/`):** Owned by Git + Rojo. Edit files on disk (or run the Python data pipeline) rather than making unsynced Studio-only script edits that Rojo will overwrite.
   - **3D Models, Bench Geometry, Lighting, Studio-only UI (`$ignoreUnknownInstances: true`):** Safe to inspect, adjust, and playtest live via Studio MCP.
5. After changes, run the right Playtest/Run mode via MCP, inspect both Server and Client Output logs, and report exact verification steps.
