# Breeze

A small, third-person exploration game set in a quiet, dreamy natural landscape. The environment is the main character: open meadows, distant hills, still water and small discoveries invite the player to slow down and wander.

## Creative direction

- Natural, dreamy atmosphere
- Muted greens, warm cream and sky blue
- Soft sunlight and atmospheric distance fog
- Rolling meadow, lake, trees, flowers, rocks and a standing-stone landmark
- Minimal interface and quiet environmental storytelling
- No combat, enemies, cities or complex architecture

## Built with

- Godot 4.3+
- GDScript
- Procedural 3D environment generation

## Run the project

1. Install Godot 4.3 or newer.
2. Clone or download this repository.
3. Open Godot Project Manager and choose **Import**.
4. Select the `project.godot` file.
5. Run the project with F6 or F5.

## Controls

| Input | Action |
| --- | --- |
| WASD | Move |
| Shift | Run |
| Space | Jump |
| Hold right mouse button and move | Orbit camera |
| E | Interact (interaction pass planned) |

## Browser build

The GitHub Actions workflow exports the project for the web using the matching Godot 4.3 engine and export templates. Generated files are committed under `web/` for Vercel to serve. Export runs on a standard Ubuntu runner without a container image.

## Current prototype

This is an early procedural greybox and art-direction prototype, not a finished game. Terrain, vegetation, water and the landmark are generated from GDScript at runtime. The first milestone is one small, polished meadow that feels good to explore.

## Next milestones

1. Refine terrain silhouette, movement and camera feel.
2. Add a winding path and a natural lake shoreline.
3. Add a few environmental discoveries.
4. Add ambient sound, wind and water.
5. Create a polished opening and ending.

> **Status:** Early prototype. The project has not yet been runtime-verified in the Godot editor.
