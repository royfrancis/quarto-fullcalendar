# quarto-fullcalendar [![deploy](https://github.com/royfrancis/quarto-fullcalendar/actions/workflows/main.yml/badge.svg)](https://github.com/royfrancis/quarto-fullcalendar/actions/workflows/main.yml)

A Quarto extension to add FullCalendar calendars to HTML and RevealJS documents

![](preview.webp)

## Features

- Month, week, day, list and year views
- Events from YAML metadata, inline shortcode arguments or CSV and TSV files
- Any FullCalendar option that can be written in YAML
- Five themes with light and dark palettes
- Uses the fonts and colors of the page, and follows the light and dark switch
- All-day, multi-day, recurring and background events
- Popup with the details of an event
- Time zone support

## Install

- Requires Quarto >= 1.5.0
- In the root of the Quarto project, run in the terminal:

```bash
quarto add royfrancis/quarto-fullcalendar
```

## Usage

Define a calendar in the document YAML, then place it anywhere with the shortcode:

```markdown
---
fullcalendar:
  calendar-1:
    initialDate: 2026-04-01
    events:
      - title: Conference
        start: 2026-04-08
        end: 2026-04-11
      - title: Meeting
        start: 2026-04-14T10:00:00
        end: 2026-04-14T11:30:00
---

{{< fullcalendar calendar-1 >}}
```

Events can also come from a CSV or TSV file with the columns `title` and `start`. Options can be set in the shortcode:

```markdown
{{< fullcalendar file="events.csv" initialView="timeGridWeek" initialDate="2026-04-14" theme="breezy" >}}
```

For more examples, see the [documentation](https://royfrancis.github.io/quarto-fullcalendar/) and the [playground](https://royfrancis.github.io/quarto-fullcalendar/playground.html).

## Options

These options belong to the extension:

| Option | Type | Default | Description |
|---|---|---|---|
| (first argument) | string | none | Name of a calendar under `fullcalendar` in the YAML |
| `file` | string | none | Delimited text file with events. Used instead of `events` |
| `file-sep` | string | `,` for `.csv`, otherwise tab | Separator in the file |
| `theme` | string | `classic` | `classic`, `monarch`, `breezy`, `forma` or `pulse` |
| `palette` | string | first of the theme | One of the [palettes of the theme](https://royfrancis.github.io/quarto-fullcalendar/usage.html#themes) |
| `popup` | boolean, string or list | `false` | Show a [popup](https://royfrancis.github.io/quarto-fullcalendar/usage.html#popup) when an event is clicked. Field names add these fields to it |

All other options are passed on to FullCalendar. These are the most common ones:

| Option | Type | Default | Description |
|---|---|---|---|
| `events` | list or string | none | Events, or the address of a [JSON feed](https://fullcalendar.io/docs/events-json-feed) |
| `eventSources` | list | none | Groups of events with shared settings |
| `initialView` | string | `dayGridMonth` | First view |
| `initialDate` | string | today | First date |
| `headerToolbar` | map or `false` | buttons and title | Toolbar above the calendar |
| `footerToolbar` | map or `false` | `false` | Toolbar below the calendar |
| `height` | number or string | from the width | Pixels, a CSS size, or `auto` to fit the content |
| `firstDay` | number | `0` | First day of the week. Sunday is 0 |
| `weekends` | boolean | `true` | Show Saturday and Sunday |
| `weekNumbers` | boolean | `false` | Show week numbers |
| `slotMinTime`, `slotMaxTime` | string | `00:00:00`, `24:00:00` | Hours shown in views with hours |
| `scrollTime` | string | `06:00:00` | First hour in view when the calendar scrolls |
| `allDaySlot` | boolean | `true` | Show the all-day row in views with hours |
| `nowIndicator` | boolean | `false` | Show a line at the current time |
| `dayMaxEvents` | boolean or number | `false` | Limit the events per day, with a link to see more |
| `eventColor`, `eventContrastColor` | string | from the theme | Color and text color of events |
| `timeZone` | string | `local` | Time zone of the calendar |
| `locale` | string | `en` | Language of dates |
| `colorScheme` | string | from the page | `light` or `dark` |

See the [list of all options](https://fullcalendar.io/docs/all).

### Event fields

| Field | Type | Description |
|---|---|---|
| `title` | string | Text of the event |
| `start` | string | `YYYY-MM-DD` for an all-day event, or `YYYY-MM-DDTHH:MM:SS` |
| `end` | string | Not included in the event. By default, an event is one hour or one day long |
| `allDay` | boolean | Set to show an event with a time as an all-day event |
| `color`, `contrastColor` | string | Color and text color |
| `url` | string | Page to open when the event is clicked |
| `display` | string | `block`, `list-item`, `background` or `none` |
| `daysOfWeek`, `startTime`, `endTime`, `startRecur`, `endRecur` | list, string | For recurring events. Can't be used in files |

See the [list of all fields](https://fullcalendar.io/docs/event-parsing).

## Limitations

- Options that need a JavaScript function can't be written in YAML. They can be set from a script, see [Style and JavaScript](https://royfrancis.github.io/quarto-fullcalendar/usage.html#style-and-javascript).
- `locale` translates dates, but not the button texts, and it doesn't change the first day of the week. Use `buttons` and `firstDay` for these.
- The text color of an event isn't adjusted to its `color`. Set `contrastColor` too.
- The shortcode gives no output in formats other than HTML and RevealJS.

## Acknowledgements

- [FullCalendar](https://fullcalendar.io/) for the calendar library
- [Quarto](https://quarto.org/) for the publishing framework

---

2027 • Roy Francis
