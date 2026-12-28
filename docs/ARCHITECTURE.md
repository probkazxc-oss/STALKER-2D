# STALKER-2D: architecture and milestones

## Engine and target

- Godot 4.8 stable, GDScript.
- Android-first, landscape orientation.
- 2D top-down camera and a 480x270 logical viewport.
- GL Compatibility renderer for broad mobile device support.
- Pixel-aligned art direction; avoid smoothing and sub-pixel sprite movement.

## Current prototype

The first slice is intentionally small:
- A deterministic placeholder Zone environment.
- A controllable player character.
- Keyboard controls for editor testing.
- A virtual joystick for touch-screen testing.
- A camera following the player.

The current environment and character are code-drawn placeholders, not final production art. They exist to validate scene scale, movement feel, camera behavior and touch input before creating sprite sheets.

## Planned architecture

- scenes/: gameplay, menus, inventory and location scenes.
- scripts/player/: movement, interaction and player state.
- scripts/world/: map composition, props, navigation and encounter spawning.
- scripts/systems/: inventory, equipment, health, radiation, weather, time and save data.
- scripts/ui/: touch controls, PDA, HUD, dialogs and settings.
- assets/: original sprite sheets, tilesets, audio and fonts.

Systems should communicate through small, explicit interfaces or Godot signals. Keep rendering separate from gameplay state. Avoid per-frame allocations and avoid processing distant entities when they are not relevant.

## Milestones

1. Foundation: project opens, player moves on desktop and touch joystick responds.
2. First location: collision, walls, enterable spaces, camera bounds and a coherent tile set.
3. Survival loop: health, ammunition, inventory, loot containers and save/load.
4. Combat: weapons, projectiles/hitscan, enemy AI and damage feedback.
5. Zone systems: anomalies, artifacts, radiation, mutants, weather and day/night.
6. Content: NPCs, traders, factions, quests and multiple locations.
7. Mobile hardening: device profiling, memory budgets, battery use, input/UI scaling.
8. Local co-op research and implementation: only after the single-player simulation is stable; test on two physical Android devices connected through a hotspot.

## Quality gates

- Every milestone must have a reproducible test.
- A successful editor import is not the same as an Android APK build.
- An APK build is not the same as a successful on-device test.
- Local co-op is not considered complete until two physical devices complete a real session.
- Do not use proprietary S.T.A.L.K.E.R. game assets; create original assets with a compatible atmosphere.
