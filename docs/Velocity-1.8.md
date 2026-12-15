# Vaeltrio 1.8 · Velocity

## Navigate with fewer clicks

| Shortcut | What it does |
| --- | --- |
| ⇧⌘B | Cycle between the top tab strip, a left sidebar and a compact icon rail. |
| ⌘K | Search tabs, bookmarks, history, commands, Spaces, Trails, study decks, note excerpts and watches. |
| ⌘L | Type part of a title or URL to find an open tab or a saved destination. |
| ⇧⌘P | Open Performance to see the current Space’s tabs and adjust behavior. |

Use ↑ and ↓ to select a result, Return to open and Escape to dismiss. Address suggestions come from this Mac. In compact mode, use the tab’s contextual menu to close it or press ⌘W on the active tab.

## Performance

**Loaded** tabs have a web view. **Sleeping** tabs hold a WebKit snapshot of their navigation state. **Waiting** tabs are restored entries that haven't loaded yet. Memory shows the main browser process’s resident size. It excludes WebKit content and networking processes.

The following options start off.

- **Sleep idle tabs** checks once a minute for background websites idle for at least 20 minutes. The manual sleep button applies the same checks without the time limit. Active tabs, pinned tabs, loading pages, media and capture sessions, and pages with detected edits or embedded frames stay awake. Active downloads defer sleeping. Pin important work because sites may keep unsaved data that the browser cannot detect. Selecting a sleeping tab restores its state and may reload the page.
- **Load restored sites on hover** requests a waiting HTTPS tab after half a second over its tab button. This uses your usual signed-in session. It skips sleeping tabs and Low Power Mode, and waits for other page loads to finish. It starts at most one request every three seconds.
- **Use the current website’s accent** tints the active tab and address field border using the site's theme or a color estimated from page styles. Vaeltrio uses indigo when no suitable color is available.
