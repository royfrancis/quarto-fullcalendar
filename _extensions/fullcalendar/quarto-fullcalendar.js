/* Creates the calendars from the configuration that the shortcode adds to the page */
window.QuartoFullcalendar = (() => {
  const calendars = {};
  const themes = {};
  const refreshers = new Set();

  const defaults = {
    headerToolbar: {
      start: "prev,next today",
      center: "title",
      end: "dayGridMonth,timeGridWeek,timeGridDay,listWeek"
    }
  };

  // Theme scripts register themselves for every calendar on the page.
  // Move them out of the shared list, so that each calendar can have its own.
  function collectThemes() {
    const plugins = FullCalendar.globalPlugins;
    for (let i = plugins.length - 1; i >= 0; i--) {
      if (plugins[i].name.startsWith("theme-")) {
        const [plugin] = plugins.splice(i, 1);
        themes[plugin.name.slice("theme-".length)] = plugin;
      }
    }
  }

  // The page is dark when its text is light. This works for all themes, and for single slides.
  const canvas = document.createElement("canvas").getContext("2d", { willReadFrequently: true });
  function isDark(element) {
    canvas.fillStyle = getComputedStyle(element).color;
    canvas.fillRect(0, 0, 1, 1);
    const [red, green, blue] = canvas.getImageData(0, 0, 1, 1).data;
    return 0.299 * red + 0.587 * green + 0.114 * blue > 128;
  }

  // Options that depend on the page around the calendar
  function pageOptions(element, config) {
    const classes = [`quarto-fullcalendar-${config.theme}-${config.palette}`];
    const pageScheme = isDark(element) ? "dark" : "light";
    const colorScheme = config.colorScheme || pageScheme;
    if (colorScheme !== pageScheme) classes.push("quarto-fullcalendar-other-scheme");
    if (config.palette === "page") {
      classes.push("quarto-fullcalendar-classic-stock");
      const ownBackground = element.closest("section.has-dark-background, section.has-light-background");
      if (!config.colorScheme && !ownBackground) classes.push("quarto-fullcalendar-page-colors");
    }
    if (config.scopeClass) classes.push(config.scopeClass);
    return {
      scopeClass: classes.join(" "),
      colorScheme
    };
  }

  // Date and time of an event. The end of an all-day event isn't included in the event.
  function eventTime(calendar, event) {
    const format = { year: "numeric", month: "long", day: "numeric" };
    if (!event.allDay) {
      const timeFormat = calendar.getOption("eventTimeFormat");
      Object.assign(format, typeof timeFormat === "object" ? timeFormat : { hour: "numeric", minute: "2-digit" });
    }
    if (!event.end) return calendar.formatDate(event.start, format);
    return calendar.formatRange(event.start, event.end, { ...format, isEndExclusive: event.allDay });
  }

  function addElement(parent, tag, className, text = "") {
    const element = document.createElement(tag);
    element.className = className;
    element.textContent = text;
    parent.append(element);
    return element;
  }

  // Show the title, the time and the chosen fields of an event. The look comes from the "+more" popover of the theme.
  function openPopup(calendar, { el, event, jsEvent, view }, fields, { scopeClass, colorScheme }) {
    const popup = document.createElement("div");
    popup.className = `${scopeClass} ${view.getOption("popoverClass") || ""} quarto-fullcalendar-popup`;
    popup.dataset.colorScheme = colorScheme;
    popup.dir = getComputedStyle(el).direction;
    popup.popover = "auto";
    popup.tabIndex = -1;
    popup.autofocus = true;
    popup.role = "dialog";
    popup.ariaLabel = event.title;

    const content = addElement(popup, "div", "quarto-fullcalendar-popup-content");
    addElement(content, "div", "quarto-fullcalendar-popup-title", event.title);
    addElement(content, "div", "quarto-fullcalendar-popup-time", eventTime(calendar, event));
    const list = document.createElement("dl");
    for (const name of fields) {
      const value = [event.extendedProps[name] ?? event[name] ?? ""].flat().join(", ");
      if (value === "") continue;
      addElement(list, "dt", "", name);
      addElement(list, "dd", "", value);
    }
    if (list.children.length) content.append(list);

    const close = addElement(popup, "button", view.getOption("popoverCloseClass") || "");
    close.type = "button";
    close.ariaLabel = view.getOption("closeHint");
    close.addEventListener("click", () => popup.hidePopover());
    const icon = view.getOption("popoverCloseContent");
    FullCalendar.Preact.render(typeof icon === "function" ? icon({}) : icon || "×", close);

    // Escape should only close the popup, and not also open the overview of the slides
    popup.addEventListener("keydown", (keyEvent) => {
      if (keyEvent.key === "Escape") keyEvent.stopPropagation();
    });
    popup.addEventListener("toggle", ({ newState }) => {
      if (newState === "closed") popup.remove();
    });

    // Slides can be scaled, and the popup is outside of them
    const eventBox = el.getBoundingClientRect();
    popup.style.fontSize = `${14 * (eventBox.width / el.offsetWidth || 1)}px`;
    popup.style.left = `${scrollX}px`;
    popup.style.top = `${scrollY}px`;
    document.body.append(popup);
    popup.showPopover();

    // Place it at the mouse, or at the event if it was opened with the keyboard
    const gap = 8;
    const [x, y] = jsEvent.detail ? [jsEvent.clientX, jsEvent.clientY] : [eventBox.left, eventBox.bottom];
    const { width, height } = popup.getBoundingClientRect();
    const { clientWidth, clientHeight } = document.documentElement;
    const top = y + gap + height + gap > clientHeight ? y - gap - height : y + gap;
    popup.style.left = `${scrollX + Math.max(gap, Math.min(x, clientWidth - width - gap))}px`;
    popup.style.top = `${scrollY + Math.max(gap, top)}px`;
  }

  function closePopup() {
    document.querySelector(".quarto-fullcalendar-popup")?.hidePopover();
  }

  // Same look as the errors that are found when the page is built
  function createError(message) {
    const box = document.createElement("div");
    box.className = "quarto-fullcalendar-error";
    addElement(box, "strong", "", "FullCalendar Error:");
    box.append(` ${message}`);
    return box;
  }

  function render(element, config) {
    collectThemes();
    const { theme, palette, scopeClass, colorScheme, popup, ...options } = config;
    const target = document.createElement("div");
    element.replaceChildren(target);

    let feedError;
    const showFeedError = (error) => {
      console.error(error);
      // Without the dates that FullCalendar adds
      const address = error.response ? ` from ${error.response.url.split("?")[0]}` : "";
      feedError?.remove();
      feedError = createError(`can't load events${address}: ${error.message}`);
      target.before(feedError);
    };

    const calendar = new FullCalendar.Calendar(target, {
      ...defaults,
      eventSourceFailure: showFeedError,
      ...options,
      plugins: [themes[theme]]
    });

    // These options are only set here. FullCalendar would add new classes to those in the constructor.
    const current = {};
    const refresh = () => {
      if (!element.contains(target)) {
        refreshers.delete(refresh);
        return;
      }
      for (const [name, value] of Object.entries(pageOptions(element, config))) {
        if (current[name] !== value) calendar.setOption(name, value);
        current[name] = value;
      }
    };
    refresh();
    refreshers.add(refresh);

    if (popup && "popover" in HTMLElement.prototype) {
      const fields = popup === true ? [] : [popup].flat();
      // A handler added this way stays when a script on the page sets the eventClick option
      calendar.on("eventClick", (info) => {
        if (!info.event.url && info.event.display !== "background") openPopup(calendar, info, fields, current);
      });
    }

    // Remove the message when events are loaded again, such as for another month
    calendar.on("loading", (isLoading) => {
      if (isLoading) feedError?.remove();
    });

    calendar.render();
    if (element.id) calendars[element.id] = calendar;
    return calendar;
  }

  function refreshAll() {
    refreshers.forEach((refresh) => refresh());
  }

  function init() {
    document.querySelectorAll(".quarto-fullcalendar > script[type='application/json']").forEach((script) => {
      const element = script.parentElement;
      try {
        render(element, JSON.parse(script.textContent));
      } catch (error) {
        // One calendar with an invalid option shouldn't stop the others
        console.error(error);
        element.replaceChildren(createError(error.message));
      }
    });

    // Follow the light and dark switch. The new stylesheet can load after the class has changed.
    new MutationObserver(refreshAll).observe(document.body, { attributeFilter: ["class"] });
    document.head.addEventListener("load", refreshAll, true);
    if (window.Reveal) {
      Reveal.on("ready", refreshAll);
      Reveal.on("slidechanged", closePopup);
    }
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", init);
  } else {
    init();
  }

  return { calendars, render };
})();
