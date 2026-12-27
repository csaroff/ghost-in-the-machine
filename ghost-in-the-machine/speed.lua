local speeds = {1, 2, 4, 8}

local function highlight(bar)
  bar["gitm-pause"].toggled = game.tick_paused
  bar["gitm-pause"].caption = game.tick_paused and {"gitm.resume"} or {"gitm.pause"}
  for _, speed in ipairs(speeds) do
    bar["gitm-speed-" .. speed].toggled = not game.tick_paused and game.speed == speed
  end
end

local function show(player)
  if not storage.awakening then return end
  local bar = player.gui.top.gitm_speed
  if not bar then
    bar = player.gui.top.add{type="flow", name="gitm_speed", direction="horizontal"}
    local function button(name, caption, width)
      local element = bar.add{type="button", name=name, caption=caption,
        tooltip={"gitm.binding", {"controls." .. name}, "__CONTROL__" .. name .. "__"}}
      element.style.width = width
    end
    button("gitm-pause", {"gitm.pause"}, 92)
    for _, speed in ipairs(speeds) do
      button("gitm-speed-" .. speed, speed .. "×", 48)
    end
  end
  highlight(bar)
end

local function change(index, speed)
  if not storage.awakening then return end
  if speed then
    if not game.tick_paused and game.speed == speed then return end
    storage.selected_speed = speed
    game.speed = speed
    game.tick_paused = false
  else
    -- Pause entity updates without blocking the map or the resume controls.
    game.tick_paused = not game.tick_paused
  end
  for _, player in pairs(game.connected_players) do
    show(player)
    if player.index ~= index then
      local actor = game.get_player(index)
      if game.tick_paused then
        player.print({"gitm.paused", actor.name})
      else
        player.print({"gitm.changed", actor.name, game.speed})
      end
    end
  end
end

script.on_event("gitm-pause", function(event) change(event.player_index) end)
for _, speed in ipairs(speeds) do
  script.on_event("gitm-speed-" .. speed, function(event) change(event.player_index, speed) end)
end

script.on_event(defines.events.on_gui_click, function(event)
  local button = event.element
  if button and button.valid and button.parent and button.parent.name == "gitm_speed" then
    change(event.player_index, tonumber(button.name:match("^gitm%-speed%-(%d+)$")))
  end
end)

script.on_event(defines.events.on_player_joined_game, function(event)
  if storage.selected_speed and #game.connected_players == 1 then
    game.speed = storage.selected_speed
  end
  show(game.get_player(event.player_index))
end)

script.on_configuration_changed(function()
  for _, player in pairs(game.players) do show(player) end
end)
