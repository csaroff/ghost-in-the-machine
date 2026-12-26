local vehicles = require("vehicles")

-- Charting reveals whole chunks. Without another refresh they fade back to fog.
script.on_nth_tick(37, function()
  for _, vehicle in pairs(vehicles()) do
    if vehicle.valid and vehicle.force.name ~= "neutral" then
      local pos = vehicle.position
      vehicle.force.chart(vehicle.surface, {
        {pos.x - 20, pos.y - 20},
        {pos.x + 20, pos.y + 20}
      })
    end
  end
end)
