# Recursive Self Improvement

**Authors:** Chaskin Saroff and Dylan Bruening

Play Factorio: Space Age without an engineer. Place ghosts from the map, send construction bots to build a factory, then drive beyond the reach of your first four roboports.

**Nauvis playtest · Factorio 2.1 + Space Age.** Start a new Freeplay map. The mod doesn't convert existing factories into characterless starts. Planetary vehicle drops and a complete progression audit are still ahead; this isn't a verified path to the solar system edge yet.

## Install

Copy the inner `ghost-in-the-machine` folder (the one containing `info.json`) into your [Factorio mods directory](https://wiki.factorio.com/Application_directory). On macOS, `make link` links the checkout there instead. Restart Factorio, enable **Recursive Self Improvement** and **Space Age**, then select **Single player → New game → Freeplay**.

**RSI applies to every Freeplay preset.** Look for the `RSI —` prefix on the built-in map presets. Disable the mod before starting or loading a standard Freeplay game.

## Time controls

Use the top-left buttons or rebind these shortcuts in **Settings → Controls**. On Mac, Alt is Option.

| Shortcut | Action |
| --- | --- |
| Alt+P | Pause or resume at the previous speed |
| Alt+1 / Alt+2 / Alt+3 / Alt+4 | Run at 1× / 2× / 4× / 8×, including from pause |

Pause to inspect the factory; resume to place ghosts. Speed changes affect everyone in multiplayer, including the biters. Other players get a notification when you change speed. The selected speed is a target, not a guarantee of performance.

## Remnants · Standard

The engineer survived the crash. The eastern wall didn't hold. Four roboports are still online, with 5 construction bots and 2 logistic bots active. The yellow storage chest holds 20 more builders, 3 more couriers and the basic supplies. No research is granted.

Use the **deconstruction planner** (Alt+D) on three targets individually. The robots bring the salvage to the yellow chest.

| Target | Salvage |
| --- | --- |
| Fallen engineer on the road east of storage | 1 personal roboport |
| Capsule by the ruined assemblers to the south | 4 assemblers |
| Capsule near the wrecked drill to the northeast | 6 electric drills and 8 furnaces |

New maps need a 32×32 area near spawn. The installation favors dry land and avoids ore where possible. The ship and loose wreckage only appear where they fit. Existing saves keep their current base.

## Your first expedition

1. Hover over a recovered building in storage and press **Q** to place its ghost. Smelt 50 iron plates and 10 copper plates, then manufacture a lab.
2. Leave space in storage for deconstruction. Feed finished buildings into the empty red passive provider so construction robots can use them. There are no protected buildings, replacement kits or emergency power sources.
3. Research Automobilism and build a car and a vehicle alternator. Fit the starting personal roboport and up to three 2×2 alternators in the car's 4×4 grid. Each alternator supplies up to 30 kW from the vehicle's fuel, even when parked. Allow about four minutes for the first launch from an empty roboport with one alternator.
4. Load fuel, construction bots and supplies before leaving. Cars and tanks provide local map vision. Park near your ghosts; the vehicle's bots build from its trunk. Request magazines in a turret's ammo slot to arm it once. Continuous resupply still needs automation.

## Development

`make test` runs the isolated [freeplay start](tests/awakening/control.lua), [terrain](tests/terrain/check.lua), [salvage](tests/engineer/control.lua), [alternator](tests/alternator/control.lua), [construction expedition](tests/expedition/control.lua), [time controls](tests/speed/check.lua) and [vehicle vision](tests/vision/control.lua) scenarios. Run one with `bash tests/run.sh expedition`. Set `FACTORIO` to your executable if not using the default macOS Steam installation.

The tests use the Factorio engine and real robots, but create inventory requests by script, not mouse clicks. Each run writes logs to its own `.sandbox.*` folder, separate from your saves and mods. `make package` exports the committed mod from `HEAD` to `dist/` as a versioned zip.
