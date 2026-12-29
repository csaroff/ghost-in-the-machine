-- The outer scene is expendable: never clear a forest, pave a lake or cover
-- a resource patch just to fit the ship or a piece of the eastern perimeter.
return function(surface, force, origin)
  local function at(x,y) return {x=origin.x+x, y=origin.y+y} end
  local function dry(pos)
    local tile = surface.get_tile(pos)
    return tile.name ~= 'out-of-map' and not tile.collides_with('water_tile')
  end
  local function debris(name,x,y,direction)
    local pos = at(x,y)
    if not dry(pos) then return end
    if surface.count_entities_filtered{position=pos, type={'tree','resource','cliff'}} > 0 then return end
    surface.create_entity{name=name,position=pos,direction=direction,force=force}
  end

  local ship = {name='rsi-crash-site-spaceship', position=at(-25,3), force=force}
  if surface.can_place_entity(ship) and surface.count_entities_filtered{
    area={at(-34,-1),at(-17,8)},type='resource'} == 0 then
    surface.create_entity(ship)
  end
  for i=1,5 do
    local part = {name='rsi-crash-site-spaceship-wreck-small-'..i, position=at(-18-i,-3-i*2), force=force}
    if surface.can_place_entity(part) then surface.create_entity(part) end
  end

  local road = {}
  local function pave(x,y)
    local p = at(x,y)
    if dry(p) and surface.get_tile(p).name ~= 'landfill' and
        surface.count_entities_filtered{area={p,at(x+1,y+1)},force='neutral'} == 0 then
      road[#road+1] = {name='stone-path',position=p}
    end
  end
  for x=-16,15 do pave(x,2) end
  for y=-11,12 do
    for x=5,7 do if (x*3+y*7)%11 > 1 then pave(x,y) end end
  end
  surface.set_tiles(road,false,false,false,false)

  debris('car-remnants',-14,0,defines.direction.east)
  debris('small-scorchmark',7,2)
  debris('electric-mining-drill-remnants',14,-10)
  for x=11,17,2 do debris('stone-furnace-remnants',x,-4) end
  for x=9,17 do debris('transport-belt-remnants',x,-2,defines.direction.west) end
  for x=6,16,5 do
    debris('big-scorchmark',x,13)
    debris('assembling-machine-1-remnants',x,13)
  end
  for y=-13,13 do
    if math.abs(y)>4 then debris('wall-remnants',20.5,y+0.5) end
  end
  for _,y in ipairs{-9,0,9} do
    debris('big-scorchmark',18,y)
    debris('gun-turret-remnants',18,y)
  end
  for i=1,9 do debris('small-biter-corpse',11+i*1.5,(i*7)%11-5,i) end
end
