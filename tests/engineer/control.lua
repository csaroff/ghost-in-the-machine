-- Narrative scenario test for the salvageable fallen engineer corpse:
-- Verifies prototype footprint, selectability, mining result, persistence
-- without timeout or handouts, and real construction-robot deconstruction
-- delivering exactly 1 normal personal-roboport-equipment into storage.

local CORPSE = "rsi-fallen-engineer"
local REWARD = "personal-roboport-equipment"

script.on_init(function()
  local s = game.surfaces[1]
  s.request_to_generate_chunks({0, 0}, 2)
  s.force_generate_chunk_requests()
  for _, e in pairs(s.find_entities_filtered{area = {{-16, -16}, {16, 16}}, force = "neutral"}) do
    e.destroy()
  end
  local tiles = {}
  for x = -16, 16 do
    for y = -16, 16 do
      tiles[#tiles + 1] = {name = "grass-1", position = {x, y}}
    end
  end
  s.set_tiles(tiles)

  -- 1. Prototype checks: selectable 1x1 salvage entity yielding exactly 1 personal roboport.
  local proto = assert(prototypes.entity[CORPSE], CORPSE .. " prototype must exist")
  assert(proto.type == "simple-entity", "expected simple-entity, got " .. proto.type)
  assert(proto.selectable_in_game, CORPSE .. " must be selectable")
  assert(proto.tile_width == 1 and proto.tile_height == 1,
    string.format("expected 1x1 footprint, got %dx%d", proto.tile_width, proto.tile_height))
  assert(proto.mineable_properties.minable, CORPSE .. " must be mineable")
  local products = proto.mineable_properties.products
  assert(products and #products == 1, "expected exactly 1 mining product")
  assert(products[1].name == REWARD and products[1].amount == 1,
    string.format("expected 1 %s, got %s x%s", REWARD, tostring(products[1].name), tostring(products[1].amount)))
  log("PASS prototype footprint, selectability, and mining product")

  -- 2. Set up a real roboport network with 1 construction robot, an empty storage chest, and the corpse.
  local port = assert(s.create_entity{name = "roboport", position = {-4, 0}, force = "player"})
  assert(port.get_inventory(defines.inventory.roboport_robot).insert{name = "construction-robot", count = 1} == 1)
  local chest = assert(s.create_entity{name = "storage-chest", position = {0, 4}, force = "player"})
  local corpse = assert(s.create_entity{name = CORPSE, position = {4, 0}, force = "neutral"})

  storage.port = port
  storage.chest = chest
  storage.corpse = corpse
  storage.phase = "persist"
end)

script.on_event(defines.events.on_tick, function(event)
  if storage.phase == "done" then return end
  storage.port.energy = 100000000

  -- 3. Wait 10 seconds to confirm no timeout/decay and no automatic handout.
  if storage.phase == "persist" and event.tick >= 600 then
    assert(storage.corpse.valid, "corpse must not expire before deconstruction")
    assert(storage.chest.get_inventory(defines.inventory.chest).is_empty(),
      "storage chest must remain empty before deconstruction")
    assert(storage.corpse.order_deconstruction("player"), "player force must be able to mark corpse for deconstruction")
    log("PASS corpse persists without timeout or handouts; deconstruction ordered")
    storage.phase = "salvaging"

  -- 4. Wait for the construction robot to mine the corpse, deliver the roboport to storage, and return.
  elseif storage.phase == "salvaging" and event.tick % 30 == 0 then
    local inv = storage.chest.get_inventory(defines.inventory.chest)
    local robots_home = storage.port.get_inventory(defines.inventory.roboport_robot).get_item_count("construction-robot")
    if not storage.corpse.valid and not inv.is_empty() and robots_home == 1 then
      local contents = inv.get_contents()
      assert(#contents == 1, "expected exactly 1 item stack in storage, got " .. tostring(#contents))
      assert(contents[1].name == REWARD, "expected " .. REWARD .. ", got " .. tostring(contents[1].name))
      assert(contents[1].count == 1, "expected count 1, got " .. tostring(contents[1].count))
      assert(contents[1].quality == "normal", "expected normal quality, got " .. tostring(contents[1].quality))
      log("PASS construction robot salvaged 1 normal personal-roboport-equipment into storage")
      log("TEST PASS engineer")
      storage.phase = "done"
    end
  end
end)
