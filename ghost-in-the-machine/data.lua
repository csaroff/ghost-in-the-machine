data:extend{{
  type = "equipment-grid",
  name = "expedition-car-grid",
  width = 4,
  height = 4,
  equipment_categories = {"armor"}
}}

local car = data.raw.car.car
car.equipment_grid = "expedition-car-grid"
car.allow_remote_driving = true

require("alternator-data")
require("engineer-data")

-- Salvage is the first order, even on profiles that have never researched robotics.
data.raw.shortcut["give-deconstruction-planner"].technology_to_unlock = nil

-- Vanilla wrecks can block robot deconstruction. Give RSI its own salvageable
-- variants without changing wrecks on existing maps or in other scenarios.
local function salvageable(kind, name)
  local wreck = table.deepcopy(data.raw[kind][name])
  wreck.name = "rsi-" .. name
  wreck.minable = wreck.minable or {mining_time = 1}
  wreck.localised_name = wreck.localised_name or {"entity-name." .. name}
  for i, flag in ipairs(wreck.flags) do
    if flag == "not-deconstructable" then table.remove(wreck.flags, i); break end
  end
  data:extend{wreck}
end
salvageable("container", "crash-site-chest-2")
salvageable("container", "crash-site-spaceship")
for i=1,5 do salvageable("simple-entity-with-owner", "crash-site-spaceship-wreck-small-" .. i) end

for i, action in ipairs{"pause", "speed-1", "speed-2", "speed-4", "speed-8"} do
  data:extend{{
    type = "custom-input",
    name = "gitm-" .. action,
    key_sequence = "ALT + " .. (i == 1 and "P" or tostring(i - 1)),
    consuming = "none",
  }}
end
