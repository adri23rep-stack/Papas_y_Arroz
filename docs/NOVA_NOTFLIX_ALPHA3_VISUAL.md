# Alpha 3 visual refinement

Reference: uploaded NotflixVisualSpec.kt and NotflixHomeContent.kt. Original default expanded portrait mode divides the artwork and panel into 58% / 42%; 378 wide, 311 high, 1200 ms dwell, 150 ms expansion. The Qt implementation now stacks the panel below artwork rather than beside it, measures at final width and clips reveal. It uses the existing portrait when no landscape metadata is available. No upstream binaries, font assets or executable plugins are imported.

Other changes: full-screen featured details; explicit Play / Back selection for keyboard and paired remote; Discover tab alongside existing TV, Series, Movies and Search.

Validation executed: the three files include/catalog.hpp, include/nova_discovery.hpp and tests/nova_discovery_test.cpp were copied from the branch and verified using their exact Git blob SHA-1 values (25941ec7c559bb4001fbe2f15b222ea902c60255, 1c8d07ac2d427bee9e5ae04661b384acbe64cacb, dc634c9095e286d73261f007f7467838009976f8). Compiled with g++ -std=c++17 -Wall -Wextra -Werror -fsanitize=address,undefined. Output: Discovery merge passed; no sanitizer diagnostic.

New offline visual regression test: tests/qml/tst_nova_card.qml. From repository root, run qmltestrunner -input tests/qml with a Qt 6 installation including Quick Test. Not executed here: Qt SDK unavailable. Windows build, real catalog fetching, Veyra runtime and trailer playback remain unverified. Live discovery adapter remains disconnected; this patch does not modify the blocked runtime integration or player. No main changes or release.
