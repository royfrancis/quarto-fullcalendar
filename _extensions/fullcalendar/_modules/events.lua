--- Reads events from delimited files, and checks events from files and metadata.
--- @module fullcalendar._modules.events

local utils = require('./utils')

local M = {}

local REQUIRED_COLUMNS = { "title", "start" }

--- An event with any of these is repeated, and needs no start.
local RECURRING_FIELDS = { "daysOfWeek", "startTime", "endTime", "startRecur", "endRecur" }

--- Split delimited text into rows of fields. Fields can be quoted.
--- @param text string
--- @param sep string
--- @return table
local function parse_delimited(text, sep)
  local rows, row, field = {}, {}, {}
  local quoted, was_quoted = false, false
  local i = 1

  local function end_field()
    local value = table.concat(field)
    if not was_quoted then value = value:match("^%s*(.-)%s*$") end
    table.insert(row, value)
    field, was_quoted = {}, false
  end

  local function end_row()
    end_field()
    if #row > 1 or row[1] ~= "" then table.insert(rows, row) end
    row = {}
  end

  while i <= #text do
    local char = text:sub(i, i)
    if quoted then
      if char ~= '"' then
        table.insert(field, char)
      elseif text:sub(i + 1, i + 1) == '"' then
        table.insert(field, '"')
        i = i + 1
      else
        quoted = false
      end
    elseif char == '"' and table.concat(field):match("^%s*$") then
      field, quoted, was_quoted = {}, true, true
    elseif text:sub(i, i + #sep - 1) == sep then
      end_field()
      i = i + #sep - 1
    elseif char == "\n" then
      end_row()
    elseif char ~= "\r" then
      table.insert(field, char)
    end
    i = i + 1
  end
  end_row()

  return rows
end

--- Find the separator: the given one, or comma for .csv files and tab for others.
--- @param file string
--- @param sep string|nil
--- @return string
local function resolve_separator(file, sep)
  if sep == nil or sep == "" then
    return file:lower():match("%.csv$") and "," or "\t"
  end
  return (tostring(sep):gsub("\\t", "\t"))
end

--- Resolve a path relative to the folder of the document.
--- @param file string
--- @return string
local function resolve_path(file)
  if pandoc.path.is_absolute(file) then return file end
  return pandoc.path.join({ pandoc.path.directory(quarto.doc.input_file), file })
end

--- Read events from a delimited file, where the first row has the field names.
--- @param file string
--- @param sep string|nil
--- @return table events
--- @return table errors
local function read_file(file, sep)
  local handle = io.open(resolve_path(file), "r")
  if not handle then return {}, { "cannot open file '" .. file .. "'" } end
  local text = handle:read("a"):gsub("^\239\187\191", "")
  handle:close()

  local rows = parse_delimited(text, resolve_separator(file, sep))
  if #rows < 2 then return {}, { "file '" .. file .. "' has no events" } end

  local header = pandoc.List(table.remove(rows, 1))
  local missing = pandoc.List(REQUIRED_COLUMNS):filter(function(name) return not header:includes(name) end)
  if #missing > 0 then
    return {}, { "file '" .. file .. "' is missing required columns: " .. table.concat(missing, ", ") }
  end

  local events = {}
  for _, row in ipairs(rows) do
    local event = {}
    for i, name in ipairs(header) do
      local value = row[i]
      if name ~= "" and value and value ~= "" then
        if value:lower() == "true" then
          event[name] = true
        elseif value:lower() == "false" then
          event[name] = false
        else
          event[name] = value
        end
      end
    end
    table.insert(events, event)
  end
  return events, {}
end

--- Check that each event is a mapping with a usable date.
--- @param events any
--- @param source string
--- @return table errors
local function validate(events, source)
  if not utils.is_list(events) then
    return { "events from " .. source .. " must be a list" }
  end

  local errors = {}
  for i, event in ipairs(events) do
    local where = "event " .. i .. " from " .. source
    if type(event) ~= "table" then
      table.insert(errors, where .. " must contain fields such as title and start")
    else
      local recurring = pandoc.List(RECURRING_FIELDS):find_if(function(name) return event[name] ~= nil end) ~= nil
      local start = event.start or event.date
      if start == nil and not recurring then
        table.insert(errors, where .. " is missing 'start'")
      end
      for _, name in ipairs({ "start", "end", "date" }) do
        local value = event[name]
        if value ~= nil and not utils.is_date(value) then
          table.insert(errors, where .. " has an invalid '" .. name .. "': '" .. tostring(value)
            .. "', use YYYY-MM-DD or YYYY-MM-DDTHH:MM:SS")
        end
      end
    end
  end
  return errors
end

--- Check the events in groups. A group is a list of events, options with a list of events, or the address of a feed.
--- @param sources any
--- @return table errors
local function validate_sources(sources)
  if sources == nil then return {} end
  if not utils.is_list(sources) then return { "'eventSources' must be a list" } end

  local errors = pandoc.List()
  for i, source in ipairs(sources) do
    if type(source) == "table" then
      local events = source
      if not utils.is_list(source) then events = source.events end
      if events ~= nil then errors:extend(validate(events, "event source " .. i)) end
    end
  end
  return errors
end

--- Load and check the events of a calendar. Events from a file replace those in the metadata.
--- @param cfg table
--- @return table errors
function M.load(cfg)
  local source_errors = validate_sources(cfg.eventSources)
  if #source_errors > 0 then return source_errors end

  local file, sep = cfg.file, cfg["file-sep"]
  cfg.file, cfg["file-sep"] = nil, nil

  if file ~= nil then
    local events, errors = read_file(tostring(file), sep)
    if #errors > 0 then return errors end
    cfg.events = events
    return validate(events, "file '" .. file .. "'")
  end

  -- Text is the address of a JSON feed
  if cfg.events == nil or type(cfg.events) == "string" then return {} end
  return validate(cfg.events, "metadata")
end

return M
