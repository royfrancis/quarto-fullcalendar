--- Adds the scripts and styles to the page.
--- @module fullcalendar._modules.dependencies

local M = {}

local FULLCALENDAR_VERSION = "7.2.0"
local EXTENSION_VERSION = "1.0.0"

--- Add FullCalendar and the files of this extension. Quarto ignores repeated calls.
function M.add_core()
  quarto.doc.add_html_dependency({
    name = "fullcalendar",
    version = FULLCALENDAR_VERSION,
    scripts = { "assets/fullcalendar.min.js" },
    stylesheets = { "assets/skeleton.css" },
  })
  quarto.doc.add_html_dependency({
    name = "quarto-fullcalendar",
    version = EXTENSION_VERSION,
    scripts = { "quarto-fullcalendar.js" },
    stylesheets = { "quarto-fullcalendar.css" },
  })
end

--- Add the files of one theme.
--- @param theme string
function M.add_theme(theme)
  local dir = "assets/themes/" .. theme .. "/"
  quarto.doc.add_html_dependency({
    name = "fullcalendar-theme-" .. theme,
    version = FULLCALENDAR_VERSION,
    scripts = { dir .. "theme.min.js" },
    stylesheets = { dir .. "theme.css", dir .. "palettes.css" },
  })
end

return M
