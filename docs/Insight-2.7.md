# Vaeltrio 2.7 · Insight

## Save and revisit a passage

Select text on a website and click **Highlight** in the floating toolbar. You can also right-click and choose **Save Highlight** or use the File menu. The other toolbar actions copy the selection, open a Caelvyr explanation for review or create a citation for the page.

**⇧⌘E** opens the Research sidebar. A highlight starts with the current Space’s accent color. Click another color to change it, type a note beneath the quote or use the trash button to remove it. The sidebar also shows your existing Canvas sources and Space notes. Open **Canvas** to preview saved highlights and export everything as Markdown.

Try saving a passage about chlorophyll and adding the note “biology revision.” Press **⌘K** and search for either phrase. Select the highlight result to reopen its page and jump to the passage. The sidebar’s search covers the full collection in this Space. History searches remain available through Recall.

### How matching works

- Highlights stay in the Space’s local Research Canvas file, including the title, address, note, selected text and up to 48 UTF-16 code units on each side to distinguish repeated passages. Clearing history keeps deliberate saves. Deleting the Space removes them.
- Each Space can hold 150 highlights plus 12 Canvas sources. Select up to 2,500 UTF-16 code units on an ordinary HTTP or HTTPS page. The main page is indexed on demand, with limits on page length and node count. Embedded frames, editable fields, local files and private data stores are excluded.
- Saved links omit credentials, query parameters and fragments. A reopened link may show a different view. If text moves, Vaeltrio looks for a unique match or the saved context. Changed pages, content that loads later, PDFs and sites that restrict custom styles may prevent highlighting. The saved excerpt remains available.
- Notes and surrounding text stay out of quiz requests. A Markdown export includes your quotes and notes. Check the file before sharing it.

## Cite a webpage

Right-click and choose **Cite This Page…** or click **Cite…** in the sidebar. Choose APA, MLA or Harvard. Review the suggested author, page title, site, year and URL before you copy. These are plain-text drafts for webpages. Check name order, publication date, missing details and italics against your required style guide.

## Quiz Me

Check one to eight highlights, then click **Quiz Me…**. Review and edit the selected excerpts before sending them to Caelvyr for questions, an answer key and flashcards. The companion app may send your reviewed request to an AI provider. A compatible Caelvyr desktop installation is required. Cancel to keep the draft local.

## Clean up tabs

Choose **File → Tab Cleanup…** or search for it in **⌘K**. Review exact URL duplicates and tabs idle for at least an hour in the current Space. Only duplicates start checked. Hover over a row to inspect its URL. Save work first, then choose **Close Selected**. Vaeltrio rechecks candidates and skips protected tabs, including the active tab, pins, split panes and loaded pages with detected forms or edits.

With idle sleep enabled, empty background dashboards can now release their web views. Dashboards with unfinished searches or back and forward history stay loaded.

## Development checks

Run `Tests/Insight/run.sh` for offscreen WebKit, sidebar, storage, citation, cleanup and sleeping-dashboard tests. Set `INSIGHT_PREVIEW` to a local PNG path to capture the synthetic sidebar fixture. Run `Tests/Research/run.sh`, `Tests/Research/focus.sh` and `Tests/SpaceHome/native.sh` to check existing research workflows and browser layout.
