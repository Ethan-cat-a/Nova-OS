# Vaeltrio 2.5 · Continuity

## Continue reading

Scroll partway down a long article. Open a new tab in the same Space and select **Continue reading** below the shortcuts. The card shows your last unfinished page and progress. The same command appears in **⌘K**. Vaeltrio switches to an existing tab when possible. Restoring a Space after a restart can also return an article to its saved position.

Positions use a percentage of the scrollable document. They work best on stable article pages. A changed layout, a nested scroll area or a redirect can affect the result. Pages with password fields or active rich-text editors are excluded from progress tracking. The tracker skips URLs with fragments, embedded credentials or recognized sensitive query names.

For supported YouTube watch pages, Vaeltrio attempts to resume a video with a known duration. It leaves the player alone if playback has advanced or you have interacted with the page. It does not start playback. Live streams and changing site players may not resume.

## Quick Peek

**Option-click** a standard web link to inspect it without leaving the source page. **New Tab** opens the link separately. **Split View** puts it beside the original page. Dismiss the preview with **×** or click outside it.

The preview contacts the destination in a temporary WebKit session without your normal login cookies. Page JavaScript is disabled there, so interactive sites may require opening the link. Option-hover previews still work.

## Space Time Machine

1. Open a few pages. Choose **Spaces → Save Checkpoint** to capture the current arrangement.
2. Choose **Spaces → Space Time Machine…** or search for the command in **⌘K**. Pick a date to preview the saved tabs.
3. Choose **Recover in New Space**. The original Space stays intact. Recovery needs one free Space out of eight.

Checkpoints keep eligible tab addresses, titles, searches, pin order, groups, selection, tab layout and the Split View pair and divider. They do not capture page content, form edits, cookies or independent copies of notes and custom photos. Links with fragments, embedded credentials or recognized sensitive query names are skipped. An empty dashboard alone does not create a checkpoint.

Vaeltrio checks for changes when saving or switching Spaces. Automatic snapshots are at least 15 minutes apart. The first tab closure in a burst can also save the previous layout. Saving an identical layout manually refreshes the latest entry.

## Local data

**History → Remember Progress and Checkpoints** is on by default. Turn it off to pause new recording and automatic resume. Existing checkpoints remain available. **History → Clear History and Checkpoints** removes stored progress and checkpoints across all Spaces. Deleting one Space clears its records.

Each Space keeps up to 30 unfinished pages and 20 checkpoints under Application Support. Entries older than 14 days are hidden and pruned on the next load or write. Website addresses and search terms can contain private information. These records stay on this Mac.

## Local checks

Run `Tests/Continuity/run.sh` for the storage and isolated WebKit checks. An optional existing directory receives wide and narrow dashboard screenshots. The video test uses simulated player metadata. Run `Tests/SpaceHome/native.sh` for native Option-click routing, split promotion, checkpoint recovery and existing-tab reuse. The harness runs offscreen, intercepts the preview before it opens a window and skips external page loads.
