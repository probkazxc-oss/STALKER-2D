# STALKER-2D: architecture and milestones

## Engine and target

- Godot 4.8 stable, GDScript.
- Android-first, landscape orientation.
- 2D top-down camera and a 480x270 logical viewport.
- GL Compatibility renderer for broad support on Android.
- Pixel-aligned art direction; avoid smoothing and sub-pixel sprite movement.

## Current playable foundation

- Deterministic code-drawn Zone location with a damaged service road.
- Controllable player, keyboard input for editor testing and virtual touch joystick.
- Camera limits aligned to the 960x540 world.
- Physical world boundaries, solid debris and three enterable ruins with doorway gaps.
- Static collision is created once when the world enters the scene tree.
- Ground detail is sparse and deterministic; the world is drawn by one CanvasItem.
- Reusable health component with damage, healing, death and reset signals.
- Player movement stops at zero health; explicit respawn restores health and movement.
- Compact health HUD observes the player's health state.
- One bandit NPC with a finite-state AI: patrol, suspicion, investigation, chase, search and return.
- Bandit vision uses range, field-of-view angle and a physics ray, so solid walls block sight while doorways remain visible.
- Lost targets are remembered only at their last seen position. After a grace period the bandit searches that location, then returns to its patrol route.
- Noise can be reported through `notify_noise(position, loudness)`; nearby bandits become suspicious and investigate the source.
- Player footsteps emit low-intensity noise every 0.72 seconds while moving. Walls block sight but do not block sound, so hiding nearby still requires attention to movement noise.
- The search timer starts only after the bandit reaches the last known position; it then searches briefly before returning to patrol.
- AI perception is sampled every 0.12 seconds; movement remains physics-driven. Local steering probes help avoid nearby solid obstacles without a navigation server.

The environment and characters are still original code-drawn placeholders, not final production sprite sheets.

## Architecture notes

- Keep gameplay state separate from drawing.
- Use small explicit APIs and signals between systems.
- Avoid per-frame allocations and avoid processing distant entities when they are not relevant.
- When weapons are implemented, firing and loud movement should notify nearby bandits through their `bandits` group and `notify_noise` method.
- Current steering is local obstacle avoidance, not a full pathfinding solution. Complex multi-room navigation will need a baked navigation map or waypoint graph before larger encounters are added.

## Milestones

1. Foundation: project import, main-scene startup, player movement and touch joystick.
2. First location: collision boundaries, ruin walls and doorways, solid debris, deterministic ground details and camera limits.
3. Survival loop, stage 1: health component, damage/healing API, death state, respawn hook and health HUD.
4. Enemy awareness: patrol, field-of-view and wall occlusion, noise investigation, finite pursuit, search and return. Automated tests cover visibility, wall/doorway occlusion and state transitions.
5. Combat: weapons, projectiles/hitscan, enemy attacks and damage feedback.
6. Zone systems: anomalies, artifacts, radiation, weather and day/night.
7. Content: mutants, traders, factions, quests and multiple locations.
8. Mobile hardening and local co-op: profile on device; test Wi-Fi co-op on two physical Android devices through a hotspot.

## Quality gates

- Every milestone must have a reproducible test.
- A successful editor import is not the same as an Android APK build.
- A headless test is not a substitute for checking movement and rendering on a physical Android device.
- An APK build is not the same as a successful on-device test.
- Local co-op is not complete until two physical devices complete a real session.
- Do not use proprietary S.T.A.L.K.E.R. game assets; create original assets with a compatible atmosphere.
