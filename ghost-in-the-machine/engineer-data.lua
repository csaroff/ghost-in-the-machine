local corpse = data.raw["character-corpse"]["character-corpse"]
local picture = table.deepcopy(corpse.pictures[1])

for _, layer in ipairs(picture.layers) do
  layer.frame_count = nil
  if layer.apply_runtime_tint then
    layer.apply_runtime_tint = nil
    layer.tint = {r = 0.8, g = 0.45, b = 0.1, a = 0.8}
  end
end

data:extend{{
  type = "simple-entity",
  name = "rsi-fallen-engineer",
  icon = corpse.icon,
  icon_size = corpse.icon_size,
  flags = {"placeable-neutral", "placeable-off-grid", "not-rotatable", "not-blueprintable"},
  hidden = true,
  allow_copy_paste = false,
  alert_when_damaged = false,
  max_health = 100,
  collision_box = {{-0.4, -0.4}, {0.4, 0.4}},
  selection_box = table.deepcopy(corpse.selection_box),
  selection_priority = corpse.selection_priority,
  map_color = {r = 0.85, g = 0.5, b = 0.15, a = 1},
  minable = {
    mining_time = 2,
    results = {{type = "item", name = "personal-roboport-equipment", amount = 1}},
  },
  picture = picture,
}}
