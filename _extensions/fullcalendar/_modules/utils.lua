--- Shared helpers for reading metadata and shortcode arguments.
--- @module fullcalendar._modules.utils

local M = {}

--- Convert text to a boolean or number when nothing is lost by it.
--- Text such as "007" or "1.50" stays as it is.
--- @param text string
--- @return string|number|boolean
function M.parse_scalar(text)
  if text == "true" then return true end
  if text == "false" then return false end
  local number = tonumber(text)
  if number and tostring(number) == text then return number end
  return text
end

--- Convert a metadata value to plain Lua values.
--- @param value any
--- @return any
function M.from_meta(value)
  local kind = pandoc.utils.type(value)
  if kind == "boolean" or kind == "number" then
    return value
  elseif kind == "table" or kind == "List" then
    local result = {}
    for key, item in pairs(value) do
      result[key] = M.from_meta(item)
    end
    return result
  end
  return M.parse_scalar(pandoc.utils.stringify(value))
end

--- Convert a shortcode argument to plain Lua values. JSON objects and arrays are decoded.
--- @param value any
--- @return any result nil if the JSON is invalid
function M.from_kwarg(value)
  local text = pandoc.utils.stringify(value)
  if text:match("^%s*[%[{]") then
    local ok, decoded = pcall(quarto.json.decode, text)
    return ok and decoded or nil
  end
  return M.parse_scalar(text)
end

--- Check that a value starts with a date as YYYY-MM-DD. A time can follow.
--- @param value any
--- @return boolean
function M.is_date(value)
  local month, day = tostring(value):match("^%d%d%d%d%-(%d%d)%-(%d%d)")
  if not month then return false end
  month, day = tonumber(month), tonumber(day)
  return month >= 1 and month <= 12 and day >= 1 and day <= 31
end

--- Check that a value is a table with only the keys 1 to n.
--- @param value any
--- @return boolean
function M.is_list(value)
  if type(value) ~= "table" then return false end
  local count = 0
  for _ in pairs(value) do count = count + 1 end
  return count == #value
end

--- Escape text for use in HTML.
--- @param text any
--- @return string
function M.escape_html(text)
  local replacements = { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ['"'] = "&quot;", ["'"] = "&#39;" }
  return (tostring(text):gsub("[&<>\"']", replacements))
end

return M
