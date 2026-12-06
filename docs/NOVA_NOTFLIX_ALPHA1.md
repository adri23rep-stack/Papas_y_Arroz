# Nova 2.0 — Notflix Alpha 1

Visual reference: [DaoeZ/Notflix](https://github.com/DaoeZ/notflix), uploaded source snapshot aee68011338b19104f5a7391233fdd180b2b4882 (GPL-3.0; built on Nuvio). Reference files: NotflixVisualSpec.kt, NotflixHomeContent.kt, NotflixBillboard.kt and assets/readme/card.jpg. This pass independently implements the visual parameters in existing Qt Quick components; no Android source files, logos, fonts, executable plugins or binaries are imported. Review GPL obligations and asset provenance before incorporating or distributing upstream code.

Base: feature/nova-veyra-engine, not main. The catalog, player, remote protocol and build configuration remain unchanged. No new network calls.

- Full-width hero and first row near 72% of window height.
- Red/black palette, NOVA wordmark and compact navigation.
- 210 × 311 home VOD posters, 378-wide expanded card after 1200 ms, 150 ms expansion and 90 ms focus animation.
- Desktop adaptation: description sits beside portrait art because current Nova model exposes artwork and description but no per-card landscape backdrop. Original Notflix's stacked card is a later target.
- Retain current open-card dispatch and keyboard/iPhone navigation. No trailer autoplay, profiles, Top 10 or new catalog providers in this pass.

## Acceptance checks (pending Windows build)
1. Start at 900×620, 1280×800 and fullscreen; inspect hero and rows.
2. Keyboard, mouse and paired iPhone: move across rows, open the same selected title, return, search and settings.
3. Hover/focus a VOD poster for 1.2 seconds; ensure expansion and collapse, no overlap, no lost selection; repeat with missing art/description.
4. Confirm TV, continue watching, demo, and catalog grid still work.
5. Verify Veyra playback, quality switches, HDR, interpolation and fullscreen on Windows with actual media; do not infer runtime success from a source diff.
6. Next phase: normalize authorized catalog providers by stable IDs, retain source provenance and never load untrusted executable plugins or disable certificate validation.

No release or main merge authorized in this phase.
