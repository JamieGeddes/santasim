# Santa's Big Night

A family-friendly 3D Santa game for Godot 4.7. Load the sleigh, fly the world, drop presents down chimneys.

- Play: `godot --path .` (first time: `godot --headless --path . --import`)
- Test: `godot --headless --path . -s tests/run_tests.gd`
- Build for the web: `tools/export_web.sh`, then `python3 -m http.server -d build/web` and open <http://localhost:8000>
- Watch a run fly itself: `godot --path . -s src/flight/dev/autopilot.gd -- city 2` (region, then level 0 to 2)
- Design and architecture: [docs/DESIGN.md](docs/DESIGN.md)
- Asset licences: `assets/licences/` (KayKit and Kenney assets CC0, Kenney starter kits MIT, Lilita One OFL 1.1, Godot MIT)

## Controls

| Action | Pad | Keyboard |
|---|---|---|
| Move, steer | Left stick | WASD or arrows |
| Camera (depot) | Right stick | IJKL |
| Pick up, load, land, drop | A | Space |
| Throw (depot) | X | E |
| Boost, slow down | RT, LT | Shift, Ctrl (C on the web) |
| Choose a present | LB, RB | Q, R |
| Pause | Start | Escape |

Buttons are named as on an Xbox pad. The game shows PlayStation and Switch symbols when it detects those pads.

## Web version

Play at <https://jamiegeddes.github.io/santasim/> with a keyboard, in a desktop browser with WebGL 2.
`.github/workflows/web.yml` tests and builds every pull request, and publishes `main` to GitHub Pages.
The export is single-threaded because Pages cannot send the headers that browser threads need.
Browsers use Godot's Compatibility renderer, so lighting differs slightly from the desktop game.
Progress is saved in the browser.
