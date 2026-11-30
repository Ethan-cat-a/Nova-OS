# NOVA OS 1.4.1 — Dimension maintenance update

AI Overview has been removed from the native app while NOVA Intelligence infrastructure is improved. This includes the search-result card, JavaScript handler, Swift request and response path, overview cache, and menu preference. No automatic overview request to the NOVA Intelligence chat endpoint remains. Ordinary web, image, video, and news search remain available, alongside Morph, Dimension, and Flow. Older installed versions still contain the previous AI feature; this patch does not change or disable the shared AI backend.

The 1.4.1 release includes a Sparkle-signed update archive for installations with the matching embedded public key. The installer package remains ad-hoc signed and is not notarized.

Release checks: no overview code in Swift sources; regular search and Morph/Dimension integration retained; Swift test suite; universal installer and signature verification. Full physical Mac GUI testing is not performed by CI.
