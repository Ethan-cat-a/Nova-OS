# NOVA OS — official Mac browser website

The official marketing and download site for **NOVA OS for macOS**.

- **Vercel project:** `nova-os`, with `site/` as its root directory
- **Public website:** [nova-os-browser.vercel.app](https://nova-os-browser.vercel.app/)
- **GitHub:** `Ethan-cat-a/Nova-OS/site`
- **Current release:** [NOVA OS 1.4.1 installer](https://github.com/Ethan-cat-a/Nova-OS/releases/download/v1.4.1/Nova-OS-Installer.pkg)
- **Release notes:** [NOVA OS 1.4.1](https://github.com/Ethan-cat-a/Nova-OS/releases/tag/v1.4.1)

The site uses semantic HTML, CSS, and plain JavaScript. It includes accessible mobile navigation, light/dark/automatic appearance preferences, reduced-motion support, scroll reveals, an interactive concept preview, and working search and download links.

## Deploy

Push changes to `site/` on `main`. Vercel deploys the connected `nova-os` project from this directory; GitHub Pages also publishes the static site.

The browser preview is illustrative, not a web implementation of the native WKWebView browser. Search requests go to NOVA Search and do not create AI Overviews.

## Search routes and compatibility

The preview search form opens `search.html?q=...`, which renders All, Images, Videos, and News results through `/api/search`. It validates result links and uses Google results as a fallback if NOVA Search is temporarily unavailable.

`vercel.json` forwards `/api/search` to the retained `nova-os-legacy.vercel.app` service. Keep that route working while supported macOS installations depend on it. The legacy `/api/research` route is retained for older clients; NOVA OS 1.4.1 no longer sends AI Overview requests.
