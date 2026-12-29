require("vision")
require("alternator")
require("speed")
local install = require("installation")
local controllers = defines.controllers

script.on_init(function()
  -- Don't convert existing factories or unrelated scenarios.
  if not remote.interfaces.freeplay or remote.call("freeplay", "get_init_ran") then return end
  storage.awakening = true
  remote.call("freeplay", "set_disable_crashsite", true)
  remote.call("freeplay", "set_skip_intro", true)
  remote.call("freeplay", "set_created_items", {})
  remote.call("freeplay", "set_respawn_items", {})
end)

script.on_event(defines.events.on_player_created, function(event)
  if not storage.awakening then return end
  local player = game.get_player(event.player_index)
  local character = player.character
  player.set_controller{type=controllers.god}
  if character then character.destroy() end
  if not storage.installed then
    storage.site = install(game.surfaces[1], game.forces.player)
    storage.installed = true
  end
  player.toggle_menu_leaves_remote_view = false
  player.set_controller{type=controllers.remote, surface=game.surfaces[1],
    position=storage.site or game.forces.player.get_spawn_position(game.surfaces[1])}
  if storage.site and event.player_index == 1 then player.print({"gitm.salvage"}) end
  player.print({"gitm.welcome"})
end)

script.on_event(defines.events.on_player_controller_changed, function(event)
  if not storage.awakening or event.old_type ~= controllers.remote then return end
  local player = game.get_player(event.player_index)
  if player.controller_type == controllers.god then
    player.set_controller{type=controllers.remote}
  end
end)
