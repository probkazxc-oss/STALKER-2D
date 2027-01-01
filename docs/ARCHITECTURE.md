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
- Tap-to-target combat: touch a bandit on the screen to aim at it and fire one round; repeated taps respect the weapon cooldown.
- Camera limits aligned to the 960x540 world.
- Physical world boundaries, solid debris and three enterable ruins with doorway gaps.
- Static collision is created once when the world enters the scene tree.
- Ground detail is sparse and deterministic; the world is drawn by one CanvasItem.
- Reusable health component with damage, healing, death and reset signals.
- Player movement stops at zero health; explicit respawn restores health and movement.
- Compact health HUD observes the player's health state.
- One bandit NPC with patrol, suspicion, investigation, chase, search, return and take-cover states.
- Bandit vision uses range, field-of-view angle and a physics ray, so solid walls block sight while doorways remain visible.
- Lost targets are remembered only at their last seen position. After a grace period the bandit searches that location, then returns to its patrol route.
- Noise can be reported through `notify_noise(position, loudness)`; nearby bandits become suspicious and investigate the source.
- Player footsteps emit low-intensity noise every 0.72 seconds while moving. Gunfire emits a high-loudness noise event that nearby bandits can investigate.
- Player firing uses physical Area2D projectiles. Projectiles collide with world geometry and bandits, but not the player.
- The player has a 12-round magazine, 48 starting reserve rounds (120-round reserve cap), timed reload, reload touch control and an ammo HUD.
- Selected enemies show a target reticle; tapping empty ground clears the target. Projectiles remain physical and are blocked by world geometry.
- Defeated bandits drop a small ammunition bundle. The player collects it by walking over it; pickups respect the reserve ammo cap.
- Muzzle flashes and impact sparks are drawn procedurally; bandits flash when hit and attempt to reach nearby positions occluded by world geometry.
- The bandit has its own health component, displays a compact health bar, returns fire only with a clear ray to the player, and is removed after lethal damage.
- Player and bandit attacks use separate collision layers; walls block projectile hits and enemy return fire.
- AI perception is sampled every 0.12 seconds; movement remains physics-driven. Local steering probes help avoid nearby solid obstacles without a navigation server.

The environment and characters are still original code-drawn placeholders, not final production sprite sheets.

## Architecture notes

- Keep gameplay state separate from drawing.
- Use small explicit APIs and signals between systems.
- Avoid per-frame allocations and avoid processing distant entities when they are not relevant.
- Weapon firing and loud movement notify nearby bandits through their `bandits` group and `notify_noise` method.
- Current steering is local obstacle avoidance, not a full pathfinding solution. Cover selection is a local eight-direction probe against static world collision, not a full tactical navigation system. Complex multi-room navigation will need a baked navigation map or waypoint graph before larger encounters are added.
- Android APK builds are isolated in a separate workflow. It runs only for a commit containing `[build-apk]` or a manual workflow dispatch; ordinary gameplay commits continue to run validation without producing APK artifacts.

## Milestones

1. Foundation: project import, main-scene startup, player movement and touch joystick.
2. First location: collision boundaries, ruin walls and doorways, solid debris, deterministic ground details and camera limits.
3. Survival loop, stage 1: health component, damage/healing API, death state, respawn hook and health HUD.
4. Enemy awareness: patrol, field-of-view and wall occlusion, noise investigation, finite pursuit, search and return. Automated tests cover visibility, wall/doorway occlusion and state transitions.
5. Combat, stage 1: tap-to-target firing, target feedback, magazine and reserve ammo, reload, physical projectiles, hit feedback, local cover seeking, bandit health and line-of-sight return fire. Automated tests cover targeting, cooldown, ammo, reload, wall collision, cover and death.
6. Loot, stage 1: bandits drop ammunition on death; proximity pickup transfers rounds into the capped reserve. Automated tests cover drop creation and collection.
7. Zone systems: anomalies, artifacts, radiation, weather and day/night.
8. Content: mutants, traders, factions, quests and multiple locations.
9. Mobile hardening and local co-op: profile on device; test Wi-Fi co-op on two physical Android devices through a hotspot.

## Quality gates

- Every milestone must have a reproducible test.
- A successful editor import is not the same as an Android APK build.
- A headless test is not a substitute for checking movement and rendering on a physical Android device.
- An APK build is not the same as a successful on-device test.
- Local co-op is not complete until two physical devices complete a real session.
- Do not use proprietary S.T.A.L.K.E.R. game assets; create original assets with a compatible atmosphere.
