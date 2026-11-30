# NOVA OS 1.4.2 — Packaging update

This maintenance release carries forward the useful packaging changes from the local update: a consistent `Nova-OS-Installer.pkg` filename and a versioned signed Sparkle archive distributed with its GitHub release. The updater feed continues to point at the versioned GitHub release asset so downloads are tied to the exact published build. Search adds an optional Google AI Overview link for the current query; NOVA Search remains the default, and Google decides when to show an overview.

The app retains the 1.4.1 browser features: NOVA Morph, NOVA Dimension, Flow Spaces, NOVA Search, pinned tabs, and Focus Reader. AI Overview remains disabled in the native app.

The app bundle is ad-hoc signed. The installer is not Developer ID signed or notarized. Sparkle verifies the update archive using the existing public key embedded in NOVA OS.
