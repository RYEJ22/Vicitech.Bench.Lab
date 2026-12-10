---
name: roblox-mobile-ui-perf
description: Build 60 FPS Roblox UI and interactions optimized for low-end Android phones (3-4 GB RAM, 720p) and desktop. Use when designing HUDs, touch controls (Tap-to-Socket), tooltips, StreamingEnabled, or profiling draw calls and memory.
---

# Roblox Mobile-First UI & 60 FPS Performance

Design for a 3–4 GB RAM, 720p Android phone first; desktop benefits automatically.

## Touch Controls & HUD Rules
1. **Tap-to-Select -> Tap-to-Socket:** Never require 3D drag-and-drop on touchscreens. Tapping an item highlights valid target sockets; tapping a highlighted socket sends the snap request to the server.
2. **Touch Targets:** Keep all interactive buttons >= `44x44` px using `UDim2.fromScale`, `UIAspectRatioConstraint`, and `UISizeConstraint`.
3. **Safe Insets:** Set `ScreenGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets` so HUD elements never collide with the Roblox TopBar or mobile thumbstick.
4. **Tooltips & Localization:** Render all UI strings via `LocalizationStrings` keys; provide concise tap/hover tooltips for English technical terms.
5. **Throttled Telemetry:** Update diagnostic/telemetry UI at `2–4 Hz` (or event-driven), never re-layout every `RenderStepped` frame.

## 3D Scene Budgets
- `Workspace.StreamingEnabled = true` with tuned `StreamOutBehavior`.
- Scene geometry: `<= 15,000` triangles per active workbench scene.
- Rendering: `< 150` draw calls and `< 150 MB` texture memory (`256x256`–`512x512` px textures).
- Disable `CastShadow` on small screws, cables, pins, and decals.

## Verification Checklist
- [ ] Full gameplay loop tested in Studio mobile emulator (720p) without drag-and-drop.
- [ ] No UI overlap with TopBar/thumbstick; buttons >= `44x44` px.
- [ ] MicroProfiler & `F9` console show flat memory across repeated scenario restarts.
