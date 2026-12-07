# AI_README — The Few: Vespera City Hub

Last updated: 2026-12-07  
Engine: Godot 4.7.1  
Main scene: `res://scenes/main.tscn`

This file is written for any AI or developer picking the project up next. Read it before changing the city scene.

---

## 1. What this project is

A component-based Godot city hub for **The Few**. The starting town is now authored: **three small block buildings**, with the **middle main hub slightly larger and wider** and two smaller houses overlapping in front of it. New hand-authored buildings come from the user one at a time; the pink background skyline and extra main buildings are procedural extensions of the upgrade system described below.

Everything gameplay-facing is authored in the editor:
- The active starting-town component is `TownBuilding` (`scripts/town_building.gd`).
- The three starting houses, three seed housing backgrounds, and three seed main unlocks are hand-placed scene instances.
- Because the user explicitly removed the creation cap, extra housing backgrounds and main buildings are instantiated at runtime from the editor-authored `town_building.tscn` template. This is the only intentional runtime generation in the project.
- The HUD is a normal scene with named controls, styleboxes, and signals.
- Windows in the starting town come from a **randomly cropped region of the user's window PNG**, clipped through a rectangular window mask.
- New buildings appear with a scale/fade growth animation driven by `set_revealed()`.
- The older `CityBuilding` component remains available but is **not currently placed** in the scene.

Current art direction:
- The starting town is deliberately tiny: three graphic main buildings at the bottom centre. The middle hub is wider than the side houses.
- **Pink/plum background buildings represent housing upgrades** — like the magenta skyline blocks behind the black windowed towers in the reference. Upgrading housing adds more of those behind the main buildings, and grows the existing ones.
- The pink skyline follows a **bell curve**: tallest near the hub, shorter towards the outer edges, with per-building variance so it never looks mirrored or uniform.
- Roughly one in three spawned pinks uses one of the user's supplied **building silhouettes** for roof/antenna and slim-to-thicc width variety. The rest stay rectangular with varied widths.
- **Front buildings are the main buildings.** They render above the background housing.
- The **middle square is the MAIN_HUB** — the main building that unlocks more main buildings.
- **No building may be larger than the main hub.** The middle square is always the biggest in the town.
- The smaller front squares can overlap and sit in front of the middle.
- Body colours are near-black/wine for the current main buildings; the window sheet supplies the warm pink detail.
- Future skyline buildings should be directed individually; do not assume the old slim-tower composition is still wanted.

Do not hand-place any new foreground building until the user describes its shape, size, colour, windows, and placement.
Do not add filler buildings to close gaps. Generated pinks/mains are the only automatic creation; they follow the upgrade rules above.

---

## 2. Quick start

Open `the-few-final` in Godot 4.7.1 and run the project. The main scene is already set.

From a terminal:

```powershell
godot --path 'D:\Project G\the-few-final' --editor
godot --path 'D:\Project G\the-few-final'
```

Headless smoke test:

```powershell
godot --headless --path 'D:\Project G\the-few-final' --script res://tools/smoke_test.gd
godot --headless --path 'D:\Project G\the-few-final' --script res://tools/battle_smoke_test.gd
```

Expected output with the starting town: `SMOKE PASS: 3 halls, growth, completion, population, reset`  
Expected battle output: `BATTLE SMOKE PASS: 6 units, 3 allies, 3 enemies, idle animations`

To view the temporary battle scene, open and run `scenes/battle.tscn` in the editor (F6). `scenes/main.tscn` remains the project's main scene.

Controls:
- The starting town currently fills the three authored building slots, so the HUD reads `3 / 3` and the raise button reports the town as complete. This is temporary until the next building is authored.
- `Esc` closes the city menu or current modal.
- The **top-left resource panel** shows souls and halls; the **top-centre emblem** is customizable; the **top-right MENU button** opens the city menu.
- The city menu contains The Few, Raise a Hall, City Ledger, The Rift, reset, and resume. Click outside it, press `Esc`, or use its close button to dismiss it.
- Clicking the black left housing square upgrades housing: it grows taller, every existing pink background grows, and the skyline expands.
- Clicking the middle MAIN_HUB or the right main building also upgrades that building by 20 px in height. The right main is capped at the hub height; the hub itself raises the cap.
- Each MAIN_HUB click unlocks one of three hidden main buildings, making them appear and become clickable/upgradable too.
- Every upgrade displays the bottom-left upgrade box. It persists until reset and changes title/level per upgrade type.
- The middle hub is the largest. No other building may exceed its width or height.
- **No spawn cap:** the 3 background housing blocks and 3 hidden main buildings are only seed pools. Once a pool is exhausted, each further upgrade instantiates a new copy from `town_building.tscn` into the appropriate layer. Housing backgrounds keep coming; the main hub keeps making new main buildings. There is no upper limit.
- **Pink skyline growth:** all visible (and hidden seed) housing backgrounds are resized on every housing upgrade. Height follows a bell curve around the hub — centre tallest, edges shortest — multiplied by a per-building `size_variance`. Width grows too, with random width variance. The centre peak rises with housing level and is clamped below the hub ceiling.
- **Pink skyline variety:** one in three generated pinks uses a supplied building silhouette (`base medium`, `slim`, `thicc`, etc.), alternating across the wings. The silhouette supplies the roof/antenna and width variety; its alpha also clips the windows. The remaining pinks are rectangles with random widths.
- Generated copies are configured with the same role rules, placed around the town, and clamped to the main hub size. Housing backgrounds are decorative (not clickable); generated mains are clickable and upgradable. Reset frees all generated copies, restores the seed pinks' authored sizes, and restores the 3+3 seed pools.
- **Camera:** hold **middle mouse** and drag to pan. Left click is reserved for building interactions/upgrades. Mouse wheel zooms around the cursor (0.4×–3×). The HUD stays fixed; UI controls consume their own input. There is no camera reset control yet.
- The bottom-left city-status card shows city age, growth, next step, and the current interaction/camera hints. Upgrade notifications appear above it.
- The rift opens its modal from the small bottom-right portal button or from the city menu.

---

## 3. Scene map

```
scenes/
├── main.tscn                    # sky + starting town + layers + simulation + HUD
├── battle.tscn                  # temporary tactical scene: camera + 6 units, empty Background node
├── hud.tscn                     # resource/status cards, emblem, city menu, portal
└── components/
    ├── town_building.tscn       # active square starting-town building
    ├── battle_unit.tscn         # temporary animated Soldier/Orc battle unit
    ├── city_emblem.tscn         # customizable monogram/texture crest and captions
    ├── city_building.tscn       # legacy skyline building component (unused)
    ├── icon_button.tscn         # legacy square icon button (not placed)
    └── modal.tscn               # reusable centered dialog

scripts/
├── town_building.gd             # @tool building body/window mask/reveal/click
├── town_windows.gdshader        # fixed-scale window crop tiled vertically
├── silhouette_body.gdshader     # tinted user silhouettes + shaped-body support
├── camera_controller.gd         # mouse pan and cursor-centred zoom
├── battle_unit.gd               # @tool idle-sheet animator for 100x100 units
├── city_emblem.gd               # @tool crest, monogram, captions, texture swap
├── city_building.gd             # legacy procedural tower component (unused)
├── city_simulation.gd           # state: hall order, population, background skyline
├── hud.gd                       # binds HUD, menu, resources and modal to simulation
├── hud_icon_button.gd           # legacy icon-button component (not placed)
├── modal.gd                     # open/close/callback handling
├── moon.gd                      # @tool drawn moon
├── portal_button.gd             # pulse/hover portal button
└── window_lighting.gdshader     # legacy procedural windows for CityBuilding

themes/                          # FontVariation resources + Vespera UI theme
assets/
├── Main Background.png
├── Icon Assets for UI/          # original black icon sources + portal art
├── building assets/             # silhouettes + window sheet used by TownBuilding
├── derived/icons/               # white line-art icons recoloured by the HUD
└── fonts/                       # Cinzel + Manrope variables + OFL licenses

tools/smoke_test.gd              # headless city test; keep green
tools/battle_smoke_test.gd       # headless unit-count/position/idle test
```

### Main scene layout

```
Main (Node2D)
├── Camera2D (centred at 960×540, zoom 0.4×–3×)
├── SkyLayer (CanvasLayer, layer -20)
│   └── Sky (TextureRect, cover)
├── City (Node2D)
│   ├── FarCity (Node2D, z -30)      # currently empty
│   ├── MidCity (Node2D, z -20)
│   │   ├── HousingBackdrop1 (TownBuilding, role 3, left edge, hidden until upgrade 1)
│   │   ├── HousingBackdrop2 (TownBuilding, role 3, left-centre shaped, hidden until upgrade 2)
│   │   └── HousingBackdrop3 (TownBuilding, role 3, right-centre, hidden until upgrade 3)
│   └── ForegroundCity (Node2D, z -10)
│       ├── MiddleHouse (TownBuilding, 140×130, MAIN_HUB, widest/largest)
│       ├── LeftHouse (TownBuilding, 104×104, black HOUSING, drawn in front)
│       ├── RightHouse (TownBuilding, 96×96, MAIN, drawn in front)
│       ├── MainUnlock1 (TownBuilding, role 4, hidden until hub upgrade)
│       ├── MainUnlock2 (TownBuilding, role 4, hidden until hub upgrade)
│       └── MainUnlock3 (TownBuilding, role 4, hidden until hub upgrade)
├── Simulation (Node, group "city_simulation")
├── AtmosphereLayer (CanvasLayer, layer 5)
│   └── Vignette (TextureRect)
└── HUD (CanvasLayer, layer 10)
    ├── TopLeft (resources: SoulsValue, HallsValue)
    ├── EmblemPanel/Emblem (customizable CityEmblem)
    ├── MenuButton + MenuPanel + MenuDismiss (top-right city menu)
    ├── CityStatus (age, growth, next action, hints)
    ├── UpgradeBox (appears above CityStatus after upgrades)
    └── PortalGroup + Toast + Modal
```

The three starting-town buildings are instances of `town_building.tscn` under `ForegroundCity`. Their draw order is their scene order; the two smaller houses come after the middle one so they render in front of it. Keep the middle square larger than every other building while this is the starting town.

`MidCity` holds three pre-authored magenta housing backdrops. They are hidden on boot and become visible one by one as the black left housing building is upgraded; one of them uses a supplied silhouette to seed the roof/width variety. After those seeds, new pinks are spawned without cap and all existing pinks resize into the bell-curve skyline. There is no longer a "do not add more" rule for pinks; generated pinks are an intentional feature.

---

## 4. Building components

### 4.1 `TownBuilding` — active starting-town component

File: `scripts/town_building.gd`  
Scene: `scenes/components/town_building.tscn`

This is the component currently used by all three starting-town houses. It is `@tool`, so the square and its masked window crop are visible in the editor.

| Property | Purpose |
|---|---|
| `building_size` | Bounds size in pixels. Starting main houses are square; generated pinks may be taller/narrower or wider based on the chosen silhouette. |
| `body_color` | Flat body colour for rectangular buildings; the silhouette shader uses the same colour as its tint. |
| `size_variance` | Per-building multiplier (0.6–1.4) applied to the bell-curve height. Some pinks end up bigger than their neighbours. |
| `width_variance` | Per-building multiplier (0.6–1.4) applied to width. |
| `silhouette_texture` | Optional supplied building silhouette. When set, the PNG supplies the roof/antenna and width shape; its alpha clips the windows. |
| `silhouette_flip_h` | Mirror the shape for extra variety without changing its footprint. |
| `window_texture` | Defaults to the user's `window assets thing.png`. |
| `windows_visible` | Hide the window crop without changing the body. |
| `window_inset` | Inset of the clipped window area from the body edges (7 px for plain rectangles; ignored/masked for silhouettes). |
| `window_seed` | Seed for the random window-sheet crop and optional flips. |
| `window_flip_enabled` | Allows the crop to flip for variety. |
| `window_scale` | Fixed display scale for the window crop. Currently `0.5` = half native size. Same value on every building so window sizes match. |
| `window_alpha`, `window_tint` | Window brightness/tint. |
| `growth_stage`, `district`, `population` | Simulation metadata. Names are placeholders for now. |
| `building_role` | `MAIN_HUB` (0), `MAIN` (1), `HOUSING` (2), `HOUSING_BACKGROUND` (3), or `MAIN_LOCKED` (4). The middle house is the only `MAIN_HUB`; it is the progression anchor that unlocks more main buildings and is always the largest. Role 3 buildings are the pink background skyline (three hidden seeds, then generated pinks); role 4 buildings are pre-authored main buildings that unlock from the hub. Neither is counted in the main hall total. |
| `display_name`, `description` | Temporary toast text; the user does not care about names yet. |

Window pipeline:
- `WindowMask` is a `Control` with `clip_contents = true`, sized to the body minus `window_inset` (full body for shaped silhouettes).
- `WindowMask/Windows` is a `ColorRect` driven by `scripts/town_windows.gdshader`.
- `BodySilhouette` is an optional `Sprite2D` driven by `scripts/silhouette_body.gdshader`; it replaces the flat rectangle with the user's silhouette shape and tints it with `body_color`.
- The window shader samples the user's window PNG at a random horizontal offset (`window_seed` + name hash) and a random vertical offset.
- It draws at a **fixed `window_scale`** (currently `0.5`) — no per-building stretching. Every building shows the same window pixel size.
- The window sheet is tiled vertically. Height can grow indefinitely and window rows keep appearing; there is no point where an upgraded tower runs out of windows.
- When a silhouette is active, `mask_enabled` clips windows to its alpha and `roof_ratio = 0.06` keeps the top roof/antenna band solid. This is what preserves the supplied top shapes.
- `window_scale` is the single tuning knob: `0.5` is the current “half size” setting. Increase it to enlarge windows, decrease them to shrink.
- The shader can flip the crop; the `WindowMask` clips it to the building area.
- Different `window_seed` values re-roll the crop. All starting houses use different seeds.

Current starting town:
- `MiddleHouse`: 140×130 dark wine **MAIN_HUB** (`building_role = 0`), `window_seed = 5123`. This is the main building that unlocks more main buildings; it is wider than tall and only slightly larger than the side houses.
- `LeftHouse`: 104×104 black **housing building** (`building_role = 2`), overlaps the middle and renders in front, `window_seed = 1847`. It stays black; only its height changes on upgrade.
- `RightHouse`: 96×96 near-black **main building** (`building_role = 1`), overlaps the middle and renders in front, `window_seed = 9421`.
- Three hidden **HOUSING_BACKGROUND** blocks in `MidCity` supply the magenta/plum skyline behind the town. The left-centre seed uses a supplied `base medium building` silhouette; the other two are rectangles.
- The main hub is intentionally the largest building in the town. No building may exceed its width or height.

Click-upgrade test behaviour (implemented):
- Main buildings (roles `MAIN_HUB` and `MAIN`) gain **20 px** of height per click.
  - The MAIN_HUB can keep growing and raises the size ceiling.
  - A normal MAIN is capped at the current MAIN_HUB height.
  - Each MAIN_HUB click unlocks one of the three seed `MAIN_LOCKED` buildings; once they are used up, it spawns unlimited new MAIN buildings from the TownBuilding template.
- The black housing building (role `HOUSING`) also gains **20 px** per click, capped at the MAIN_HUB height.
- Each housing click grows **every existing background pink**, then reveals a seed or spawns a new one. Old pinks never stop growing; only the hub ceiling limits them.
- Background heights use a bell curve around the hub: `background_edge_scale` at the outer edge up to the level-based peak at the centre, multiplied by each building's `size_variance`. Width follows the same curve with `width_variance`.
- Each housing click reveals one of the three seed magenta `HOUSING_BACKGROUND` blocks; after those are used, every further click spawns a new background housing building with a growth animation (no cap).
- Every third spawned pink (`silhouette_every_n_spawns = 3`, about 30%) uses one of the supplied building silhouettes for roof and width variety. The others are rectangles with random widths. One seed backdrop is also shaped so the variety is visible early.
- Every upgrade displays the bottom-left `UpgradeBox`:
  - housing: `HOUSING UPGRADED`, with the housing level;
  - main buildings: `BUILDING UPGRADED`.
- The box stays visible until reset; it updates on each click.
- Housing backgrounds and generated/unlocked main buildings are not counted in the HUD hall total, so the HUD remains `3 / 3` during this test.
- `reset_city()` restores every main/housing building’s authored size, restores the three seed pinks to their authored sizes, hides them, re-locks the seed mains, frees all runtime-generated buildings, and hides the upgrade box.
- Click collision shapes are per-instance. Their size must match `building_size`; the smoke test checks this so a shared shape resource can never make a building unclickable again.
- This is explicitly temporary test behaviour; replace it when the real upgrade flow is specified.

### 4.2 `CityBuilding` — legacy component (not placed)

File: `scripts/city_building.gd`  
Scene: `scenes/components/city_building.tscn`

This is the older procedural tower component. It remains available for future instructed tower designs, but no `CityBuilding` instances are currently in `main.tscn`.

The script is `@tool`, so silhouettes, roofs, antennas and windows are visible in the editor.

### Important exported properties

| Property | Purpose |
|---|---|
| `display_name`, `description` | Toast text and ledger copy. |
| `growth_stage` | Order in which the simulation reveals this building. Keep stages unique. |
| `district` | `0` foreground, `1` midground, `2` background. Used by HUD copy/counts. |
| `population` | Added to city population when revealed. |
| `building_size` | Main silhouette size in pixels (`width`, `height`). Keep towers slim. |
| `roof_style` | `0` FLAT, `1` PITCHED, `2` STEPPED, `3` SPIRE, `4` CROWN. |
| `roof_height`, `roof_width_ratio`, `roof_offset_ratio` | Roofline variation. |
| `antenna_height`, `roof_light` | Fine silhouette detail; use roof lights sparingly. |
| `annex_width`, `annex_height_ratio`, `annex_side` | Low attached mass; useful for filling small gaps without widening the tower. |
| `body_color` | Foreground near-black, midground burgundy, far layer dark wine. |
| `windows_visible` | Disable on silhouette-only towers. |
| `window_padding` | Facade inset. Current style uses `Vector2(3–4, 8–12)` so windows nearly touch the building edges. |
| `window_cell_size` | Pixel size of one window cell. Default `9×8`. Larger = chunkier windows. |
| `window_cell_margin` | Gap inside each cell; default `1.55`. |
| `window_lit_ratio` | Percentage of windows that may light. Keep it low: `0.15–0.42`. |
| `window_color`, `window_hot_color` | Lit glass palette. Hot colour is rare. |
| `window_alpha` | Overall window brightness. Dim buildings use `0.45–0.6`; landmark towers can use `0.8–0.9`. |

### Reveal and click

- `CitySimulation` calls `set_revealed(visible, animate)`.
- Reveal animates scale from `(1, 0.03)` and alpha from 0, so buildings grow out of the ground.
- Hidden buildings have their click collision disabled.
- Click emits `building_clicked(self)`; `CitySimulation` relays it as `building_selected`.
- Hover draws a subtle outline. Do not replace this with a runtime-generated highlight.

### Window shader

File: `scripts/window_lighting.gdshader`  
Material: `ShaderMaterial` on the `Windows` ColorRect inside `city_building.tscn`.

The shader:
1. Quantises the facade into grid cells.
2. Draws a small rectangle inside each cell (transparent mullions remain).
3. Uses coarse `4×3` cell blocks for lit probability and brightness, creating large patches.
4. Gives every lit window one of four opacity tiers (`~0.1`, `0.28`, `0.6`, `0.9`).
5. Leaves some cells fully transparent.
6. Keeps unlit glass nearly transparent so the black silhouette reads.

The building script pushes its exported values into the material in `_update_windows()`. The material is local to each building instance, so per-building settings never leak.

If the window look needs to change, tune the shader block size first:
- Larger block divisor (`4×3` → `5×4`) = bigger patches.
- Higher `lit_ratio` = more lights.
- Higher opacity tiers = brighter facade.
- Decrease `cell_size` = more/finer windows.
- Decrease `cell_margin` = wider windows with thinner mullions.

Do not bring back `assets/derived/windows/window_sheet.png`; it was an intermediate experiment and was removed.

---

### 4.3 Temporary battle scene — `battle.tscn`

File: `scenes/battle.tscn`  
Component: `scenes/components/battle_unit.tscn` / `scripts/battle_unit.gd`

This is a separate Aethermancer-inspired tactical scene, not the project's main scene. It intentionally contains **no UI and no environment art**:
- `Camera2D` frames the 1920×1080 staging area.
- `Background` is an empty `Node2D` placeholder. The user explicitly said not to build the battle backgrounds; add one only when they ask or supply the art.
- `Units` uses Y-sorting and contains six temporary units using the supplied Tiny RPG Soldier/Orc idle sheets.

Formation, matching the reference screenshot's left/right placement:

| Unit | Position (feet) | Team | Source |
|---|---|---|---|
| `AllyVanguard` | `(205, 505)` | Ally | Soldier idle |
| `AllyBruiser` | `(360, 735)` | Ally | Soldier idle, warmed tint |
| `AllyRanger` | `(565, 625)` | Ally | Soldier idle, gold tint |
| `EnemyStalker` | `(1355, 625)` | Enemy | Orc idle, violet tint, facing left |
| `EnemyGrove` | `(1715, 505)` | Enemy | Orc idle, green tint, facing left |
| `EnemyScrapper` | `(1560, 735)` | Enemy | Orc idle, amber tint, facing left |

The enemy formation is an exact mirror of the ally formation across `x = 960`: each enemy X is `1920 - ally X`, with the same Y and sprite scale.

`BattleUnit` builds its idle `SpriteFrames` from the wide 100×100-frame sheet in `_refresh()`, so each instance only needs an `idle_sheet`. Exports:
- `display_name`, `team`
- `idle_sheet`, `animation_fps`, `idle_phase`
- `sprite_scale`, `facing_left`, `tint`
- `foot_pixel` (default `59`, the character foot line inside the 100 px source frame)

Keep the temporary pack at `Tempt assets/...`; do not restructure or delete it. Swap `idle_sheet` to another sheet from the pack when more unit poses are wanted. The sprite animator uses nearest-neighbour filtering to preserve the pixel art.

Run `tools/battle_smoke_test.gd` after changing unit count, positions, or idle sheets.

---

## 5. Growth model — `CitySimulation`

File: `scripts/city_simulation.gd`  
Group: `city_simulation`  
Signals: `state_changed`, `building_revealed`, `building_selected`, `all_buildings_raised`.

- On `_ready`, it collects every node in the `city_buildings` group. Current starting houses use `TownBuilding`.
- Sorts buildings by `growth_stage`, then name.
- Reveals `starting_buildings` at boot. The scene currently has 3 authored buildings and `starting_buildings = 3`, so the whole starting town is visible immediately.
- `grow_city()` reveals exactly one more building.
- `reset_city()` returns to the start count without animation.
- Population = `base_population` + sum of revealed buildings' `population`. The scene currently sets `base_population = 0`; each starting house contributes 1.
- The HUD reads `3 / 3` and the raise button is temporarily disabled because no fourth building exists yet.

Do not add placeholder halls to change the HUD count. The count follows authored buildings.

### Adding a building (only when instructed)

1. Wait for the user to describe the building they want next.
2. For another square starting-town house, instance `scenes/components/town_building.tscn`; for a different silhouette, wait for explicit instructions before choosing/creating a component.
3. Give it the next agreed `growth_stage` (the next one is `4`).
4. Set `display_name`, `description`, `district`, `population` only as needed; names are not final.
5. Set `building_size` and position exactly as instructed. The middle MAIN_HUB must stay the largest building; no other building may exceed its width or height. Overlap is allowed and expected.
6. Pick a different `window_seed` so its window crop is unique.
7. Choose the layer and sibling order so it draws against the intended neighbours. Later siblings draw in front inside a layer.
8. Run the smoke test. The HUD count adapts automatically.

Do not add a filler building to close a gap. The user is deliberately authoring the town one piece at a time.

### Overlap / depth logic (recorded for later, not fully implemented)

- Smaller buildings may overlap and render in front of larger ones.
- If a medium building overlaps in front of the middle building, the middle building should be treated as a background building.
- Current implementation only expresses this through layer choice and sibling order; there is no automatic depth state yet. Do not build that system until asked.

---

## 6. HUD and interaction

Scene: `scenes/hud.tscn`, script `scripts/hud.gd`.

Layout (the user's requested structure):
- **Top-left — `TopLeft`:** the resources card. `SoulsValue` and `HallsValue` are live simulation counters; `NightValue` is currently static placeholder copy.
- **Top-centre — `EmblemPanel/Emblem`:** the customizable city logo. It uses `scenes/components/city_emblem.tscn` and `scripts/city_emblem.gd`.
- **Top-right — `MenuButton`:** opens `MenuPanel`. `MenuDismiss` is the full-screen click catcher behind it. `MenuCloseButton`, `ResumeButton`, clicking outside, and `Esc` close it.
- **Bottom-left — `CityStatus`:** city age, growth bar/percent, next step, raise button and controls hint. It replaces the old oversized left city panel.
- **Above CityStatus — `UpgradeBox`:** compact upgrade card that appears on housing/main upgrades and remains until reset.
- **Bottom-right — `PortalGroup`:** a deliberately small rift button with caption. The same action is also in the city menu.
- **Bottom-centre — `Toast`:** temporary slim notification pill.

Named nodes (`unique_name_in_owner`) include:
- `SoulsValue`, `HallsValue`, `AgeValue`, `NightValue`
- `GrowthBar`, `GrowthPercent`, `NextLabel`, `RaiseButton`, `Hint`
- `MenuButton`, `MenuPanel`, `MenuDismiss`, `MenuCloseButton`, `ResumeButton`
- `PeopleButton`, `SparkleButton`, `BriefcaseButton`, `HomeButton`, `PortalButton`, `PortalMenuButton`
- `Toast`, `ToastMessage`, `ToastTimer`
- `UpgradeBox`, `UpgradeTitle`, `UpgradeBody`
- `Emblem`, `Modal`

### Customizing the emblem

Select `HUD/Root/EmblemPanel/Emblem` in `main.tscn` (or edit `city_emblem.tscn`):
- `emblem_texture`: assign any Texture2D to replace the built-in monogram with your logo. It is tinted with `accent_color`.
- `monogram`: change the built-in letter(s), default `V`.
- `city_name`: default `VESPERA`.
- `subtitle`: default spaced `THE LAST HAVEN` caption.
- `accent_color`, `line_color`: recolor the crest and ornament lines.
- `show_caption`: hide the name/subtitle while keeping the crest.

The crest and its labels are visible in the editor because the component is `@tool`. The smoke test verifies both a monogram edit and a texture swap.

The HUD finds the simulation via its group, connects signals, and updates text from methods:
`get_population()`, `get_revealed_count()`, `get_total_buildings()`, `get_stage_name()`, `get_next_building()`.

Modals use `CityModal.open(title, body, confirm_text, confirm_callable, cancel_text, cancel_callable)`. Only one modal is needed; the reset confirmation and all info panels share it. Opening a modal from the menu closes the menu first.

UI style:
- Compact deep-wine cards with **2 px pale-pink borders** (3–4 px accent edges), 10–22 px radii, subtle shadows, and more opaque backgrounds for readability.
- Cinzel for display labels, Manrope for UI labels. All HUD text and secondary labels were enlarged and brightened for the 1280×720 game window.
- `modal.tscn` uses the same 2 px border treatment and larger title/body/button text.
- Theme lives in `themes/vespera_theme.tres`.
- Icon art is stored as white line art in `assets/derived/icons/` and tinted pale pink. `menu.svg` and `rift.svg` are new UI icons.

---

## 7. Art direction rules

The user is hand-directing the town one building at a time. These are the established preferences, but the user's latest instruction always wins.

1. **The middle building is the main hub and always the biggest.** It unlocks more main buildings, and no building may ever exceed its width or height.
2. **The starting town is tiny and blocky.** Side houses are square; the middle main hub is a slightly wider block. Detail comes from the window crop, not roof geometry.
3. **Pink background buildings are housing upgrades.** More magenta/plum buildings appear behind when housing is upgraded, and every existing pink grows at the same time. Their heights form a bell curve (tallest at the centre, shorter at the edges) with per-building variance. Roughly 30% use the supplied silhouette tops/widths; the rest are varied rectangles.
4. **Overlap is allowed.** Smaller buildings can overlap and render in front of larger ones.
5. **Window crops come from the user's sheet.** Do not replace them with the procedural `window_lighting` shader unless instructed. Silhouette shapes use the same window sheet, clipped by the silhouette alpha.
6. **Slim towers are a future style, not the current one.** The earlier slim-tower guidelines apply only when the user asks for a tower.
7. **No filler buildings.** Do not restore the previous 14-tower placeholder city.

Current state: three block houses at the bottom centre; middle 140×130 MAIN_HUB (widest and largest, makes unlimited new main buildings), left 104×104 black housing, right 96×96 main. The smaller houses overlap the middle and are drawn in front. Three magenta housing backdrops are seeded in `MidCity` (one shaped); three main buildings are seeded in `ForegroundCity`. On each housing upgrade, all existing pinks resize into the bell-curve skyline and a new one spawns after the seed pool; every third generated pink uses a supplied silhouette. The smoke test verifies the bell growth, shaped/width variety, uncapped spawns, and reset cleanup, and fails if any building exceeds the MAIN_HUB size.

---

## 8. Asset notes

Used:
- `assets/Main Background.png`
- `assets/Icon Assets for UI/Portal.png`
- Original icon PNGs, converted to white line art in `assets/derived/icons/`
- `assets/building assets/window assets thing.png` — the user's re-exported window strip with transparency. `TownBuilding` samples random square crops from it and clips them inside the building shape.
- `assets/building assets/base medium building.png`, `base slim building.png`, `base thicc building.png`, `slim building*.png`, `thicc building.png` — the user's building silhouettes. About one in three generated pinks picks one at random; the alpha defines the roof/width shape and masks the windows. Do not distort them; their width is derived from the texture aspect ratio.
- `Tempt assets/Tiny RPG Character Asset Pack 01 v2.0 -Free Soldier&Orc/.../Soldier with shadows/Soldier_Idle.png` and `Orc with shadows/Orc_Idle.png` — temporary 100 px-frame idle sheets used by `BattleUnit` in `battle.tscn`. Keep the whole Temp pack intact for future animations.
- Manrope + Cinzel variable fonts (`assets/fonts/`), licensed under OFL (license files included)

Not currently used:
- `scripts/window_lighting.gdshader` — legacy procedural window shader for `CityBuilding`; the active starting town uses the user's window PNG.

Do not delete unused reference/asset files; they belong to the project owner.

The full `The Few: Prototype 2 — FINAL` GDD has been read for context, but none of its combat/economy systems are implemented in these prototypes yet. Do not execute those systems unless the user explicitly asks. The battle scene is only a six-unit staging test; it has no turn system, targeting, or combat logic.

The starting-town windows are intentionally a direct crop of the user's window PNG, including its dense line pattern. This is a deliberate art instruction for now, not an error to be replaced with the legacy shader.

---

## 9. Testing and common failures

- The smoke test must print `SMOKE PASS` and exit 0.
- If a new building is invisible: check that it inherits the `city_buildings` group and has a unique `growth_stage`; check its sibling order and z-layer.
- If a building cannot be clicked, inspect `ClickArea/CollisionShape2D`: every instance must own a local rectangle shape matching `building_size`. A shared RectangleShape2D silently collapses click areas.
- If the smoke test reports a building bigger than `MAIN_HUB`, reduce it: the middle building is the size ceiling for the whole town.
- If pinks do not grow on later housing clicks: check `_refresh_background_sizes()` is called from `upgrade_housing()` and that the size tween is not stuck; the smoke test now checks this.
- If the pink skyline is flat or inverted: check `background_peak_start`, `background_peak_growth`, `background_edge_scale`, and that `_refresh_background_sizes()` computes distance from `_main_hub.position.x`.
- If shaped pinks look like plain blocks: check `silhouette_texture` is set, `BodySilhouette` is visible, and `silhouette_body.gdshader` is assigned. Windows must use `mask_enabled`/`roof_ratio` so the roof shape stays solid.
- If pinks never use the shaped variety: `silhouette_every_n_spawns` controls the interval (3 = ~30%); the seed backdrop should already be shaped.
- If the starting-house windows disappear: check `windows_visible`, the `WindowMask/Windows` ColorRect, and that the window PNG imported correctly.
- If the window crop is wrong: change `window_seed` and re-run; the crop is deterministic per building.
- If the windows stop partway up a tall building: check that `WindowMask/Windows` still uses `town_windows.gdshader`; the shader tiles vertically by design.
- If the windows look stretched: ensure `window_scale` is applied consistently; the active shader handles the fixed pixel size.
- If all windows are too bright: lower `window_alpha` or tint them down. For the legacy tower shader, tune `window_lit_ratio` and shader blocks instead.
- If the HUD shows the wrong count, the simulation found fewer/more group members than expected.
- If the city menu will not open/close, check `MenuButton`, `MenuPanel`, `MenuDismiss` and `hud.gd::_set_menu_open()`. The smoke test covers open, close-button, and outside-click dismissal.
- If a custom emblem does not appear, check `EmblemTexture` versus `Monogram`: assigning `emblem_texture` hides the monogram. New SVGs may need one editor import before headless loading.
- If a modal callback fires twice, check `CityModal.close()` and its stored `Callable`s.
- Run `tools/battle_smoke_test.gd` for the battle scene. It checks six units, three per team, exact reference positions and generated idle animations.
- If battle units are invisible, check `idle_sheet` in `BattleUnit`, its generated `Sprite` frames, and `sprite_scale`. Positions are feet positions; `foot_pixel` (default 59) aligns the sprite to the ground.
- **Do not add battle backgrounds or HUD without being asked.** `battle.tscn/Background` is intentionally empty; the user said the background work was unnecessary.
- Do not add ad-hoc runtime building creation. The only permitted runtime spawning is `CitySimulation._spawn_housing_background()` / `_spawn_main_building()`, which instantiate the editor-authored `town_building.tscn` template after the seed pools are exhausted. Everything else remains hand-placed in the scene.

---

## 10. Known limitations / possible next steps

- The portal is atmospheric; it opens a lore modal but no destination scene yet.
- No save system, audio, population simulation, or gated economy yet.
- The HUD is authored for 1920×1080 with `canvas_items`/`expand` stretch. Re-check anchors before targeting unusual aspect ratios.
- The HUD uses compact desktop cards with larger secondary type than the old rail layout. For handheld, scale the UI as a whole and re-check the fixed card offsets rather than changing individual margins.
- With only the three starting houses authored, the HUD reads `3 / 3` and says the town is complete. This is expected until the user supplies the next building; do not invent a fourth.
- Building names and descriptions are temporary placeholders. Do not spend time on lore unless asked.
- The overlap/background promotion rule is only documented, not implemented.
- Housing and main-building clicks are temporary height-gain tests, not a finished economy system.
- The three housing backdrop blocks are seed content; after them, pinks are generated without cap. Tune the bell curve with the `Background Skyline` exports on `Simulation`.
- `battle.tscn` is an unwired staging scene: six temporary Soldier/Orc units in the reference formation, no background, no UI, no combat logic. The user only asked for the units and positions there.
- Battle units reuse two base character sheets with scale/tint variants; replace with real unit art when available.
