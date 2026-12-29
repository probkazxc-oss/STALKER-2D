# STALKER-2D: architecture and milestones

## Engine and target

- Godot 4.8 stable, GDScript.
- Android-first, landscape orientation.
- 2D top-down camera and a 480x270 logical viewport.
- GL Compatibility renderer for broad mobile device support.
- Pixel-aligned art direction; avoid smoothing and sub-pixel sprite movement.

## Current playable foundation

- A deterministic code-drawn Zone location with a damaged service road.
- A controllable player character, keyboard input for editor testing and a virtual touch joystick.
- Camera limits aligned to the 960x540 world.
- Physical world boundaries, solid debris and three enterable ruins with doorway gaps.
- Static collision is created once when the world enters the scene tree.
- Ground detail is sparse and deterministic; the world is drawn by one CanvasItem instead of thousands of individual scene nodes.
- A reusable health component tracks current and maximum health, emits change/death signals, supports damage, healing and reset.
- Player movement stops at zero health; an explicit respawn method restores health and movement.
- A compact, non-interactive HUD observes health state and displays the current HP bar.

The environment and character are still original code-drawn placeholders, not final production sprite sheets. They validate scale, collision, camera behavior, input and the first location layout before dedicated art production.

## Planned architecture

- scenes/: gameplay, menus, inventory and location scenes.
- scripts/player/: movement, interaction and player state.
- scripts/world/: map composition, props, navigation and encounter spawning.
- scripts/systems/: inventory, equipment, health, radiation, weather, time and save data.
- scripts/ui/: touch controls, PDA, HUD, dialogs and settings.
- assets/: original sprite sheets, tilesets, audio and fonts.

Systems should communicate through small, explicit interfaces or Godot signals. Keep rendering separate from gameplay state. Avoid per-frame allocations and avoid processing distant entities when they are not relevant.

## Milestones

1. Foundation: project import, main-scene startup, player movement and touch joystick. Desktop/device input still needs manual verification.
2. First location: collision boundaries, ruin walls and doorways, solid debris, deterministic ground details and camera limits. Automated headless regression tests cover collision counts, map boundaries, wall blocking and doorway access.
3. Survival loop, stage 1: health component, damage/healing API, death state, respawn hook and health HUD. Automated regression tests cover health transitions and existing world collision behavior. Damage sources, consumable items, inventory and persistence are subsequent stages.
4. Combat: weapons, projectiles/hitscan, enemy AI and damage feedback.
5. Zone systems: anomalies, artifacts, radiation, mutants, weather and day/night.
6. Content: NPCs, traders, factions, quests and multiple locations.
7. Mobile hardening: device profiling, memory budgets, battery use, input/UI scaling.
8. Local co-op research and implementation: only after the single-player simulation is stable; test on two physical Android devices connected through a hotspot.

## Quality gates

- Every milestone must have a reproducible test.
- A successful editor import is not the same as an Android APK build.
- A headless collision test is not a substitute for checking movement and rendering on a physical Android device.
- An APK build is not the same as a successful on-device test.
- Local co-op is not considered complete until two physical devices complete a real session.
- Do not use proprietary S.T.A.L.K.E.R. game assets; create original assets with a compatible atmosphere.
