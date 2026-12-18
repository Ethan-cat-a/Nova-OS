# Vaeltrio 2.0.0 · Caelvyr Desktop

This release pairs Vaeltrio 2.0.0 (21) with Caelvyr for Mac 2.12.0 (64). Both apps advertise bridge version 1. Earlier Caelvyr builds keep their usual global shortcut. Vaeltrio’s built-in ⌘J sidebar and ⇧⌘J Lens work independently.

## Try the integration

With both apps installed, open a webpage in Vaeltrio. Press ⌘K and type **Caelvyr**.

| Command | What happens |
| --- | --- |
| Ask Caelvyr Bubble | Review selected text or a page excerpt. Confirm **Ask** in Caelvyr to send it to your configured provider. |
| Create Study Guide in Caelvyr | Review the article, edit the study prompt in the drawer and send when ready. Edit the result and export as DOCX or PDF. |
| Open Repo / Patch in Caelvyr | Highlight a diff or error, review the text and choose a local project folder. Check the branch, select files and review the task. The proposed diff requires separate approval before writing. |

With Caelvyr running and Vaeltrio in front, **⇧⌘Space** requests the tab title, address and selected text. If WebKit cannot read the selection, paste it into the preview. Continue to Caelvyr to review or remove the attachment. The shortcut alone never sends text to an AI provider.

## Privacy and recovery

- Capture requires a loaded HTTP or HTTPS page in a persistent web view. Local files, private sessions and browser start pages are excluded. A PDF may require manual paste.
- Vaeltrio removes URL credentials, query parameters and fragments. The path, title and page text may still contain private information. Edit them before continuing.
- The launch URL contains a random reference. The reviewed payload travels through a named macOS pasteboard separate from the general clipboard. Caelvyr clears it on read and rejects references older than 45 seconds. This mechanism assumes trusted local apps on the same Mac.
- A new navigation or tab switch invalidates the pending preview. For an existing draft, finish or clear it before importing a study guide or patch.
- Browser patch requests start with no project files selected. Caelvyr checks selected file hashes before sending, when interpreting the response and before applying changes. Standard Git checkouts also get a branch check. A linked worktree or an unreadable Git HEAD displays a warning instead.

## Verification

Run from the Vaeltrio checkout with the matching Caelvyr source available.

~~~sh
Tests/DesktopBridge/run.sh ../caelvyr-vaeltrio-2
~~~

The test runs a temporary sandboxed Mac app, exercises the four handoffs, checks notification delivery and replay protection, and tests exports and patch safeguards using synthetic data. It does not contact a model or install either app.

For manual verification, test both packaged apps together. Check the global shortcut, cancellation and tab changes during review, a real PDF, provider selection, and approval of a disposable patch in the full desktop interface.
