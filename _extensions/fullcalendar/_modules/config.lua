--- Builds the calendar configuration from YAML metadata and shortcode arguments.
--- @module fullcalendar._modules.config

local utils = require('./utils')

local M = {}

--- Palettes of each theme. The first one is the default.
local PALETTES = {
  classic = { "page", "stock" },
  monarch = { "purple", "blue", "green", "red", "yellow" },
  breezy = { "indigo", "amber", "emerald", "rose" },
  forma = { "blue", "green", "purple", "red" },
  pulse = { "red", "blue", "green", "purple" },
}
local THEMES = { "classic", "monarch", "breezy", "forma", "pulse" }

--- Read the calendar name from the first shortcode argument.
--- @param args table
--- @return string|nil
function M.label(args)
  if #args == 0 then return nil end
  return pandoc.utils.stringify(args[1])
end

--- Set the default theme and palette, and check the ones that are given.
--- @param cfg table
--- @param errors table
local function resolve_theme(cfg, errors)
  cfg.theme = cfg.theme or THEMES[1]
  local palettes = PALETTES[cfg.theme]
  if not palettes then
    table.insert(errors, "unknown theme '" .. tostring(cfg.theme) .. "', use one of: " .. table.concat(THEMES, ", "))
    return
  end

  cfg.palette = cfg.palette or palettes[1]
  if not pandoc.List(palettes):includes(cfg.palette) then
    table.insert(errors, "unknown palette '" .. tostring(cfg.palette) .. "' for theme '" .. cfg.theme
      .. "', use one of: " .. table.concat(palettes, ", "))
  end
end

--- Check that the popup option is a boolean, a field name or a list of field names.
--- @param popup any
--- @param errors table
local function check_popup(popup, errors)
  local names = type(popup) == "table" and popup or { popup }
  local valid = utils.is_list(names)
  for _, name in pairs(names) do
    if type(name) == "table" or (type(popup) == "table" and type(name) == "boolean") then valid = false end
  end
  if not valid then
    table.insert(errors, "'popup' must be true, false, the name of an event field or a list of names")
  end
end

--- Check the first date. The browser gives no useful message for an invalid one.
--- @param date any
--- @param errors table
local function check_initial_date(date, errors)
  if date ~= nil and not utils.is_date(date) then
    local text = type(date) == "table" and "" or ": '" .. tostring(date) .. "'"
    table.insert(errors, "invalid 'initialDate'" .. text .. ", use YYYY-MM-DD")
  end
end

--- Combine the metadata of a calendar with the shortcode arguments. The arguments win.
--- @param label string|nil
--- @param kwargs table
--- @param meta table
--- @return table cfg
--- @return table errors
function M.build(label, kwargs, meta)
  local cfg = {}
  local errors = {}

  if label then
    local calendars = meta.fullcalendar
    local calendar = type(calendars) == "table" and calendars[label] or nil
    if calendar == nil then
      return cfg, { "no calendar named '" .. label .. "' under 'fullcalendar' in the document metadata" }
    end
    cfg = utils.from_meta(calendar)
    if type(cfg) ~= "table" then
      return {}, { "the metadata of calendar '" .. label .. "' must contain options" }
    end
  end

  for key, value in pairs(kwargs) do
    cfg[key] = utils.from_kwarg(value)
    if cfg[key] == nil then
      table.insert(errors, "'" .. key .. "' has invalid JSON: " .. pandoc.utils.stringify(value))
    end
  end

  resolve_theme(cfg, errors)
  check_popup(cfg.popup, errors)
  check_initial_date(cfg.initialDate, errors)
  return cfg, errors
end

return M
