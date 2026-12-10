---
name: blender-lowpoly-mcp
description: Create, optimize, and export stylized low-poly 3D assets for Roblox Studio using Blender and Blender MCP. Use when modeling PC hardware components, workshop props, diagnostic tools, or preparing meshes for low-end mobile performance.
---

# Blender Low-Poly & MCP Asset Workflow (Roblox)

Produce clean, readable stylized industrial-cartoonist hardware assets that hit 60 FPS on 3–4 GB RAM Android phones.

## Modeling Budgets & Conventions
1. **Triangle Budget:** Keep the entire active workbench scene `<= 15,000` tris:
   - Small components (RAM stick, NVMe SSD, cables, screws): `50–250` tris each.
   - Medium components (CPU, Cooler, PSU, Fan, Multimeter, POST Card): `300–900` tris each.
   - Hero assemblies (Case shell, Motherboard, GPU, Workbench): `1,000–2,500` tris each.
2. **Silhouette First:** Favor bold chamfers and clear color blocking over dense bevels or Subdivision Surface modifiers.
3. **Snap Pivot / Origin:** Set each object's origin (`Object -> Set Origin`) to its exact mechanical mount/socket point before export so `Tap-to-Socket` CFrame alignment is exact.
4. **Apply Transforms:** Always apply Scale and Rotation (`Ctrl+A`) so scale is `(1, 1, 1)` and normals face outward (`Recalculate Outside`).
5. **Textures:** Keep baked/painted textures `256x256`–`512x512` px; reuse shared palette/atlas materials to stay `< 150` draw calls and `< 150 MB` texture memory.

## Naming & Studio Import Checklist
- Naming: `Mesh_<Category>_<ComponentId>` (e.g., `Mesh_GPU_rx6600_8gb`).
- Export FBX/GLB with `Scale = 0.01` (or verified Roblox stud scale: 1 stud = 0.28 m).
- In Roblox Studio: anchor workbench static parts, set `CastShadow = false` on small parts/cables, set `CollisionFidelity = Box` (or `Hull`) for non-walkable bench parts to save physics cost.
