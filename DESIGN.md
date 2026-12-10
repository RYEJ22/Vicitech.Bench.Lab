# DESIGN: ViciTech Bench Lab

Single source of truth for visual style, 3D asset budgets, HUD tokens, and mobile touch UX.

## Visual Direction
- **Theme:** Minimalis Kartunis Pixel / Stylized Industrial Workshop (oranye-gelap, garis tegas, monitor diagnostik hijau-oranye).
- **Mood & Silhouette:** Siluet perangkat keras PC dan alat ukur yang tegas, bersih, dan langsung terbaca pada layar HP 720p; hindari detail mikro berisik, permukaan gelap-di-atas-gelap tanpa *rim highlight*, dan teks berkontras rendah.

## Color Tokens (HUD & World Accents)
| Token | Hex | Color3.fromRGB / Use |
|---|---|---|
| surface | #141619 | `Color3.fromRGB(20, 22, 25)` — Panel background / workbench dark base |
| surface-alt | #1E2228 | `Color3.fromRGB(30, 34, 40)` — Elevated cards, tool tray, tooltips |
| ink | #F4F1EA | `Color3.fromRGB(244, 241, 234)` — Primary HUD text |
| ink-muted | #A3ABB8 | `Color3.fromRGB(163, 171, 184)` — Secondary labels (>= 4.5:1 contrast on `#141619`) |
| border | #2E343E | `Color3.fromRGB(46, 52, 62)` — Panel dividers and outlines |
| accent | #F97316 | `Color3.fromRGB(249, 115, 22)` — Primary CTA, active socket highlight, ViciTech orange |
| success | #22C55E | `Color3.fromRGB(34, 197, 94)` — QC Pass, valid socket snap, nominal telemetry |
| warning | #F59E0B | `Color3.fromRGB(245, 158, 11)` — Minor/Major SOP alert, caution state |
| danger | #EF4444 | `Color3.fromRGB(239, 68, 68)` — Fatal SOP violation, live-PSU ESD danger, Exam fail |

## 3D Asset & Performance Budgets (Low-End Mobile Reference: 3-4 GB RAM, 720p)
- **Scene triangle budget:** <= 15.000 tris per bench scene
- **Draw calls:** < 150 draw calls
- **Texture memory:** < 150 MB (tekstur aset 256x256 - 512x512 px)
- **Shadows:** Disable `CastShadow` on small screws, cables, pins, and decorative props.
- **Streaming:** `Workspace.StreamingEnabled = true` with tuned `StreamOutBehavior`.
- **Blender MCP export rules:** Apply scale/rotation (`Ctrl+A`), set clean pivot/origin at the snap anchor point, triangulate cleanly without excessive subdivision, name meshes consistently (`Mesh_<Category>_<ComponentId>`).

## Dual-Mode Controls (Desktop + Mobile Touch)
- **Desktop:** Click-to-select / Click-to-snap from bench camera with smooth orbital rotation.
- **Mobile Touch (Mandatory):** **Tap-to-Select -> Tap-to-Socket** (no mandatory 3D drag-and-drop on touchscreens). Valid sockets highlight clearly on tap.
- **Touch targets:** All interactive `TextButton`/`ImageButton` controls >= `44x44` px scaled cleanly via `UDim2.fromScale` + `UIAspectRatioConstraint` + `UISizeConstraint`.
- **Safe Area:** Keep all HUD elements clear of Roblox TopBar and mobile thumbsticks (`ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets`).

## Feedback & Juice
- **Audio & Visual Cues:** Distinct click/snap sound on valid fit, warning buzz + spark FX on unsafe live-power interaction, clear educational toast explaining *why* an action failed using `LocalizationStrings.lua`.
- **Motion:** Use `TweenService` for smooth snap transitions (`0.12s - 0.22s`, `Quad`/`Quint` Out); never block input loops with `task.wait()` inside UI callbacks.
