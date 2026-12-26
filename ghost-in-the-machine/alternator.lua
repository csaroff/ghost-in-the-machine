local ALTERNATOR = "alternator-equipment"
local INTERVAL = 6 -- 10 Hz; matches 3 kJ buffer at 30 kW (500 J/tick * 6 = 3000 J)
local EFFICIENCY = 0.5
local EPSILON = 1e-3

local vehicles = require("vehicles")

local function matches_fuel_category(item_categories, burner_categories)
  if not item_categories then return false end
  for _, cat in pairs(item_categories) do
    if burner_categories[cat] then return true end
  end
  return false
end

local function ignite_next_fuel(burner)
  local fuel_inv = burner.inventory
  if not (fuel_inv and fuel_inv.valid) then return false end
  local burnt_inv = burner.burnt_result_inventory
  local categories = burner.fuel_categories

  for i = 1, #fuel_inv do
    local stack = fuel_inv[i]
    if stack.valid_for_read then
      local proto = stack.prototype
      if proto.fuel_value > 0 and matches_fuel_category(proto.fuel_categories, categories) then
        local burnt = proto.burnt_result
        if not burnt or (burnt_inv and burnt_inv.can_insert{name = burnt.name, count = 1, quality = stack.quality}) then
          burner.currently_burning = {name = stack.name, quality = stack.quality}
          burner.remaining_burning_fuel = proto.fuel_value
          stack.count = stack.count - 1
          return true
        end
      end
    end
  end
  return false
end

local function consume_fuel(burner, fuel_needed)
  local consumed = 0
  while fuel_needed > EPSILON do
    local remaining = burner.remaining_burning_fuel
    if remaining > EPSILON then
      local take = math.min(fuel_needed, remaining)
      burner.remaining_burning_fuel = remaining - take
      consumed = consumed + take
      fuel_needed = fuel_needed - take

      if burner.remaining_burning_fuel <= EPSILON then
        local current = burner.currently_burning
        if current and current.name.burnt_result and burner.burnt_result_inventory then
          burner.burnt_result_inventory.insert{
            name = current.name.burnt_result.name,
            count = 1,
            quality = current.quality,
          }
        end
        burner.currently_burning = nil
      end
    else
      if not ignite_next_fuel(burner) then
        break
      end
    end
  end
  return consumed
end

local function update_vehicle(vehicle)
  local grid = vehicle.grid
  local alternators = {}
  local demand = 0

  for _, eq in pairs(grid.equipment) do
    if eq.type ~= "equipment-ghost" then
      if eq.name == ALTERNATOR then
        alternators[#alternators + 1] = eq
      else
        local deficit = eq.max_energy - eq.energy
        if deficit > EPSILON then
          demand = demand + deficit
        end
      end
    end
  end

  if demand <= EPSILON then return end

  local already_buffered = 0
  local buffer_room = 0
  for _, alt in ipairs(alternators) do
    already_buffered = already_buffered + alt.energy
    buffer_room = buffer_room + (alt.max_energy - alt.energy)
  end

  local needed_electrical = math.min(demand - already_buffered, buffer_room)
  if needed_electrical <= EPSILON then return end

  local fuel_consumed = consume_fuel(vehicle.burner, needed_electrical / EFFICIENCY)
  local produced = fuel_consumed * EFFICIENCY
  if produced <= EPSILON then return end

  for _, alt in ipairs(alternators) do
    local room = alt.max_energy - alt.energy
    if room > 0 then
      local add = math.min(room, produced)
      alt.energy = alt.energy + add
      produced = produced - add
      if produced <= EPSILON then break end
    end
  end
end

script.on_nth_tick(INTERVAL, function()
  for id, vehicle in pairs(vehicles()) do
    if not vehicle.valid then
      storage.vehicles[id] = nil
    elseif vehicle.grid.count(ALTERNATOR) > 0 then
      update_vehicle(vehicle)
    end
  end
end)
