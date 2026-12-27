-- Exercise the registered handlers inside the test copy of the mod. The level
-- script can't see another mod's GUI or generate physical keyboard events.
script.on_nth_tick(120, function(event)
  if event.tick ~= 120 then return end
  local player = game.get_player(1)
  local bar = assert(player.gui.top.gitm_speed, "missing remote speed controls")
  local function press(name)
    script.get_event_handler(name){input_name=name, player_index=1}
  end
  local function click(name)
    script.get_event_handler(defines.events.on_gui_click){element=bar[name], player_index=1}
  end
  assert(bar['gitm-speed-1'].toggled)
  -- Fast-forward a construction job, then pause to plan the next one.
  click('gitm-speed-4')
  assert(game.speed == 4 and bar['gitm-speed-4'].toggled)
  press('gitm-pause')
  assert(game.tick_paused and bar['gitm-pause'].toggled and not bar['gitm-speed-4'].toggled)
  local starter = player.surface.find_entities_filtered{name='storage-chest'}[1]
  local site = player.surface.find_non_colliding_position('assembling-machine-1', starter.position, 12, 1)
  player.cursor_ghost = 'assembling-machine-1'
  -- Factorio blocks building while paused. Keep the selected ghost ready to place.
  -- Either input method can resume. Pause preserves speed; a preset replaces it.
  click('gitm-pause')
  assert(not game.tick_paused and game.speed == 4 and bar['gitm-speed-4'].toggled)
  player.build_from_cursor{position=site}
  assert(player.surface.count_entities_filtered{type='entity-ghost',force=player.force} == 1)
  click('gitm-pause')
  for _, speed in ipairs{8, 4, 2, 1} do
    press('gitm-speed-'..speed)
    assert(not game.tick_paused and game.speed == speed and bar['gitm-speed-'..speed].toggled)
  end
  log('TEST PASS speed presets, pause, resume and ghost placement after resuming')
end)
