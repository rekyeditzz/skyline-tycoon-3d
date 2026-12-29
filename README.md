# Skyline Tycoon 3D (Godot 4.3)

A 3D Idle Tycoon starter project built in **Godot 4.3**, pre-configured with PBR lighting, golden-hour shadows, glow/bloom, animated 3D tier-based buildings, offline earnings, managers, prestige, and **GitHub Actions** automated exports for **Web (HTML5)** and **Android APK**.

## Project Structure

- `project.godot` — Godot 4.3 project settings (Mobile renderer, MSAA 3D, portrait 1080×1920)
- `autoload/GameManager.gd` — Economy, upgrades, milestone 2× bonuses, managers, prestige, offline earnings, auto-save (`user://skyline_tycoon_save.json`)
- `scenes/Main.tscn` — 3D scene with `ProceduralSkyMaterial`, ACES tonemap, bloom, fog, shadows, orbit camera, and HUD
- `scripts/Main.gd` — Procedural island, roads, trees, animated loop traffic, orbit/zoom camera, raycast tapping
- `scripts/Building3D.gd` — Multi-tier glowing 3D buildings with elastic bounce animations and GPU coin particles
- `scripts/HUD.gd` — Dark-glass mobile UI with Build / Managers / Prestige tabs, floating cash popups, combo badge, and Welcome Back offline modal
- `export_presets.cfg` — Ready-to-run Web and Android export presets
- `.github/workflows/build.yml` — GitHub Actions CI build workflow

## Push to GitHub & Build Automatically

1. Create a new repository on GitHub (e.g., `skyline-tycoon-3d`).
2. Upload/push this entire folder to the `main` branch.
   - Make sure the hidden `.github/workflows/build.yml` and `.gitignore` files are included.
3. Go to your repo's **Actions** tab on GitHub.
4. Once **Build Skyline Tycoon 3D** finishes, download:
   - `skyline-tycoon-3d-web` (host on GitHub Pages / Netlify)
   - `skyline-tycoon-3d-android-apk` (install directly on Android)

## Upgrading to High-Poly 3D Models

To replace the procedural placeholder buildings with AAA/high-poly models:
1. Drop your `.glb` / `.gltf` models (from Blender or Sketchfab) into `res://assets/models/`.
2. Open `scripts/Building3D.gd` and instance your `.glb` scene inside `_tower_root` (keeping the hitbox and particle emitter untouched).
3. On desktop PC builds, switch `rendering/renderer/rendering_method` in `project.godot` from `"mobile"` to `"forward_plus"` for SDFGI global illumination and volumetric fog.
