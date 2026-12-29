local install = require("installation")
script.on_nth_tick(60, function(event)
  if event.tick == 60 then
    for _, name in ipairs{"shore", "ribbon", "island"} do
      local s = game.create_surface(name, {seed=9182, width=128, height=32, autoplace_controls={}})
      s.request_to_generate_chunks({0,0}, 2)
      s.force_generate_chunk_requests()
      -- Leave a clear landing strip for the full ship on the dry ribbon only.
      if name == 'ribbon' then
        for _, e in pairs(s.find_entities_filtered{area={{-64,-16},{64,16}},force='neutral'}) do e.destroy() end
      end
      local tiles = {}
      for x=-64,63 do
        for y=-16,15 do
          local wet = (name == "shore" and x < -2) or (name == "island" and x*x+y*y > 16)
          tiles[#tiles+1] = {name=wet and "water" or "grass-1", position={x,y}}
        end
      end
      s.set_tiles(tiles, true, true)
      -- The installation must not consume nearby ore or fill the whole map.
      s.create_entity{name="iron-ore", position={3.5,0.5}, amount=1777}
      install(s,game.forces.player)
      assert(s.find_entity("iron-ore",{3.5,0.5}).amount == 1777)
      assert(s.get_tile(-50,0).name == (name == "ribbon" and "grass-1" or "water"))
    end
  elseif event.tick == 180 then
    for _, name in ipairs{"shore", "ribbon", "island"} do
      local s = game.surfaces[name]
      local ports = s.find_entities_filtered{name="roboport"}
      assert(#ports == 4)
      local grid = assert(ports[1].electric_network_id)
      for _, port in pairs(ports) do
        assert(port.logistic_network == ports[1].logistic_network and port.electric_network_id == grid)
      end
      for _, entity in pairs(s.find_entities_filtered{force="player"}) do
        assert(s.get_tile(entity.position).name ~= "out-of-map")
        assert(not s.get_tile(entity.position).collides_with("water_tile"), entity.name)
        if entity.electric_buffer_size then assert(entity.electric_network_id == grid, entity.name) end
      end
      if name == "ribbon" then
        local wreck = assert(s.find_entities_filtered{name="rsi-crash-site-spaceship"}[1])
        assert(wreck.order_deconstruction("player"), "the wreck must be removable without an engineer")
      end
      log("PASS " .. name)
    end
    log("TEST PASS terrain")
  end
end)
