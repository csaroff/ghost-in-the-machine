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

for i, action in ipairs{"pause", "speed-1", "speed-2", "speed-4", "speed-8"} do
  data:extend{{
    type = "custom-input",
    name = "gitm-" .. action,
    key_sequence = "ALT + " .. (i == 1 and "P" or tostring(i - 1)),
    consuming = "none",
  }}
end
