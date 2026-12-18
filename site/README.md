# Vaeltrio — Mac browser website

The marketing and download site for **Vaeltrio**, a native WebKit browser for macOS.

- **Vercel project:** `nova-os`, with `site/` as its root directory
- **Current website address:** [nova-os-browse.vercel.app](https://nova-os-browse.vercel.app/)
- **Source repository:** `Ethan-cat-a/Nova-OS` (the existing public repo and updater URLs remain in place during the rebrand)
- **Current public build:** [Vaeltrio 2.0.0 installer](https://github.com/Ethan-cat-a/Nova-OS/releases/download/v2.0.0/Vaeltrio-Installer.pkg)
- **Release notes:** [Vaeltrio 2.0.0](https://github.com/Ethan-cat-a/Nova-OS/releases/tag/v2.0.0)

The site uses semantic HTML, CSS, and plain JavaScript. It includes accessible mobile navigation, light/dark/automatic appearance preferences, reduced-motion support, scroll reveals, an interactive concept preview, and working search and download links.

## Deploy

Push changes to `site/` on `main`. Vercel deploys the connected `nova-os` project from this directory.

The browser preview is illustrative, not a web implementation of the native WKWebView browser. Search requests go to Vaeltrio Search and do not create AI Overviews.

## Search routes and compatibility

The preview search form opens `search.html?q=...`, which renders All, Images, Videos, and News results through `/api/search`. It validates result links and uses Google results as a fallback if Vaeltrio Search is temporarily unavailable.

`vercel.json` forwards `/api/search` to the retained `nova-os-legacy.vercel.app` service. Keep that route working while supported macOS installations depend on it. The legacy `/api/research` route is retained for older clients; current releases no longer send AI Overview requests.
