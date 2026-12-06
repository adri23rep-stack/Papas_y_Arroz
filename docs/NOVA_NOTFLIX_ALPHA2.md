# Nova 2.0 Alpha 2 — Discovery

Based on Notflix CatalogResponseDto and CatalogRepositoryImpl, which expose a metas array. Independently implemented in C++/Qt. Copy docs/notflix_catalog.example.json as notflix_catalog.json into Nova's working directory, then refresh. Replace the fixture with a catalog snapshot you are authorized to use. No service or provider is bundled.

- The discovery rail and unified desktop search read metadata only. No playback URLs, plugins, scripts, credentials or artwork URLs are used.
- Existing playable provider items take precedence in search if their IDs are explicitly IMDb and content type matches. Other IDs are namespaced to the single snapshot; no fuzzy title matching.
- The file is read in a separate worker. Max 2 MiB, 2000 items; invalid inputs result in an empty rail. Existing catalog and session remain independent.
- Entries are marked Solo información and never routed to a playback resolver. Source snapshots are not written into provider caches.
- No live addon fetching, pagination, remote iPhone catalog browsing integration or playback source federation yet.
- CTest nova_discovery_test checks merge priority, duplicate handling and type separation. Windows and Qt runtime validation remain pending.
