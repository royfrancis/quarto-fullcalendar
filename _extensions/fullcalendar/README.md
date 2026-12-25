# fullcalendar (developer guide)

How the extension works inside. For how to use it, see the README of the repository.

## Files

| File | Purpose |
|---|---|
| `fullcalendar.lua` | Entry point of the shortcode |
| `_modules/config.lua` | Combines the YAML with the shortcode arguments. Lists the themes and palettes, and checks them |
| `_modules/events.lua` | Reads events from files and checks events, also those in `eventSources` |
| `_modules/dependencies.lua` | Adds scripts and styles to the page. Holds the versions of FullCalendar and the extension |
| `_modules/render.lua` | Writes the HTML of calendars and error messages |
| `_modules/utils.lua` | Converts metadata and shortcode arguments to Lua values, and other helpers |
| `quarto-fullcalendar.js` | Creates the calendars and the event popup in the browser |
| `quarto-fullcalendar.css` | The `page` palette, the event popup, the error message and small fixes for slides |
| `assets/` | FullCalendar and its themes. Created by the [script](#update-fullcalendar) below |

## From shortcode to calendar

1. `fullcalendar.lua` returns nothing if the format isn't HTML or RevealJS.
2. `config.lua` reads the calendar from the YAML. Shortcode arguments replace options with the same name. The theme, the palette, `popup`, `initialDate` and JSON in the arguments are checked.
3. `events.lua` reads `file`, if it is set, and checks that all events have a valid date.
4. `render.lua` writes the options as JSON inside a `div`. If there is an error, it writes a message instead, and shows it in the terminal too.
5. `quarto-fullcalendar.js` reads the JSON and creates the calendar.

`file` and `file-sep` are used in Lua. `theme`, `palette` and `popup` are used in Lua and in the browser. All other options are passed on to FullCalendar, so new FullCalendar options work without changes here. Of these, only `initialDate` and the dates of events are checked.

## Errors

There are two kinds of error messages, with the same look:

- Errors that are found when the page is built. They come from `render.lua` and are shown in the terminal too.
- Errors that are found in the browser. They come from `quarto-fullcalendar.js` and are shown in the console too. If FullCalendar can't create a calendar, such as when a view doesn't exist, a message replaces that calendar and the others still work. If a JSON feed can't be loaded, a message is shown above the calendar until events are loaded again.

## Themes

- Only the themes that are used are added to a page.
- A FullCalendar theme script registers itself for all calendars on the page. `quarto-fullcalendar.js` moves the themes out of the shared list and gives each calendar only its own.
- FullCalendar palettes set their variables on `:root`, so a page can only have one. In `palettes.css` they are set on a class instead, `quarto-fullcalendar-<theme>-<palette>`, so that calendars on one page can differ.
- The class is added with the FullCalendar option `scopeClass`, because the "+more" popover is placed outside the calendar and needs it too.
- The `page` palette starts from the `stock` palette of the classic theme and replaces its colors with those of Bootstrap or RevealJS.

## Dark mode

A calendar is dark when the text around it is light. This works for all themes, for the light and dark switch of a website and for single slides with a dark background. The check runs again when the class of the page changes or a stylesheet has loaded.

In the Pulse theme, the toolbar has no background. If `colorScheme` is set to the opposite of the page, the calendar gets the class `quarto-fullcalendar-other-scheme`, which adds a background so that the toolbar can be read.

A slide with its own background keeps the stock background of the calendar, because the colors of the page don't fit there.

## Popup

- FullCalendar has no popup for events. It is made by `openPopup` in `quarto-fullcalendar.js`.
- The look comes from the classes that the theme gives the "+more" popover, so it matches every theme.
- It is an HTML element with the `popover` attribute. The browser closes it on a click outside or the Escape key, and shows it above everything else. In browsers without `popover`, events have no popup.
- It is opened with `calendar.on("eventClick")`, so that a script on the page can still set the `eventClick` option.

## JavaScript

`window.QuartoFullcalendar` has:

- `calendars`: the FullCalendar object of each calendar, by the ID of its `div`
- `render(element, config)`: creates a calendar in an element. `config` needs `theme` and `palette`. The scripts and styles of the theme must be on the page

## Release a new version

Set the version in `_extension.yml`, as `EXTENSION_VERSION` in `_modules/dependencies.lua` and in `changelog.md`. The version is part of the file paths, so that browsers don't use old scripts and styles.

## Update FullCalendar

This script downloads a version of FullCalendar and creates `assets/` again. Existing files in `assets/` are deleted.

1. Save it as `vendor.sh` outside the repository, and run `bash vendor.sh <version> _extensions/fullcalendar`.
2. Set the same version as `FULLCALENDAR_VERSION` in `_modules/dependencies.lua`.
3. If themes or palettes have changed, update the lists in the script, in `_modules/config.lua`, in `usage.qmd` and in `playground.qmd`.
4. Build the website and look at the test pages.

```bash
#!/usr/bin/env bash
# Usage: vendor.sh <version> <extension folder>
set -euo pipefail
version=$1
out=$2/assets
cdn=https://cdn.jsdelivr.net/npm/fullcalendar@$version

rm -rf "$out" && mkdir -p "$out"
get() { curl -fsSL "$cdn/$1"; }
minified() { get "$1" | sed '/^\/\/# sourceMappingURL=/d'; }

minified all/global.min.js > "$out/fullcalendar.min.js"
get skeleton.css > "$out/skeleton.css"
get LICENSE.md > "$out/LICENSE.md"

add_theme() {
  local theme=$1 dir=$out/themes/$1 palette class
  shift
  mkdir -p "$dir"
  minified "themes/$theme/global.min.js" > "$dir/theme.min.js"
  get "themes/$theme/theme.css" > "$dir/theme.css"
  for palette in "$@"; do
    class=.quarto-fullcalendar-$theme-$palette
    if [ "$palette" = stock ]; then get "themes/$theme/palette.css"; else get "themes/$theme/palettes/$palette.css"; fi |
      sed -e "s/^:root {/${class} {/" -e "s/^  \[data-color-scheme=dark\] {/  ${class}[data-color-scheme=dark] {/"
  done > "$dir/palettes.css"
}

add_theme classic stock
add_theme monarch blue green purple red yellow
add_theme breezy amber emerald indigo rose
add_theme forma blue green purple red
add_theme pulse blue green purple red
```
