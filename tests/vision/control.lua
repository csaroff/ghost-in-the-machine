-- Can parked or moving cars and tanks provide local (~20-tile) live map vision
-- outside the base without doing long-range radar scans?

local function chunk_of(pos)
  return {math.floor(pos[1] / 32), math.floor(pos[2] / 32)}
end

local function assert_local_vision(force, surface, center, expected_visible)
  -- Check all four corners of the 20-tile box around the vehicle so chunk
  -- boundaries never leave a blind spot on one side.
  for _, dx in ipairs{-20, 20} do
    for _, dy in ipairs{-20, 20} do
      local chunk = chunk_of{center[1] + dx, center[2] + dy}
      assert(force.is_chunk_charted(surface, chunk),
        "expected chunk "..serpent.line(chunk).." to be charted")
      assert(force.is_chunk_visible(surface, chunk) == expected_visible,
        "expected chunk "..serpent.line(chunk).." visible="..tostring(expected_visible))
    end
  end
end

local function prepare_site(surface, center)
  surface.request_to_generate_chunks(center, 2)
  surface.force_generate_chunk_requests()
  local x, y = center[1], center[2]
  for _, entity in pairs(surface.find_entities_filtered{
    area = {{x - 8, y - 8}, {x + 8, y + 8}},
    force = "neutral"
  }) do
    entity.destroy()
  end
  local tiles = {}
  for i = x - 8, x + 8 do
    for j = y - 8, y + 8 do
      tiles[#tiles + 1] = {name = "grass-1", position = {i, j}}
    end
  end
  surface.set_tiles(tiles)
end

script.on_init(function()
  local s = game.surfaces[1]
  local f = game.forces.player

  -- Place test sites well outside Nauvis's initial charted spawn area.
  storage.car_start = {320, 0}
  storage.car_dest = {448, 0}
  storage.tank_start = {320, 320}
  storage.distant_chunk = {17, 0}

  prepare_site(s, storage.car_start)
  prepare_site(s, storage.car_dest)
  prepare_site(s, storage.tank_start)
  s.request_to_generate_chunks({storage.distant_chunk[1] * 32 + 16, 16}, 1)
  s.force_generate_chunk_requests()

  -- Confirm every site starts uncharted so later visibility can only come from the vehicles.
  for _, pos in ipairs{storage.car_start, storage.car_dest, storage.tank_start} do
    local chunk = chunk_of(pos)
    assert(not f.is_chunk_charted(s, chunk), "site started charted: "..serpent.line(chunk))
    assert(not f.is_chunk_visible(s, chunk), "site started visible: "..serpent.line(chunk))
  end
  assert(not f.is_chunk_charted(s, storage.distant_chunk), "distant chunk started charted")

  -- Placing directly on chunk boundaries (320 = 10*32) exercises cross-chunk local vision.
  storage.car = assert(s.create_entity{name = "car", position = storage.car_start, force = f})
  storage.tank = assert(s.create_entity{name = "tank", position = storage.tank_start, force = f})
  storage.phase = "initial"
end)

script.on_event(defines.events.on_tick, function(event)
  local s = game.surfaces[1]
  local f = game.forces.player

  if storage.phase == "initial" and event.tick == 60 then
    assert_local_vision(f, s, storage.car_start, true)
    assert_local_vision(f, s, storage.tank_start, true)

    -- Chunks just beyond the 20-tile reach must remain uncharted (no wide radar radius).
    assert(not f.is_chunk_charted(s, {11, 0}), "car vision reached too far east")
    assert(not f.is_chunk_charted(s, storage.distant_chunk), "unexpected long-range scan")
    log("PASS car and tank reveal local live map vision")

    -- Move the car to a new site and destroy the tank to test tracking and fade-out.
    assert(storage.car.teleport(storage.car_dest))
    storage.tank.destroy()
    storage.moved_at = event.tick
    storage.phase = "moved"

  elseif storage.phase == "moved" and event.tick == storage.moved_at + 60 then
    assert_local_vision(f, s, storage.car_dest, true)
    log("PASS moved car reveals live vision at its new position")
    storage.phase = "fade"

  elseif storage.phase == "fade" and event.tick == storage.moved_at + 700 then
    -- Factorio fades charted chunks back to fog of war after ~600 ticks unless refreshed.
    assert_local_vision(f, s, storage.car_dest, true)

    local old_car_chunk = chunk_of(storage.car_start)
    assert(f.is_chunk_charted(s, old_car_chunk), "old car chunk should stay charted")
    assert(not f.is_chunk_visible(s, old_car_chunk), "old car chunk should fade to fog of war")

    local old_tank_chunk = chunk_of(storage.tank_start)
    assert(f.is_chunk_charted(s, old_tank_chunk), "old tank chunk should stay charted")
    assert(not f.is_chunk_visible(s, old_tank_chunk), "destroyed tank chunk should fade to fog of war")

    -- Even after >12 seconds, distant chunks must stay uncharted (no long-range sector scan).
    assert(not f.is_chunk_charted(s, storage.distant_chunk), "long-range scan should not occur")
    assert(not f.is_chunk_visible(s, storage.distant_chunk), "distant chunk should not be visible")

    log("TEST PASS cars and tanks maintain local live vision, follow movement, fade when gone, and do not long-range scan")
    storage.phase = "done"
  end
end)
