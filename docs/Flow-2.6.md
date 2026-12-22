# Vaeltrio 2.6 · Flow

## Snooze a tab

Right-click a website or search tab and choose **Snooze Tab…**. You can also use **File → Snooze Tab…** or search for “snooze” in **⌘K**.

Choose one hour, tonight at 8 PM, tomorrow at 9 AM or a custom date and time. Tonight appears before 8 PM. Save any edits on the page first. Vaeltrio saves the link or search, title and tab settings. Form contents, unsaved edits and the live page are dropped when the tab closes.

The **Snoozed** count appears at the bottom of a new tab. Click it or choose **Spaces → Snoozed Tabs…**. Each entry offers **Wake Now**, **Change Time…** and **Remove from Snoozed Tabs**.

- Automatic returns stay in their original Space and leave the current tab selected. The page loads when you select it. **Wake Now** selects the page immediately.
- After sleep or a restart, Vaeltrio checks for overdue tabs. It does not launch the app or wake your Mac.
- Each Space supports 20 snoozed tabs. At the 40 open-tab limit, scheduled tabs wait for a free slot.
- Snoozed links and search terms are saved locally with the Space. Clearing browsing history keeps the schedule. Remove individual entries from the Snoozed menu. Deleting the Space removes its schedule.

## Send to Phone

Click the QR icon beside the address field or use **File → Send to Phone…**. Scan the code with your phone’s camera to open the web page in its browser. You can also copy the link. No mobile version of Vaeltrio or account pairing is required.

The QR code is generated locally. Anyone who sees it can read the full link, including query parameters. The browser rejects embedded credentials and some common private access parameters. Avoid sharing private links. The code does not transfer browser cookies, sign-in state, open tabs or a profile.

On supported YouTube watch pages, the panel offers to include the current time when the player reports a valid position. Uncheck the option for the original link. Long URLs may require **Copy Link**.

## Personalize a Space

Open **Customize** on a new tab to show or hide the clock and date, shortcuts or Continue Reading. Hiding Continue Reading only changes the dashboard. Use **History → Remember Progress and Checkpoints** to pause recording.

Shortcut icons reuse favicons loaded by tabs during the current session. Sites without cached icons keep their letter or symbol. The dashboard does not send the shortcut list to an external icon service.

## Development checks

- `Tests/Flow26/run.sh` covers saved schedules, invalid entries, capacity, date presets, QR decoding, timestamps and narrow dark-mode dashboards. An optional existing directory receives screenshots with synthetic test data.
- `Tests/SpaceHome/native.sh` checks the timer, failed writes, cross-Space returns, manual wake, dashboard actions and the minimum window layout in an offscreen copy of the app.
