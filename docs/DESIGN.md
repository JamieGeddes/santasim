# Santa's Big Night: design and build contract

Family-friendly 3D Santa game. Godot 4.7.2, GDScript, single player, controller first, macOS first.

## Loop
Menu -> world map (choose region and difficulty) -> depot (load presents) -> flight (find beacons, land)
-> chimney drop (at each house) -> results (stars, unlocks) -> map.

## Rules for everything
- UK English in text, comments and docs. No em-dashes. No violence, no harsh failure, mishaps are slapstick.
- Playable entirely by pad. Use the actions in `src/core/controls.gd`; never read raw buttons.
- Difficulty numbers come only from `src/core/tuning.gd` through `Game.tune(key)`. A time of 0.0 means no timer.
- Never rely on colour alone: presents also differ by shape and icon.
- Statically typed GDScript, tabs, small files. No third-party addons or new downloads.
- 1 unit = 1 metre, Y up, characters and vehicles face -Z in Godot.

## Scale and camera (user requirement)
- Characters are realistic size: Santa 1.75 m, elves 1.1 m, reindeer 1.4 m at the shoulder.
- Buildings are in true proportion: KayKit village models x8, city models x6 (tune by door height, about 2.1 m).
- The camera is high and wide so the world dominates. Santa is about 8-10% of screen height in the depot
  and on rooftops. Sleigh and reindeer span about 15% of screen width in flight.

## Look
Night before Christmas: deep blue sky, moon, stars, warm glowing windows, fairy lights, soft fog, glow enabled.
Saturated toy-like colours, chunky rounded shapes. Target 60 fps at 1440p on an M4; use MultiMesh for repeated scenery.

## Custom models (`assets/models/custom/*.glb`, made by `tools/blender/*.py`)
Origin at the base centre, metres, facing -Z in Godot after import.
| File | Notes |
|---|---|
| santa, elf | Rigged. Actions: idle, walk, run, carry_idle, carry_walk, cheer, throw (santa only) |
| reindeer | Rigged. Actions: idle, gallop. Named mesh "Nose" so the leader can have a red one |
| sleigh | 1.6 m wide, 3.2 m long. Empties: Seat, Cargo, Harness |
| present_box, present_teddy, present_rocket, present_ball | 0.5-0.6 m, colours from `Presents.COLOURS` |
| chimney | 1.2 m wide, 1.6 m tall, open top |
| palm, coast_house_a, coast_house_b, coast_house_c, beach_hut, sailing_boat, lighthouse | Coast region. Flat roofs on houses |
| pine_snowy, snowman, candy_cane, workshop, conveyor, sack, goose, star, lamp_post | Depot, village, pickups, hazard |

## Interfaces
- `Game`: `start_run(id)`, `orders`, `cargo`, `add_cargo(kind)`, `take_cargo(kind)`, `record_delivery(kind, wanted, accuracy)`,
  `add_score`, `stars_collected`, `finish_run()`, `go(menu|map|depot|flight|results)`, `rumble()`.
- `Audio.play(name)`, `Audio.music(name)`: missing files are skipped.
- `RegionWorld` and `DeliveryHouse` in `src/regions`. Flight instances `Game.REGIONS[id].scene`, calls
  `assign_orders(Game.orders)`, and flies to `landing_anchor`.
- `res://scenes/ui/pause_menu.tscn`: CanvasLayer, handles the pause action itself. Depot and flight instance it if it exists.
- Button prompts: `src/ui/prompt_label.gd`
  (`class_name PromptLabel extends HBoxContainer`, `setup(action: String, text: String)`), which swaps pad and keyboard glyphs.
- The chimney drop is `scenes/flight/chimney_drop.tscn`, root method `begin(house: DeliveryHouse)`, signal `finished(house)`.

## Sound names
SFX: ui_move, ui_accept, ui_back, pickup, place, throw, drop_good, drop_perfect, drop_miss, star, boost, bump, land,
bells, hohoho, honk, timer_tick, cheer. Music: menu, depot, flight_village, flight_city, flight_coast, results.

## Ownership
| Area | Paths |
|---|---|
| Models | `tools/blender`, `assets/models/custom` |
| Depot | `src/depot`, `scenes/depot` |
| Flight and drop | `src/flight`, `src/delivery`, `scenes/flight` |
| Regions | `src/regions`, `scenes/regions` |
| UI and audio | `src/ui`, `scenes/ui`, `assets/audio`, `tools/audio` |
| Core, project.godot, docs, tests/run_tests.gd | Lead only |

## Checks
- Tests: `godot --headless --path . -s tests/run_tests.gd` runs every `tests/test_*.gd` (methods named `test_*`,
  returning an error String, empty when passing).
- Screenshot: `godot --path . -s tools/capture.gd -- res://scene.tscn /abs/out.png 90` renders 90 frames, then saves.
