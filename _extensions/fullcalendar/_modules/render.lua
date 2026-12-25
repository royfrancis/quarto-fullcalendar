--- Creates the HTML of calendars and error messages.
--- @module fullcalendar._modules.render

local utils = require('./utils')

local M = {}

local count = 0
local used_ids = {}

--- Create an element id from the calendar name, or from a number if there is no name.
--- @param label string|nil
--- @return string
local function next_id(label)
  count = count + 1
  local name = label and label:gsub("[^%w_-]", "-") or tostring(count)
  local id = "quarto-fullcalendar-" .. name
  if used_ids[id] then id = id .. "-" .. count end
  used_ids[id] = true
  return id
end

--- Render an element with the configuration as JSON. The calendar is created in the browser.
--- @param label string|nil
--- @param cfg table
--- @return pandoc.RawBlock
function M.calendar(label, cfg)
  local json = quarto.json.encode(cfg):gsub("<", "\\u003c")
  return pandoc.RawBlock("html", table.concat({
    '<div class="quarto-fullcalendar" id="' .. next_id(label) .. '">',
    '<script type="application/json">' .. json .. '</script>',
    '</div>',
  }, "\n"))
end

--- Render error messages, and show them in the terminal too.
--- @param errors table
--- @return pandoc.RawBlock
function M.errors(errors)
  local items = {}
  for _, message in ipairs(errors) do
    quarto.log.warning("fullcalendar: " .. message)
    table.insert(items, utils.escape_html(message))
  end
  local text = " " .. items[1]
  if #items > 1 then text = "<ul><li>" .. table.concat(items, "</li><li>") .. "</li></ul>" end
  return pandoc.RawBlock("html",
    '<div class="quarto-fullcalendar-error"><strong>FullCalendar Error:</strong>' .. text .. '</div>')
end

return M
