# Vaeltrio 2.3 development guide

## Recall

Open **History → Recall** and type a topic, host or time phrase. From **⌘K**, start with `recall` or try one of these questions.

- `Find that article about black holes I read last Tuesday`
- `recall pages last week`
- `what did I search for yesterday`

Recall matches keywords in titles, addresses and search terms. It understands today, yesterday, last week and the most recent previous occurrence of a named weekday in English. Dates use the Mac’s calendar and time zone. The first seven matches appear, with title matches ranked above address matches. Return switches to the matching tab in this Space or opens a new one.

Matching happens locally over the browser’s existing history, shared across Spaces. History keeps up to 100 distinct pages and searches with their most recent visit. Clearing history removes Recall matches. There is no separate copy of page contents. Opening a result may load the website or run the saved search again.

## Resume a split

Press **⌘\\** or choose **Open in Split View** from a tab’s context menu. Adjust the divider and select either pane. Switching Spaces and reopening the app restore the pair, order, selected tab and divider position. Leaving Split View or closing a pane clears the saved pair. Pages can reload after a restart, so save drafts before quitting.

## Compare two sources

With a compatible Caelvyr desktop app installed, open two regular webpages in Split View. Press **⌘K** and type **Compare both tabs in Caelvyr**. Review and edit the excerpts before continuing. The active pane is source 1. Each pane contributes up to 4,000 characters from the selection or article. Addresses omit credentials, query strings and fragments. Check the remaining text and paths for private details.

Caelvyr’s existing Agent page requests still target just the active pane. Sharing both excerpts requires the separate comparison command. Cancel to keep the draft in Vaeltrio.

## Verification

Run `Tests/Recall/run.sh` for local search, workspace migration, invalid split recovery, WebKit excerpt checks and divider restoration. Run `Tests/DesktopBridge/run.sh /path/to/caelvyr` to check the companion handoff using synthetic data.
