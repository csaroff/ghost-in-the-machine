-- With no research or logistic bots, can a parked car leave home equipped
-- and then build, arm and recover a turret beyond the base's reach?
local inv = defines.inventory
local equipment = "personal-roboport-equipment"

local function order(target, plan)
  assert(target.surface.create_entity{
    name="item-request-proxy", position=target.position, force="player",
    target=target, modules=plan
  })
end

local function delivery(name, inventory, slot, count)
  return {id={name=name}, items={in_inventory={{inventory=inventory, stack=slot, count=count}}}}
end

script.on_init(function()
  local s = game.surfaces[1]
  s.request_to_generate_chunks({48,0}, 4)
  s.force_generate_chunk_requests()
  local tiles = {}
  for _, x in ipairs{0,96} do
    for _, entity in pairs(s.find_entities_filtered{area={{x-14,-12},{x+14,12}},force="neutral"}) do
      entity.destroy()
    end
    for i=x-14,x+14 do
      for j=-12,12 do tiles[#tiles+1]={name="grass-1",position={i,j}} end
    end
  end
  s.set_tiles(tiles)
  local function place(name,x,y)
    return assert(s.create_entity{name=name,position={x,y},force="player"})
  end
  storage.port = place("roboport",-6,0)
  storage.port.get_inventory(inv.roboport_robot).insert{name="construction-robot",count=10}
  local chest = place("passive-provider-chest",0,4)
  for name,count in pairs{[equipment]=1,["alternator-equipment"]=1,coal=10,["construction-robot"]=2,["gun-turret"]=1,["firearm-magazine"]=5} do
    assert(chest.insert{name=name,count=count} == count)
  end
  storage.car = place("car",4,0)
  storage.phase = "loading"
end)

script.on_event(defines.events.on_tick,function(event)
  local car = storage.car
  local trunk = car.get_inventory(inv.car_trunk)
  storage.port.energy = 100000000
  if event.tick == 60 then
    -- These are item ghosts, not free inserts into the car.
    assert(car.grid.put{name=equipment,ghost=true,position={0,0}})
    assert(car.grid.put{name="alternator-equipment",ghost=true,position={2,0}})
    order(car,{
      {id={name=equipment},items={grid_count=1}},
      {id={name="alternator-equipment"},items={grid_count=1}},
      delivery("coal",inv.fuel,0,10),
      delivery("construction-robot",inv.car_trunk,0,2),
      delivery("gun-turret",inv.car_trunk,1,1),
      delivery("firearm-magazine",inv.car_trunk,2,5)
    })
  end
  local port = car.grid.get{0,0}
  if storage.phase == "cold start" then
    if trunk.get_item_count("construction-robot") < 2 then
      log("PASS first launch after "..((event.tick-storage.start)/60).." s away from home")
      storage.phase = "building"
    end
  end
  if event.tick % 60 ~= 0 then return end
  if storage.phase == "loading" then
    if event.tick == 2400 then
      log("Loading: "..serpent.line(car.item_request_proxy and car.item_request_proxy.insert_plan).." energy="..port.energy.." fuel="..car.get_fuel_inventory().get_item_count("coal").." burning="..car.burner.remaining_burning_fuel)
    end
    if not port or port.name ~= equipment or trunk.get_item_count("construction-robot") ~= 2
      or trunk.get_item_count("gun-turret") ~= 1 or trunk.get_item_count("firearm-magazine") ~= 5
      or car.get_fuel_inventory().get_item_count("coal") < 9
      or car.grid.get{2,0}.name ~= "alternator-equipment" then return end
    log("PASS base bots installed equipment and delivered fuel, bots, turret and magazines")
    -- Skip the drive, but let the car charge entirely from the delivered coal.
    assert(car.teleport({96,0}))
    storage.start = event.tick
    assert(car.surface.create_entity{name="entity-ghost",inner_name="gun-turret",position={104,0},force="player"})
    storage.phase = "cold start"
  elseif storage.phase == "building" then
    local turret = car.surface.find_entity("gun-turret",{104,0})
    if not turret then return end
    log("PASS car built turret outside base coverage")
    storage.turret = turret
    order(turret,{delivery("firearm-magazine",inv.turret_ammo,0,5)})
    storage.phase = "arming"
  elseif storage.phase == "arming" then
    if storage.turret.get_inventory(inv.turret_ammo).get_item_count("firearm-magazine") ~= 5 then return end
    assert(trunk.get_item_count("firearm-magazine") == 0)
    log("PASS car bots delivered five magazines to turret")
    assert(storage.turret.order_deconstruction("player"))
    storage.phase = "recovering"
  elseif storage.phase == "recovering" and not storage.turret.valid and trunk.get_item_count("gun-turret") == 1
    and trunk.get_item_count("construction-robot") == 2 then
    -- The car can also use these magazines in its own gun.
    local gun = car.get_inventory(inv.car_ammo).get_item_count("firearm-magazine")
    local cargo = trunk.get_item_count("firearm-magazine")
    assert(gun + cargo == 5)
    log("TEST PASS recovered turret and both robots; ammo in gun="..gun..", trunk="..cargo)
    storage.phase = "done"
  end
end)
