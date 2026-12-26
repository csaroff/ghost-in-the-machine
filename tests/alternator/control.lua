-- Narrative scenario test for the vehicle alternator:
-- Verifies recipe/tech unlock, car/tank-only 2x2 grid placement,
-- zero fuel draw when idle with no demand, 30 kW at 50% efficiency
-- while idling, battery + roboport charging, linear scaling with
-- multiple alternators, clean fuel exhaustion, and tank support.

local ALTERNATOR = "alternator-equipment"
local ROBOPORT = "personal-roboport-equipment"
local BATTERY = "battery-equipment"
local COAL_ENERGY = 4000000 -- 4 MJ per coal

local function total_fuel_energy(vehicle)
  local burner = vehicle.burner
  local inv = burner.inventory
  local total = burner.remaining_burning_fuel
  for i = 1, #inv do
    local stack = inv[i]
    if stack.valid_for_read then
      total = total + stack.count * stack.prototype.fuel_value
    end
  end
  return total
end

local function assert_near(actual, expected, tol, label)
  local diff = math.abs(actual - expected)
  assert(diff <= tol, string.format(
    "%s: expected %.1f +/- %.1f, got %.1f (diff %.1f)",
    label, expected, tol, actual, diff
  ))
end

local function create_armor_stack(surface, armor_name)
  local chest = assert(surface.create_entity{name = "wooden-chest", position = {20, 0}, force = "player"})
  chest.insert{name = armor_name, count = 1}
  return chest, chest.get_inventory(defines.inventory.chest)[1]
end

script.on_init(function()
  local s = game.surfaces[1]
  s.request_to_generate_chunks({0, 0}, 2)
  s.force_generate_chunk_requests()
  for _, e in pairs(s.find_entities_filtered{area = {{-24, -24}, {24, 24}}, force = "neutral"}) do
    e.destroy()
  end
  local tiles = {}
  for x = -24, 24 do
    for y = -24, 24 do
      tiles[#tiles + 1] = {name = "grass-1", position = {x, y}}
    end
  end
  s.set_tiles(tiles)

  -- 1. Recipe & technology unlock: locked until automobilism, exact ingredients.
  local force = game.forces.player
  local recipe = assert(force.recipes[ALTERNATOR], "alternator recipe must exist")
  assert(not recipe.enabled, "alternator recipe must start disabled before automobilism")

  local expected_ingredients = {
    ["engine-unit"] = 2,
    ["electronic-circuit"] = 5,
    ["copper-cable"] = 10,
    ["steel-plate"] = 5,
  }
  local seen = 0
  for _, ing in pairs(recipe.ingredients) do
    assert(expected_ingredients[ing.name] == ing.amount,
      "unexpected ingredient: " .. ing.name .. " x" .. tostring(ing.amount))
    seen = seen + 1
  end
  assert(seen == 4, "expected exactly 4 ingredients, got " .. tostring(seen))

  force.technologies["automobilism"].researched = true
  assert(recipe.enabled, "automobilism must unlock alternator recipe")
  log("PASS recipe ingredients and automobilism unlock")

  -- 2. Shape (2x2) and placement restrictions (car and tank only).
  local proto = assert(prototypes.equipment[ALTERNATOR], "alternator equipment prototype must exist")
  assert(proto.shape.width == 2 and proto.shape.height == 2, "alternator must be 2x2")

  -- Reject all armors (especially power-armor, which shares vanilla medium-equipment-grid with tank)
  -- and spidertron.
  for _, armor_name in ipairs{"modular-armor", "power-armor", "power-armor-mk2", "mech-armor"} do
    if prototypes.item[armor_name] then
      local chest, stack = create_armor_stack(s, armor_name)
      local grid = assert(stack.grid, armor_name .. " must have an equipment grid")
      assert(grid.put{name = ALTERNATOR} == nil, "alternator must not fit in " .. armor_name)
      chest.destroy()
    end
  end

  local spider = assert(s.create_entity{name = "spidertron", position = {-10, 0}, force = "player"})
  assert(spider.grid.put{name = ALTERNATOR} == nil, "alternator must not fit in spidertron")
  spider.destroy()

  -- Car and tank both accept alternator and retain normal armor equipment support.
  local car = assert(s.create_entity{name = "car", position = {0, 0}, force = "player"})
  local alt1 = assert(car.grid.put{name = ALTERNATOR, position = {0, 0}}, "alternator must fit in car")
  assert(alt1.energy == 0, "freshly placed alternator must start empty (no free energy)")

  local tank = assert(s.create_entity{name = "tank", position = {8, 0}, force = "player"})
  assert(tank.grid.put{name = ALTERNATOR, position = {0, 0}}, "alternator must fit in tank")
  assert(tank.grid.put{name = ROBOPORT, position = {2, 0}}, "tank must still accept armor equipment")
  log("PASS 2x2 car/tank-only placement")

  -- Fuel both vehicles with coal; leave car with no consumers first to verify idle zero-draw.
  assert(car.burner.inventory.insert{name = "coal", count = 3} == 3)
  assert(tank.burner.inventory.insert{name = "coal", count = 1} == 1)

  storage.car = car
  storage.tank = tank
  storage.phase = "idle_no_demand"
  storage.phase_start = 0
  storage.fuel_before = total_fuel_energy(car)
end)

script.on_event(defines.events.on_tick, function(event)
  local car = storage.car
  local tank = storage.tank
  local elapsed = event.tick - storage.phase_start

  -- Phase 1: Parked car with alternator and fuel, but zero grid demand -> zero fuel burned.
  if storage.phase == "idle_no_demand" and elapsed >= 60 then
    local fuel_now = total_fuel_energy(car)
    assert(fuel_now == storage.fuel_before,
      "idling car with no demand burned fuel: " .. tostring(storage.fuel_before - fuel_now))
    assert(car.burner.currently_burning == nil, "should not ignite fuel with zero demand")
    log("PASS zero demand burns zero fuel")

    -- Phase 2: Add an empty roboport and battery to the idling car -> 30 kW at 50% efficiency.
    storage.port = assert(car.grid.put{name = ROBOPORT, position = {2, 0}})
    storage.bat = assert(car.grid.put{name = BATTERY, position = {0, 2}})
    storage.port.energy = 0
    storage.bat.energy = 0
    storage.fuel_before = total_fuel_energy(car)
    storage.phase = "single_demand"
    storage.phase_start = event.tick

  elseif storage.phase == "single_demand" and elapsed >= 600 then
    -- 10 s at 30 kW = 300 kJ electrical; at 50% efficiency = 600 kJ fuel.
    local delivered = storage.port.energy + storage.bat.energy
    local burned = storage.fuel_before - total_fuel_energy(car)
    assert_near(delivered, 300000, 10000, "1 alternator 10s electrical output")
    assert_near(burned, delivered * 2, 10000, "50% efficiency fuel burn")
    assert(storage.port.energy > 0, "roboport should receive charge")
    log(string.format("PASS 1 alternator idling: %.1f kJ delivered from %.1f kJ fuel (%.1f%% eff)",
      delivered / 1000, burned / 1000, (delivered / burned) * 100))

    -- Phase 3: Top up consumers to full -> alternator stops drawing fuel.
    storage.port.energy = storage.port.max_energy
    storage.bat.energy = storage.bat.max_energy
    storage.phase = "settle_full"
    storage.phase_start = event.tick

  elseif storage.phase == "settle_full" and elapsed >= 12 then
    -- Allow one update cycle to settle, then verify zero draw over 2 seconds.
    storage.fuel_before = total_fuel_energy(car)
    storage.phase = "full_no_demand"
    storage.phase_start = event.tick

  elseif storage.phase == "full_no_demand" and elapsed >= 120 then
    local burned = storage.fuel_before - total_fuel_energy(car)
    assert(burned == 0, "full grid should burn zero fuel, burned " .. tostring(burned))
    log("PASS stops burning fuel once grid is full")

    -- Phase 4: Verify battery charging alone (tertiary consumer with no roboport deficit).
    storage.bat.energy = 0
    storage.fuel_before = total_fuel_energy(car)
    storage.phase = "battery_only"
    storage.phase_start = event.tick

  elseif storage.phase == "battery_only" and elapsed >= 180 then
    -- 3 s at 30 kW = 90 kJ into tertiary battery.
    local delivered = storage.bat.energy
    local burned = storage.fuel_before - total_fuel_energy(car)
    assert_near(delivered, 90000, 10000, "battery-only 3s charge")
    assert_near(burned, delivered * 2, 10000, "battery-only 50% efficiency")
    log(string.format("PASS charges tertiary battery: %.1f kJ from %.1f kJ fuel",
      delivered / 1000, burned / 1000))

    -- Phase 5: Multiple alternators (2x 30 kW = 60 kW) scale linearly.
    assert(car.grid.put{name = ALTERNATOR, position = {2, 2}}, "second alternator must fit in car")
    storage.port.energy = 0
    storage.bat.energy = 0
    storage.fuel_before = total_fuel_energy(car)
    storage.phase = "double_demand"
    storage.phase_start = event.tick

  elseif storage.phase == "double_demand" and elapsed >= 600 then
    -- 10 s at 60 kW = 600 kJ electrical; at 50% efficiency = 1200 kJ fuel.
    local delivered = storage.port.energy + storage.bat.energy
    local burned = storage.fuel_before - total_fuel_energy(car)
    assert_near(delivered, 600000, 20000, "2 alternators 10s electrical output")
    assert_near(burned, delivered * 2, 20000, "2 alternators 50% efficiency")
    log(string.format("PASS 2 alternators: %.1f kJ delivered from %.1f kJ fuel",
      delivered / 1000, burned / 1000))

    -- Phase 6: Fuel exhaustion -> exact energy conservation, then 0 W when empty.
    car.burner.inventory.clear()
    car.burner.currently_burning = "coal"
    car.burner.remaining_burning_fuel = 20000 -- 20 kJ fuel -> at most 10 kJ electrical
    storage.port.energy = 0
    storage.bat.energy = 0
    -- Drain any residual energy in alternator buffers before measuring exhaustion.
    for _, eq in pairs(car.grid.equipment) do
      if eq.name == ALTERNATOR then eq.energy = 0 end
    end
    storage.phase = "exhaustion"
    storage.phase_start = event.tick

  elseif storage.phase == "exhaustion" and elapsed >= 120 then
    assert(car.burner.remaining_burning_fuel == 0, "fuel should be completely exhausted")
    assert(car.burner.currently_burning == nil, "currently_burning should be nil after exhaustion")
    assert_near(storage.port.energy, 10000, 500, "exhaustion delivers exact 50% of 20 kJ fuel")
    storage.energy_at_empty = storage.port.energy
    storage.phase = "empty_hold"
    storage.phase_start = event.tick

  elseif storage.phase == "empty_hold" and elapsed >= 60 then
    assert(storage.port.energy == storage.energy_at_empty, "empty vehicle must not generate energy")
    log("PASS fuel exhaustion conserves energy and stops cleanly")

    -- Phase 7: Verify tank also powered its roboport from its coal at 50% efficiency.
    local tank_port = assert(tank.grid.get{2, 0})
    local tank_burned = COAL_ENERGY - total_fuel_energy(tank)
    assert(tank_port.energy > 300000, "tank alternator should have charged tank roboport")
    assert_near(tank_burned, tank_port.energy * 2, 10000, "tank 50% efficiency")
    log(string.format("PASS tank alternator: %.1f kJ delivered from %.1f kJ fuel",
      tank_port.energy / 1000, tank_burned / 1000))

    log("TEST PASS alternator")
    storage.phase = "done"
  end
end)
