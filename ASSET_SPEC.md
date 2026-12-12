# Slipframe — Blender asset pipeline

The game now uses **131 authored USDZ assets** instead of building its artwork from Swift primitives. The editable source is `Art/Blender/Slipframe_ArtSource.blend`; the original user scene and verification sphere are preserved. The `Slipframe_ArtLibrary` scene organizes individual assets into collections. No manual saving or scene switching is required during MCP authoring.

## Visual direction

- **Ember Run:** chipped basalt, molten cracks, copper restraints, lava channels and a distant forge ring.
- **Summit Step:** irregular gray rock, snow-covered upper facets, alpine cliffs and warm trail markers.
- **Ghost Glass:** fractured translucent obstacles, suspended glass architecture and drifting fragments. No fog is added.
- **Low Crawl:** deep service housings, cooling vanes, overhead ribs and clearly marked duck clearance.
- **Storm Pass:** armored turbine machinery, wind-swept gantries, sparse rain and a slowly turning distant rotor.
- **Crystal Cave:** layered mineral rock, teal/rose/violet crystal growths and gently suspended crystals.
- **Lattice Forge:** ancient black-ceramic fabrication machinery, turquoise energy channels, magnetic shape keys and a half-built rift ring.
- **Gyre Gate:** violet orbital pylons, segmented alignment hoops, a timed iris and an eclipsed celestial machine.

Both portal types use layered mechanical frames, inset luminous channels, fasteners, clamps and separately animated energy accents. Main and choice apertures are real RealityKit portals; choice portals show the destination's three-dimensional environment. The editor's portal-kit render is an asset review, not an in-game screenshot.

Shared track sections, rails, floor inserts, endcaps, the start pad, tokens, crystal halves, charged variants, the merged crystal, wind ribbon, effect shards and modifier glyphs are also authored assets. Eight Blender renders supply the biome-selection cards; controls, labels and accessibility remain native SwiftUI.

The obsolete runtime mesh/texture authoring files, `ProceduralGeometry.swift` and `ProceduralTextures.swift`, were removed from the app and Xcode target. Their previous versions remain recoverable from Git.

## Source and runtime files

- `Art/Blender/Slipframe_ArtSource.blend`: editable source, with packed texture images.
- `Art/Blender/Textures/`: six portable baked base-color textures.
- `Endless Runner/ArtAssets/`: self-contained USDZ files plus `manifest.json`.
- `Art/Previews/`: wall lineup, portal kit and eight environment review renders.
- `Endless Runner/Assets.xcassets/Biome_*.imageset/`: shipped menu thumbnails.
- `BiomeAssetCatalog.swift`: asynchronous prototype loading, cloning, role-based tinting and motion bindings.
- `GameVisuals.swift` / `GameVisualsObstacles.swift`: assembly and lightweight animation, not mesh-authoring code.

`ArtAssets` is an Xcode folder resource, so new exports retain their names and relative paths in the app bundle. The catalog preloads once before the world attaches. Spawning only clones cached mesh/material resources. Missing obstacles get visible fallback boxes and load failures are logged. Simple runtime planes remain for portal/effect infrastructure and fallbacks.

## Coordinate and gameplay contract

Blender source uses X right, Y forward into the course, Z up. USD export converts to **meters, Y up, forward -Z**. Mesh transforms, including the axis conversion, are baked into vertices and normals. Export removes only the source-library display offset.

- All three wall variants in every biome have a centered **0.70 × 1.80 × 0.70 m** envelope (game X/Y/Z).
- The centered duck hazard is **2.50 × 0.75 × 0.595 m**.
- The centered jump hazard is **2.50 × 0.14 × 0.22 m**.
- Portal masks lie in XY and face +Z, toward the player. Their edges overlap the opaque frame throat slightly to prevent seams.
- AABB collision, lane positions, duck/jump clearance, wind displacement and obstacle scheduling remain independent of art.
- Mesh names follow `assetID__role__materialKey`. Keep `tint_lane`, `tint_rim`, `tint_hot`, `ghost_body`, `ghost_edge`, `tint_pickup`, `tint_glyph`, `motion_rotor` and `motion_float` roles when editing.

## Animation and variation

These USDZ files intentionally contain **static authored geometry**. Swift/RealityKit animates named parts with transforms and opacity: two counter-rotating main-portal accents, choice-portal accents, the distant Storm rotor, floating Ghost/Crystal details, peripheral motes/rain and a short crystal-merge effect. This avoids depending on Blender shader nodes, constraints or simulation caches surviving export.

The rotor's authored pivot is game-space `(0, 4.2, -28)`. If moving it in Blender, update the corresponding `AuthoredMotion` pivot. Rigid portal frames and masks are not independently animated.

`SceneryVariation` has a separate deterministic stream, keyed by run, biome and visit. Natural decorative props use 86–112% overall scale, a small additional height adjustment, up to about 14° yaw and 2.6° lean. Imported bounds are grounded after transformation. All extra scenery remains outside the course; the worst-case inner edge checked against the current asset bounds is **2.00 m from center**, beyond the 1.60 m track edge.

Storm machinery uses much smaller variation; Low Crawl's structural cabinets remain aligned. Walls choose one of three authored variants but never receive random collision-changing scale or rotation. Daily scenery repeats for the same day and visit sequence without consuming the gameplay RNG.

Five biomes now have three decorative prop silhouettes each (the original plus `_1` and `_2`). Seeded shuffled groups use every silhouette without adjacent duplicates, including at group boundaries. The two sides are staggered in depth instead of forming matching rows. New variants fit inside the original prop bounds, preserving the existing clearance limits. Low Crawl keeps its aligned original cabinetry.

## Background visibility and depth pass

The September 21 recording exposed unreadable rock faces under the portal's isolated lighting. Background meshes now use private copies of their materials with four directional emission levels, with stronger warm/cool separation for Summit. This fill travels through USD Preview Surface without adding runtime lights or changing shared portal/obstacle materials.

All eight environments use inward-facing, opaque sky domes. Three separated skyline layers, continued roads and distant biome structures hide the old 27 m stage ending. No translucent fog is used. Source environment racks are spaced 350 m apart to keep their sky domes separate.

`refine_backgrounds.py` incrementally applies this pass once, preserving existing scene art except the backdrop boxes. Its guard prevents accidental reapplication. `refresh_distance()` rebuilds only the horizon/road additions, and `export()` updates only background/prop packages and their manifest records. Portal assets, hazard assets, collision, and teleportation logic are unchanged.

`render_backgrounds.py` makes emission-only EEVEE reviews with no physical lights or environment fill and updates the six menu cards. The new `*-background.png` previews are the current background reviews; the older lit studio renders remain as historical art references. These reviews still do not replace RealityKit/on-device validation.

The second pass, `polish_backgrounds.py`, adds uneven cliff profiles, snow ledges, rubble, smaller distant sunlight, trail cables/pennants, forge vents, glass fragments, service panels, wind vanes, and mineral seams. New low scenery stays beyond 1.85 m from center. Existing animated rotor geometry and its pivot remain untouched.

Background surface detail uses small baked linear-emission textures to retain the first pass's visibility under isolated portal lighting. They must export as USD UV textures with `sourceColorSpace = raw`; treating these linear values as sRGB would darken the rocks. The package validator checks this contract. The second-pass script is guarded against accidental reapplication; `surface_relief(force=True)` refreshes only its own textures when tuning the art.

### Player-distance correction

`refine_portal_composition.py` restores the ten deformed original rock/mineral meshes exactly from the committed `b4933e4` source, retaining their visibility materials. It removes the added floating-looking Summit shelves and adds grounded, substantial snow-capped buttresses, basalt formations, crystal clusters, glass pillars, turbine supports and service cabinets. These additions sit outside the 1.85 m corridor and are composed for the restricted main-portal sightline, not a free-orbit camera. The original large structures, gameplay code, animated turbine pivot and portal/teleportation assets are preserved. This one-time correction is guarded; normal edits should use the saved source.

The apparent disappearance of original cliffs in the library was also traced to **Local View**: old meshes were excluded while new additions were included. Local View is now disabled, and creating a review scene exits it to prevent partial assemblies. A recoverable pre-correction source copy is retained as `Art/Blender/Slipframe_ArtSource.blend20260921-pre-portal-composition`.

`render_portal_reviews.py` uses the actual authored elliptical opening (1.84 m horizontal / 1.28 m vertical radii), an opaque review-only surround, and portal-plane clipping of disposable review meshes. It renders all six environments at the default 8 m distance, plus Summit at 3.5 and 10 m and small lateral/height offsets. First-hit ray checks verify that original structures and new landmarks are visible at 8 m and at 10 m with centered and ±0.6 m lateral positions, rather than merely lying inside a theoretical cone. Review masks and clipped copies are never exported. These checks verify geometry/composition, not RealityKit lighting or headset performance.

The saved Blender file opens in `PortalReview_summitStep_8m`; select another `PortalReview_<biome>_8m` scene in the top-right scene selector to review it. `Slipframe_ArtLibrary` remains the editable source; review geometry is disposable. Current clipped previews are `Art/Previews/<biome>-portal-8m.png`. Generate them with `blender --background Art/Blender/Slipframe_ArtSource.blend --python Tools/Blender/render_portal_reviews.py`.

Apple references: [USD entity loading](https://developer.apple.com/documentation/realitykit/entity/init(contentsof:withname:)), [portal worlds](https://developer.apple.com/documentation/realitykit/portalcomponent), [RealityKit transforms](https://developer.apple.com/documentation/realitykit/hastransform), [opacity](https://developer.apple.com/documentation/realitykit/opacitycomponent).

## Editing and exporting

`vary_game_objects.py` is a guarded one-time pass that replaces wall variants 1/2 with distinct front assemblies and adds two variants each for duck gates, jump gates, tokens and all four crystal-half states. Spawn selection hashes the separate cosmetic seed; all authored wall/hazard bounds remain exact, and pickup variants retain the original asset envelope. The runtime preload list explicitly enumerates all 119 packages (never random selection during enumeration). `render_object_variations.py` renders the actual source variants side by side and creates the `ObjectVariationReview` scene.

Ghost Glass walls, props and elevated scenery now use near-invisible materials: ordinary bodies at 0.012 opacity, spectral walls at 0.004 at runtime, and faint edges no higher than 0.035. The floor and sky retain their existing appearance. Runtime handling applies transparent PBR materials to all ghost wall/prop parts and does not overwrite the edges with opaque unlit materials. The exporter explicitly preserves `SF_NearInvisible_*` opacity in USD Preview Surface because the tested Blender 5.2 exporter otherwise wrote opacity 1 for the blended material. Package validation checks the resulting opacity and ghost material bindings. This is a Blender/USD check; final RealityKit rendering still needs device verification.

The source before this pass is recoverable from `Art/Blender/Slipframe_ArtSource.blend20260921-pre-object-variants`.

1. Open the saved source and edit an asset's mesh/materials in its named collection. Leave each asset root's origin contract intact; rack positions are display-only.
2. Re-export with `Tools/Blender/export_from_source.py`. It scans existing collections and exports without rebuilding or discarding artist edits.
3. Run `Tools/Blender/validate_assets.py` in Blender's Python.
4. Re-render thumbnails with `Tools/Blender/render_previews.py`.
5. Build and test in Xcode.

Example terminal commands, with `blender` on PATH:

```sh
blender --background Art/Blender/Slipframe_ArtSource.blend --python Tools/Blender/export_from_source.py
blender --background --python Tools/Blender/validate_assets.py
blender --background Art/Blender/Slipframe_ArtSource.blend --python Tools/Blender/render_previews.py
```

`build_slipframe.py` is the initial library authoring script; it refuses to replace an existing library scene. `refine_slipframe.py` recreates the generated wall/scenery/portal collections for this refinement pass: **do not rerun it over subsequent hand edits**. Use `export_from_source.py` for normal artist work.

## Kinetic world landmarks

Each biome now includes a large, animated landmark. These are separate `landmark_<biome>.usdz` packages, cloned into both the main world and each destination portal by `makePortalInterior`. They use the same floor offset as the existing environment. No collision or input components are added.

- Ember Run: layered furnace engine with a rotating heat wheel, six reciprocating pistons and a breathing crystal heart.
- Summit Step: snow-capped stone wind shrine, eight-blade wind rose and seven independently swinging chimes.
- Ghost Glass: three broken, rotating glass halos and nine drifting fragments. Body/edge opacity stays at 0.012/0.035; no fog is introduced.
- Low Crawl: four counter-rotating ventilation impellers, service housings and eight cycling louvers.
- Storm Pass: two large counter-rotating dynamos, orbiting collector lights and sweeping wind vanes.
- Crystal Cave: levitating mineral heart and two counter-rotating constellations of colored crystal fragments.
- Lattice Forge: rotating fabrication ring, a three-dimensional lattice core and six magnetic assembly arms.
- Gyre Gate: three orbital calibration rings, moving satellites, an eclipsed star and eight articulated outer sectors.

The 70 motion groups bind 138 named mesh parts. `kinetic_landmarks.json` contains Y-up pivots, axes, integer turns, oscillation phases, translations and pulse amplitudes. Swift and Blender reviews sample the same 24-second loops. Absolute-time transforms prevent accumulated drift; pivot compensation keeps moving geometry centered correctly after the exporter bakes all transforms. Motion recipes load once alongside the USDZ prototypes. The existing main/choice portal update paths animate every clone independently.

`Tools/Blender/kinetic_landmarks.py` authors these assets in the existing `Slipframe_ArtLibrary` scene. Running it again preserves artist-edited collections; `--rebuild` explicitly replaces only the eight landmark collections. `--export-only` exports saved landmark edits. Normal `export_from_source.py` also exports all 127 packages and now recovers materials directly from saved meshes, including the later Ghost Glass materials.

`render_kinetic_reviews.py` creates eight animated `KineticReview_<biome>` scenes and portal-clipped stills under `Art/Previews/Kinetic/`. First-hit checks confirm visible landmark geometry at several animation poses, at 8/10 m viewing distance and with lateral/height offsets. `render_kinetic_showcase.py` creates `KineticShowcase` and a 24-second asset-review film. These are Blender reviews, not RealityKit captures.

Validation: all 127 USDZ packages pass the existing packaging, units, materials, topology and hazard-envelope checks. Landmark sweep validation samples each moving mesh at 97 poses; the nearest new geometry remains 16.685 m ahead of the portal plane. The eight landmarks add 65,846 triangles and about 6.14 MiB. Individual landmarks contain 1,800–16,612 triangles and 10–26 meshes. The complete library is 281,463 triangles / 42.45 MiB; this is the whole library, not a frame-time measurement.

All three changed Swift files pass the cached syntax parser. The full-file parser still reports errors in unchanged `GameWorld.swift`; the same errors occur at HEAD. Added XCTest coverage checks bundled recipes, motion bindings, repeated sampling, fixed pivots, loop boundaries, main/choice attachment and distant bounds. Building/type checking, running XCTest and measuring visionOS rendering/performance require Mac/Xcode and a device.

## Detailed secondary assembly pass

Four additional kinetic assets now layer into the existing worlds without replacing the eight original landmarks:

- `assembly_crucible` / Ember Run: a flanged vessel with twin helical heating coils, bolted collars, eight hinged ribbed leaves, four reciprocating pump rods and two exposed counter-rotating gear trains.
- `assembly_windharvester` / Storm Pass: three opposing vertical-axis drums with genuinely three-dimensional closed helical airfoils, tip rails, cross ribs, collector lights, exposed conduits and a geared base.
- `assembly_resonancebloom` / Crystal Cave: eight independently opening, faceted mineral petals with raised growths, a fractured geode bed, caged paired crystal seeds and two undulating orbital filaments.
- `assembly_arcloom` / Lattice Forge: a deep fabrication gantry with cooling stacks, bent conduits, four jointed three-finger claws, four sliding tool carriages and a rotating octahedral workpiece.

`BiomeAssetID.kineticAssets` enumerates every kinetic asset for each biome. Both the preload list and main/choice portal builders use it, so these additions render and animate in the actual game world. The shared recipe validation now expects all twelve kinetic packages. No new gameplay colliders, inputs or random streams are introduced.

Author the new assets with `Tools/Blender/kinetic_assemblies.py`; it preserves existing collections by default and accepts `--rebuild` to replace only these four assemblies. Its exports merge the package manifest and motion recipes. The original landmark builder now preserves the secondary recipes when rebuilding its own assets. Ordinary artist edits can still use `export_from_source.py`.

The pass adds 41 motion groups / 96 animated mesh bindings, bringing the complete kinetic set to 111 groups / 234 bindings. The four new assets add 64,180 triangles and approximately 5.94 MiB. Their individual limits are 28,000 triangles and 40 meshes; the original landmark budgets remain unchanged. The complete library is 131 packages, 345,643 triangles and approximately 48.39 MiB.

All 131 packages pass USDZ validation. All 234 animated meshes pass 97-pose swept-depth checks and loop checks; the complete kinetic set remains at least 16.685 m ahead of the portal plane. First-hit ray checks confirm both old landmarks and new assemblies remain visible in all sampled portal poses. The three edited Swift files pass the cached syntax parser. XCTest was extended to exercise every kinetic asset in both portal sizes; executing it and validating device performance still require Mac/Xcode and visionOS.

`DetailedAssemblyShowcase` provides an angled close-up of the four new assemblies at the authored motion speed. `render_assembly_showcase.py` generates `Art/Previews/Kinetic/detailed-assemblies.png` and the frames for the 24-second `Slipframe_Living_Machines.mp4` review. The existing eight-landmark showcase remains available; neither review film is a headset capture.

## Verification and handoff

Validated on Windows with Blender 5.2:

- All 119 packages open, contain their texture dependencies, use aligned uncompressed USDZ members, and have identity transforms / Y-up meter units.
- Mesh points and triangle indices are valid; aperture normals face the player.
- All 18 wall variants and both special hazards preserve their nominal envelopes.
- Decorative variation stays outside the playable corridor at its extreme settings.
- Total library with Lattice Forge and Gyre Gate: 215,617 triangles and approximately 36.31 MiB of USDZ packages. Each environment remains below 25,000 triangles. This is the whole library, not one frame's draw count.
- Blender review renders were inspected and refined.
- All 35 app/test Swift files passed the syntax-only parser; `git diff --check` passed.

XCTest coverage was added for loading all bundled art, wall bounds, grounding/clearance, repeatable scenery, gameplay RNG independence, fixed turbine pivots, portal-frame stability and rain-loop fading.

**Still requires Mac/Xcode and visionOS validation:** Swift type checking, XCTest execution, actual USDZ material import, main/choice portal clipping and crossing, Ghost transparency, launch latency and on-device frame time. Blender renders are art previews, not proof of device rendering. Test one run in each biome and a three-choice crossing before shipping.
