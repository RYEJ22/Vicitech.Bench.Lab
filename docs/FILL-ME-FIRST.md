# Fill Me First (GameDev Edition)

Fill the forms in this exact order before starting Phase 1.

## Markers

| Marker | Meaning | Who fills it |
|---|---|---|
| `{{KEY}}` | Project fact set once in `toolkit.config` | `setup.sh --config` |
| `[Bracketed text]` | A blank you fill by hand | You |
| `[TBD]` | A metric or date not confirmed yet (never guess) | You, later |

Check what is left anytime: `bash scripts/check-placeholders.sh --list`

## Steps

1. **`toolkit.config`** (before install). Copy `toolkit.config.example` (or use `presets/vicitech-bench-lab.config`), edit values, run `bash setup.sh --config ... --with-toolchain /path/to/repo`.
2. **`docs/ai/CORE_CONTEXT.md`**. Confirm your Roblox folder mounts, data pipeline paths, security boundaries (`ServerStorage` vs `ReplicatedStorage`), and project constraints.
3. **`PRODUCT.md`** and **`DESIGN.md`**. Lock the core loop, 3D triangle/texture budgets, color tokens, and mobile touch UX rules.
4. **`docs/ROADMAP.md`**. Fill phases, real calendar dates, team weekly capacity, checkpoints (Go/No-Go), and Cut Order.
5. **`docs/business/`** (optional for FIKSI / B2S / publisher pitch). Fill `GDD.md`, `PRD.md`, and `MONETIZATION_AND_METRICS.md`.
6. **Check and sync.** Run:
   ```bash
   bash scripts/check-placeholders.sh --list
   bash scripts/sync-ai-rules.sh
   ```
7. **Install Roblox toolchain** (if `--with-toolchain` was used):
   ```bash
   rokit install
   rojo sourcemap default.project.json --output sourcemap.json
   ```
