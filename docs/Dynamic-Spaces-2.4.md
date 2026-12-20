# Vaeltrio 2.4 development guide

## Give each Space its own look

Choose **Customize** on a new tab, **Spaces → Customize Space…** from any page, or type “Customize Space” in **⌘K**. Pick a wallpaper and an accent, then choose horizontal tabs, a sidebar, or a compact sidebar. **⇧⌘B** cycles layouts for the current Space. Existing Spaces start with the tab layout you used before upgrading.

To use a picture, select **Choose photo…** and click **Save** to open the file picker. Vaeltrio keeps a local JPEG copy up to 1,920 pixels on its longest side. Switching back to a preset or deleting the Space removes that copy. The original stays where it was.

Adaptive accent, when enabled, can still follow a website’s theme. The dashboard uses the Space accent.

## Make a shortcut

Open a page and choose **Bookmarks → Pin to This Space** or find the command in **⌘K**. Vaeltrio adds a bookmark if needed. Up to six pins appear first, in the order you added them.

- **Unpin from This Space** keeps the bookmark.
- **Clear pinned shortcuts** in Customize removes all pins for that Space.
- Deleting the shared bookmark removes the shortcut everywhere it was pinned.

## Choose whether to use history

Frequent site suggestions start off. Turn them on in Customize to fill empty slots with HTTPS sites that have multiple distinct pages in shared history. The dashboard uses the site’s root address and skips paths and query strings for those suggestions. Pinned pages use their exact saved addresses.

The dashboard loads locally. Its clock, illustrations and shortcuts work without contacting the linked sites. Use **Canvas** to collect sources in the current Space or **Recall** to find pages in shared history.

## Development checks

Run `Tests/SpaceHome/run.sh` for migration, filtering, photo conversion and WebKit layout checks. An optional existing output directory receives five screenshots. Run `Tests/SpaceHome/native.sh` for the offscreen browser checks, including Space switching, split restoration, pinning, search drafts, and ranking against 5,001 bookmarks. The test records dashboard commands in place of opening the native dialogs.
