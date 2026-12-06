# Alpha 3 — Live metadata adapter (not yet wired into UI)

Reference from the uploaded Notflix source: AddonPreferences.kt (default Cinemeta endpoint), AddonManifestDto.kt (catalog descriptors), CatalogResponseDto.kt (metadata), CatalogRepositoryImpl.kt (catalog URL format).

The independently implemented adapter in include/nova_live_discovery.hpp handles HTTPS manifest and catalog JSON retrieval, with strict TLS checks, no redirects, limited response sizes and request timeouts. It ignores stream URLs and executable plugins. It supports up to three locally configured manifest URLs and four catalog routes per manifest, only movie/series without required extras. Default metadata endpoint if used: https://v3-cinemeta.strem.io/manifest.json. Optional nova_catalog_sources.json format: {"manifests":[]} disables fetching. No credential-bearing URL configuration.

The Qt metadata parser is shared by local snapshots and live responses. No live calls are made by the current app because the UI integration has not been committed. The prior Alpha 2 home header was restored after an incomplete write. The new offline test source has not been built or run; Qt/Windows compilation, TLS integration tests, catalog response validation and live UI binding are pending. No provider playback integration, image imports, pagination or release.
