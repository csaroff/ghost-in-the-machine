-- Charting reveals whole chunks. Without another refresh they fade back to fog.

local VISION_RADIUS = 20
local REFRESH_INTERVAL = 37

local function refresh_vehicle_vision()
  for _, surface in pairs(game.surfaces) do
    for _, vehicle in pairs(surface.find_entities_filtered{name = {"car", "tank"}}) do
      if vehicle.valid and vehicle.force.name ~= "neutral" then
        local pos = vehicle.position
        vehicle.force.chart(surface, {
          {pos.x - VISION_RADIUS, pos.y - VISION_RADIUS},
          {pos.x + VISION_RADIUS, pos.y + VISION_RADIUS}
        })
      end
    end
  end
end

script.on_nth_tick(REFRESH_INTERVAL, refresh_vehicle_vision)
