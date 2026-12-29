local starts = require('starts')
local ruins = require('ruins')

-- Prefer an intact patch of land near spawn. On a shoreline, fill only the
-- tiles under equipment, never the whole square or the optional wreckage.
local function choose_site(surface, spawn)
  surface.request_to_generate_chunks(spawn, 2)
  surface.force_generate_chunk_requests()
  local best, lowest
  for _, dx in ipairs{0, -8, 8, -16, 16} do
    for _, dy in ipairs{0, -8, 8, -16, 16} do
      local x, y = math.floor(spawn.x) + dx, math.floor(spawn.y) + dy
      local area = {{x-16,y-16},{x+16,y+16}}
      if surface.count_tiles_filtered{area=area, name='out-of-map'} == 0 then
        local water = surface.count_tiles_filtered{area=area, collision_mask='water_tile'}
        local ore = surface.count_entities_filtered{area=area, type='resource'}
        local cost = 5*water + ore + math.abs(dx) + math.abs(dy)
        if not best or cost < lowest then best, lowest = {x=x,y=y}, cost end
      end
    end
  end
  return assert(best, 'Remnants needs a 32×32 buildable area near spawn')
end

return function(surface, force)
  local start = starts[settings.global['rsi-difficulty'].value]
  assert(#start.ports >= 2, 'Expansion requires a second roboport')
  local origin = choose_site(surface, force.get_spawn_position(surface))
  local function place(name, x, y, contents)
    local pos = {x=origin.x+x, y=origin.y+y}
    local prototype = prototypes.entity[name]
    local w, h = prototype.tile_width/2, prototype.tile_height/2
    local area = {{pos.x-w,pos.y-h},{pos.x+w,pos.y+h}}
    for _, e in pairs(surface.find_entities_filtered{area=area, type={'tree','simple-entity','cliff'}}) do
      e.destroy()
    end
    local fill = {}
    for _, tile in pairs(surface.find_tiles_filtered{area=area, collision_mask='water_tile'}) do
      fill[#fill+1] = {name='landfill', position=tile.position}
    end
    if #fill > 0 then surface.set_tiles(fill, false, false, false, false) end
    local entity = assert(surface.create_entity{name=name, position=pos, force=force}, name)
    for item, count in pairs(contents or {}) do
      assert(entity.insert{name=item,count=count} == count, item)
    end
    return entity
  end

  for _, x in ipairs{-12.5,-4.5,3.5,11.5} do
    for _, y in ipairs{-12.5,-4.5,3.5,11.5} do place('medium-electric-pole',x,y) end
  end
  -- Two surviving solar fields, separated by the old access road.
  for _, y in ipairs{-10.5,-7.5,-2.5,0.5,5.5,8.5} do
    for _, x in ipairs{-10.5,-7.5,-2.5,0.5} do place('solar-panel',x,y) end
  end
  for _, y in ipairs{-15,-13,13,15} do
    for _, x in ipairs{-10,-8,-6,-3,-1} do place('accumulator',x,y) end
  end
  place('radar',8.5,-6.5)
  place('storage-chest',4.5,0.5,start.storage)
  place('passive-provider-chest',4.5,1.5)
  place('requester-chest',4.5,2.5)
  place('rsi-fallen-engineer',7.5,1.5)
  place('crash-site-chest-1',6.5,8.5,start.workshop)
  place('rsi-crash-site-chest-2',13.5,-6.5,start.mine)
  for _, spec in ipairs(start.ports) do
    local port = place('roboport',spec.x,spec.y)
    port.energy = port.electric_buffer_size
    local bots = port.get_inventory(defines.inventory.roboport_robot)
    bots.insert{name='construction-robot', count=spec.builders}
    if spec.couriers > 0 then bots.insert{name='logistic-robot', count=spec.couriers} end
  end
  ruins(surface, force, origin)
  return origin
end
