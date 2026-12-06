# Nova 2.0 — UI polish after Alpha 3 adapter

- Full-screen metadata-only detail view, with scrollable description and no play button, from local discovery or merged search. Keyboard/paired directional remote selection and back close the view.
- Continue watching cards use the Notflix visual reference 336 × 189; portrait rails remain 210 × 311.
- Catalog grid adapts to available width; mixed channel results retain wider cells.
- Plain-text rendering for card titles and descriptions; accessible card actions.
- Registered nova_live_discovery_test in Windows CTest; no network requests in the test.
- Reproduced the existing pure C++ merge test from branch source locally using g++ -std=c++17 -Wall -Wextra -Werror; output: Discovery merge passed.
- Qt SDK unavailable in the local environment. QML runtime, CTest Qt target, Windows build, and real Veyra playback are not validated. Live adapter is still not bound to app runtime. No main changes or releases.
