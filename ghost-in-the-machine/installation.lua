local supplies = {
  ["assembling-machine-1"] = 4, ["electric-mining-drill"] = 6, ["stone-furnace"] = 8,
  ["transport-belt"] = 200, inserter = 30, ["burner-inserter"] = 10,
  ["small-electric-pole"] = 50, ["wooden-chest"] = 10,
  ["iron-plate"] = 200, ["copper-plate"] = 100, coal = 100, wood = 50,
  ["personal-roboport-equipment"] = 1
}

return function(surface, force)
  local origin = force.get_spawn_position(surface)
  surface.request_to_generate_chunks(origin, 1)
  surface.force_generate_chunk_requests()

  -- Clear only the tiles occupied by each building. Leave nearby ore intact.
  local function place(name, x, y)
    local pos = {x = math.floor(origin.x) + x, y = math.floor(origin.y) + y}
    local prototype = prototypes.entity[name]
    local w, h = prototype.tile_width / 2, prototype.tile_height / 2
    local area = {{pos.x-w, pos.y-h}, {pos.x+w, pos.y+h}}
    for _, e in pairs(surface.find_entities_filtered{area=area, type={"tree", "simple-entity", "cliff"}}) do
      e.destroy()
    end
    local fill = {}
    for _, tile in pairs(surface.find_tiles_filtered{area=area, collision_mask="water_tile"}) do
      fill[#fill+1] = {name="landfill", position=tile.position}
    end
    if #fill > 0 then surface.set_tiles(fill) end
    return assert(surface.create_entity{name=name, position=pos, force=force})
  end

  for _, y in ipairs{-12.5, -9.5, -6.5, -3.5} do
    for _, x in ipairs{-8.5, -5.5, -1.5, 1.5, 5.5, 8.5} do
      place("solar-panel", x, y)
    end
  end
  for x = -9, 9, 2 do
    place("accumulator", x, 6)
    place("accumulator", x, 8)
  end
  for _, x in ipairs{-11.5, -3.5, 3.5, 11.5} do
    for _, y in ipairs{-11.5, -3.5, 3.5, 11.5} do
      place("medium-electric-pole", x, y)
    end
  end

  place("radar", 0.5, 12.5)
  place("recycler", 6, 0)
  place("storage-chest", 0.5, 0.5)
  place("requester-chest", 2.5, 0.5)
  local provider = place("passive-provider-chest", -1.5, 0.5)
  for name, count in pairs(supplies) do
    assert(provider.insert{name=name, count=count} == count)
  end

  local count = 7
  for _, x in ipairs{-16, 16} do
    for _, y in ipairs{-16, 16} do
      local port = place("roboport", x, y)
      -- Precharge the ports so their initial draw doesn't overwhelm the array.
      port.energy = port.electric_buffer_size
      port.get_inventory(defines.inventory.roboport_robot).insert{name="construction-robot", count=count}
      count = 6
    end
  end
end
