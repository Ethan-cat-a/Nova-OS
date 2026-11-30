<div align="center">
  <img src="https://raw.githubusercontent.com/Ethan-cat-a/Nova-OS/main/assets/nova-icon.png" alt="NOVA OS app icon" width="160" />
  <h1>NOVA OS for Mac</h1>
  <p><strong>Search, browse, and shape your web workspace.</strong></p>
  <p>
    <img src="https://img.shields.io/badge/macOS-13%2B-5967e8?style=for-the-badge&logo=apple&logoColor=white" alt="macOS 13 or later" />
    <img src="https://img.shields.io/badge/Apple_Silicon-Intel-7654df?style=for-the-badge" alt="Apple Silicon and Intel" />
    <img src="https://img.shields.io/badge/version-1.4.3-172146?style=for-the-badge" alt="Version 1.4.3" />
  </p>
  <p>
    <a href="https://github.com/Ethan-cat-a/Nova-OS/releases/download/v1.4.3/Nova-OS-Installer.pkg"><strong>↓ Download NOVA OS 1.4.3</strong></a>
    &nbsp; · &nbsp;
    <a href="https://nova-os-browser.vercel.app/">Official NOVA OS website</a>
    &nbsp; · &nbsp;
    <a href="https://github.com/Ethan-cat-a/Nova-OS/releases/tag/v1.4.3">Release notes</a>
  </p>
</div>

---

NOVA OS is a native macOS browser built with WebKit. It brings NOVA Search, everyday websites, and saved workspaces together in one app.

## NOVA OS 1.4.3 — Trails and Compare

NOVA OS 1.4.3 adds three connected ways to move through research: save a Space as a Trail, compare open web pages side by side, and reach browser actions from the NOVA Command Bar. Trails keep their tab names and addresses on this Mac; they do not save page contents.

- **NOVA Morph** (`⌘⇧M`) applies reversible, reviewed page styles locally. Choose a preset or describe a supported change; no page content is sent to AI.
- **NOVA Dimension** (`⌘⇧D`) gives each Space a persistent canvas for website cards and private notes. Load up to four temporary live previews at once.
- **NOVA Flow** keeps up to eight named Spaces, persistent tabs, pinned and reorderable tabs, and Visual Tab Gallery (`⌘⇧G`). Save a Space as a **NOVA Trail**, then add its tabs back later. Compare two open sites side by side (`⌘⇧C`).
- **NOVA Command Bar** (`⌘K`) searches tabs, bookmarks, history, and commands. Open it from the new toolbar button or run Trail and Compare actions from it.
- **NOVA Search** offers All, Images, Videos, and News. Its optional **Google AI Overview** link opens Google for the current query; NOVA Search stays the default, and Google decides when an overview appears. The address bar also opens websites and suggests recent destinations.

## Browse in your own rhythm

The built-in browser uses macOS WebKit; it does not add Google Chrome. It supports back, forward, reload, HTTPS completion, bookmarks, history, downloads, and session restore. Saved workspace state stays on this Mac. Website browsing and fresh search results require an internet connection.

| Search | Spaces | Dimension |
| --- | --- | --- |
| Switch between All, Images, Videos, and News | Keep tabs and canvas boards organized by project | Gather websites and notes on a zoomable canvas |

## Automatic updates

NOVA OS 1.4.3 (build 15) includes a Sparkle-signed update archive. Sparkle verifies it with the public key embedded in the app. Existing installations that use the matching key can receive the update through the appcast feed.

The app bundle is ad-hoc code-signed. The installer package is not Developer ID signed or notarized, so macOS may require approval in **System Settings → Privacy & Security** when installing it.

## Install

1. Download **NOVA OS 1.4.3** above.
2. Open `Nova-OS-Installer.pkg` and follow the Installer steps.
3. Find **NOVA OS** in `/Applications`.

NOVA OS requires macOS 13 or later and an internet connection.

## Build from source

On a Mac with Swift and the macOS SDK installed:

```sh
./build.sh
```

With `.secrets/sparkle-ed25519.private`, the script builds the universal app, installer, signed update archive, and appcast. `NOVA_INSTALLER_ONLY=1 ./build.sh` builds an installer without a Sparkle update archive. The first build needs network access to resolve Sparkle.

The private signing key belongs in the ignored `.secrets/` directory and is never committed. Keep a secure backup: future update archives must use the same key. Its matching public key is embedded in `Info.plist`.
