--- @module fullcalendar
--- Shortcode entry point: reads the configuration and returns the calendar.

local config = require('./_modules/config')
local dependencies = require('./_modules/dependencies')
local events = require('./_modules/events')
local render = require('./_modules/render')

local function fullcalendar(args, kwargs, meta)
  if not quarto.doc.is_format("html:js") then
    return {}
  end

  dependencies.add_core()

  local label = config.label(args)
  local cfg, errors = config.build(label, kwargs, meta)
  if #errors == 0 then
    errors = events.load(cfg)
  end
  if #errors > 0 then
    return render.errors(errors)
  end

  dependencies.add_theme(cfg.theme)
  return render.calendar(label, cfg)
end

return {
  ["fullcalendar"] = fullcalendar
}
