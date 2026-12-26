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
