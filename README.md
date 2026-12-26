# Ghost in the Machine

**Authors:** Chaskin Saroff and Dylan Bruening

A Factorio: Space Age mod about building a factory without an engineer. The goal is to reach the edge of the solar system using only remote view, blueprints, construction robots and remotely driven vehicles.

**Prototype — not yet a playable characterless start.** The mod currently enables remote driving for cars and gives them a 4×4 equipment grid. The first experiment asks whether a car can build and supply an outpost beyond the reach of a stationary roboport, without logistic robots or research.

## Run the expedition test

With Factorio 2.1 and Space Age installed, run:

```sh
bash tests/run.sh
```

The runner defaults to the macOS Steam installation. Set `FACTORIO` to the path of the Factorio executable for another installation. Each run creates an isolated `.sandbox.*` directory for its configuration, mods and logs. It does not use your normal saves or mod list.

In the [test scenario](tests/expedition/control.lua), base construction robots install a personal roboport and load the car. Outside base coverage, the car's own robots build a turret, supply ammunition and recover the turret and magazines. The test also measures time to first launch from an empty roboport at a simulated 30 kW.

The test creates item requests through the game API and moves the car directly to the site. It does not verify the remote-view controls, driving, visibility or fuel consumption.

## Next playable slice

Start on Nauvis with four roboports, solar power, construction bots, limited equipment and no character. Build the first factory remotely, then equip a car with a fuel-powered alternator and the starting personal roboport to establish an oil outpost. Keep vanilla research and recipes wherever possible.
