local function vehicles()
  if storage.vehicles then return storage.vehicles end
  storage.vehicles = {}
  for _, surface in pairs(game.surfaces) do
    for _, vehicle in pairs(surface.find_entities_filtered{name={"car", "tank"}}) do
      storage.vehicles[vehicle.unit_number] = vehicle
    end
  end
  return storage.vehicles
end

script.on_event({
  defines.events.on_built_entity, defines.events.on_robot_built_entity,
  defines.events.script_raised_built, defines.events.on_entity_cloned,
  defines.events.script_raised_revive
}, function(event)
  local vehicle = event.entity or event.destination
  if vehicle.valid and (vehicle.name == "car" or vehicle.name == "tank") then
    vehicles()[vehicle.unit_number] = vehicle
  end
end)

return vehicles
