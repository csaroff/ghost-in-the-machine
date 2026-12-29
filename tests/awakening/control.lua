-- Run the real Space Age freeplay scripts, including their starter settings.
require('__base__/script/freeplay/control.lua')

script.on_nth_tick(120, function(event)
  local surface = game.surfaces[1]
  local force = game.forces.player
  local function find(name)
    return surface.find_entities_filtered{name=name, force=force}
  end
  if event.tick == 120 then
    local player = assert(game.get_player(1))
    assert(remote.call('freeplay', 'get_disable_crashsite'), 'the wreck would overlap the installation')
    assert(not next(remote.call('freeplay', 'get_created_items')))
    assert(not player.character and player.controller_type == defines.controllers.remote)
    -- Closing the map must not expose a god-mode inventory.
    player.exit_remote_view()
  elseif event.tick == 240 then
    local player = game.get_player(1)
    assert(player.controller_type == defines.controllers.remote, 'escaped remote view')
    assert(#find('character') == 0)
    -- One connected installation, not four independent pools of robots.
    local ports = find('roboport')
    assert(#ports == 4)
    local network = ports[1].logistic_network
    assert(network and network.all_construction_robots == 5 and network.all_logistic_robots == 2,
      'only five builders and two couriers should start deployed')
    assert(#find('recycler') == 0)
    for _,port in pairs(ports) do
      assert(port.logistic_network == network and port.electric_network_id == ports[1].electric_network_id)
    end
    for name, count in pairs{['solar-panel']=24, accumulator=20, radar=1,
      ['passive-provider-chest']=1, ['storage-chest']=1, ['requester-chest']=1} do
      local entities = find(name)
      assert(#entities == count, name)
      for _, entity in pairs(entities) do
        if entity.electric_buffer_size then
          assert(entity.electric_network_id and entity.electric_network_id == ports[1].electric_network_id, name)
        end
      end
    end
    assert(not force.technologies.automation.researched)
    -- Fresh profiles have never unlocked the construction robotics shortcuts.
    assert(not prototypes.shortcut['give-deconstruction-planner'].technology_to_unlock,
      'the deconstruction planner must be usable before researching robotics')
    -- The player can allocate the reserves later and use the empty provider for production.
    local starter = find('storage-chest')[1]
    assert(starter.get_item_count('construction-robot') == 20)
    assert(starter.get_item_count('logistic-robot') == 3)
    assert(starter.get_item_count('personal-roboport-equipment') == 0)
    assert(starter.get_item_count('assembling-machine-1') == 0)
    -- The engineer and both supply caches must be recoverable by ordinary bots.
    local function salvage(name)
      local targets = surface.find_entities_filtered{name=name}
      assert(#targets == 1, name)
      local p = targets[1].position
      surface.deconstruct_area{area={{p.x-0.25,p.y-0.25},{p.x+0.25,p.y+0.25}},force=force,player=player}
      assert(targets[1].to_be_deconstructed(force), name)
    end
    salvage('rsi-fallen-engineer')
    salvage('crash-site-chest-1')
    salvage('rsi-crash-site-chest-2')
  elseif event.tick == 3600 then
    local player = game.get_player(1)
    local starter = find('storage-chest')[1]
    assert(starter.get_item_count('personal-roboport-equipment') == 1)
    assert(starter.get_item_count('assembling-machine-1') == 4)
    assert(starter.get_item_count('electric-mining-drill') == 6)
    assert(starter.get_item_count('stone-furnace') == 8)
    log('PASS robots recovered the engineer’s roboport and both supply caches')
    assert(find('passive-provider-chest')[1].get_inventory(defines.inventory.chest).is_empty())
    -- A player with no inventory must be able to build their first assembler.
    local site = surface.find_non_colliding_position('assembling-machine-1', starter.position, 12, 1)
    player.cursor_ghost = 'assembling-machine-1'
    player.build_from_cursor{position=site}
    assert(#find('entity-ghost') == 1, 'remote cursor did not place the assembler ghost')
  elseif event.tick == 5400 then
    assert(#find('assembling-machine-1') == 1, 'starting robots never built the assembler')
    assert(find('storage-chest')[1].get_item_count('assembling-machine-1') == 3)
    log('PASS first assembler built from the storage chest')
    -- Skip manufacturing the car, but use the real remote player as its driver.
    local site = surface.find_non_colliding_position('car', {0, 18}, 20, 1)
    local car = assert(surface.create_entity{name='car', position=site, force=force, raise_built=true})
    car.get_fuel_inventory().insert{name='coal',count=1}
    local player = game.get_player(1)
    car.set_driver(player)
    assert(player.controller_type == defines.controllers.remote and player.driving)
    car.set_driver(nil)
    assert(not player.character and player.controller_type == defines.controllers.remote)
    log('PASS remote driver entered and left the car')
  elseif event.tick > 5400 and event.tick <= 25200 then
    for _, port in pairs(find('roboport')) do assert(port.energy > 0, 'blackout during the first night') end
    assert(find('radar')[1].energy > 0)
    if event.tick == 25200 then log('TEST PASS awakening') end
  end
end)
