local difficulties = {}
for name in pairs(require('starts')) do difficulties[#difficulties + 1] = name end

data:extend{{
  type = 'string-setting', name = 'rsi-difficulty', setting_type = 'runtime-global',
  default_value = 'remnants', allowed_values = difficulties,
  -- Don't show a one-choice dropdown until another loadout is playable.
  hidden = #difficulties == 1,
}}
