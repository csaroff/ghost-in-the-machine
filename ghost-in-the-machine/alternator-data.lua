local item_sounds = require("__base__.prototypes.item_sounds")

local CATEGORY = "combustion-vehicle"
local ALTERNATOR = "alternator-equipment"

data:extend{
  {
    type = "equipment-category",
    name = CATEGORY,
  },
  {
    type = "electric-energy-interface-equipment",
    name = ALTERNATOR,
    sprite = {
      filename = "__base__/graphics/icons/electric-engine-unit.png",
      width = 64,
      height = 64,
      priority = "medium",
    },
    shape = {
      width = 2,
      height = 2,
      type = "full",
    },
    energy_source = {
      type = "electric",
      buffer_capacity = "3kJ",
      input_flow_limit = "0W",
      output_flow_limit = "30kW",
      usage_priority = "secondary-output",
    },
    energy_production = "0W",
    energy_usage = "0W",
    gui_mode = "none",
    show_power_production_in_tooltip = false,
    show_power_usage_in_tooltip = false,
    show_stored_energy_in_tooltip = false,
    categories = {CATEGORY},
  },
  {
    type = "item",
    name = ALTERNATOR,
    icon = "__base__/graphics/icons/electric-engine-unit.png",
    place_as_equipment_result = ALTERNATOR,
    subgroup = "equipment",
    order = "a[energy-source]-a[alternator-equipment]",
    inventory_move_sound = item_sounds.electric_large_inventory_move,
    pick_sound = item_sounds.electric_large_inventory_pickup,
    drop_sound = item_sounds.electric_large_inventory_move,
    stack_size = 20,
  },
  {
    type = "recipe",
    name = ALTERNATOR,
    enabled = false,
    energy_required = 10,
    ingredients = {
      {type = "item", name = "engine-unit", amount = 2},
      {type = "item", name = "electronic-circuit", amount = 5},
      {type = "item", name = "copper-cable", amount = 10},
      {type = "item", name = "steel-plate", amount = 5},
    },
    results = {{type = "item", name = ALTERNATOR, amount = 1}},
  },
}

local grids = data.raw["equipment-grid"]
table.insert(grids[data.raw.car.car.equipment_grid].equipment_categories, CATEGORY)

-- The vanilla tank shares its grid with armor. Keep alternators vehicle-only.
local tank = data.raw.car.tank
local tank_grid = table.deepcopy(grids[tank.equipment_grid])
tank_grid.name = "expedition-tank-grid"
table.insert(tank_grid.equipment_categories, CATEGORY)
data:extend{tank_grid}
tank.equipment_grid = tank_grid.name

table.insert(data.raw.technology.automobilism.effects, {
  type = "unlock-recipe",
  recipe = ALTERNATOR,
})
