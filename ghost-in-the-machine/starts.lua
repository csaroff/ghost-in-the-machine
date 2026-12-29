-- New-map loadouts. Items in a cache must be salvaged before the network can use them.
return {
  remnants = {
    ports = {
      {x=-14, y=-8, builders=2, couriers=0},
      {x=-14, y=8, builders=1, couriers=1},
      {x=8, y=-12, builders=1, couriers=1},
      {x=12, y=8, builders=1, couriers=0},
    },
    storage = {
      ["construction-robot"]=20, ["logistic-robot"]=3,
      ["transport-belt"]=200, inserter=30, ["burner-inserter"]=10,
      ["small-electric-pole"]=50, ["wooden-chest"]=10,
      ["iron-plate"]=200, ["copper-plate"]=100, coal=100, wood=50,
    },
    workshop = {["assembling-machine-1"]=4},
    mine = {["electric-mining-drill"]=6, ["stone-furnace"]=8},
  },
}
