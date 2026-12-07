import QtQuick
import QtQuick.Window
import QtCore

Window {
    id: root
    width: 1280
    height: 800
    minimumWidth: 900
    minimumHeight: 620
    visible: true
    title: "Nova 2.0 · Notflix (desarrollo)"
    color: "#0B0B0D"

    // The banner and rails grow together on bigger displays. There is never
    // a wall of cards pasted over the image in maximized/fullscreen mode.
    readonly property real homeRowsTop:
        Math.round(height * 0.72)
    readonly property real backdropBottom: homeRowsTop + 85

    // One focus path serves the keyboard and the paired iPhone's D-pad.
    property var metadataEntry: null
    onMetadataEntryChanged: {
        if (metadataSynopsis) { metadataSynopsis.cancelFlick(); metadataSynopsis.contentY = 0 }
    }
    property bool appearanceOpen: false
    property int appearanceRow: 0
    property alias cardSizePercent: appearanceSettings.cardSizePercent
    property alias cardOpeningMs: appearanceSettings.cardOpeningMs
    property alias reduceHomeMotion: appearanceSettings.reduceHomeMotion
    Settings {
        id: appearanceSettings
        category: "Appearance"
        location: StandardPaths.writableLocation(StandardPaths.AppLocalDataLocation).toString() + "/nova-appearance.ini"
        property int cardSizePercent: 100
        property int cardOpeningMs: 1200
        property bool reduceHomeMotion: false
        Component.onCompleted: {
            if ([75, 87, 100].indexOf(cardSizePercent) < 0) cardSizePercent = 100
            if ([150, 1200, 2000].indexOf(cardOpeningMs) < 0) cardOpeningMs = 1200
        }
    }
    function resetAppearance() {
        cardSizePercent = 100
        cardOpeningMs = 1200
        reduceHomeMotion = false
        appearanceSettings.sync()
    }
    readonly property var appearanceChoices: [[75, 87, 100], [150, 1200, 2000], [false, true]]
    function appearanceIndex(row) {
        const value = row === 0 ? cardSizePercent : row === 1 ? cardOpeningMs : reduceHomeMotion
        return Math.max(0, appearanceChoices[row].indexOf(value))
    }
    function changeAppearance(row, step) {
        const choices = appearanceChoices[row]
        const next = choices[(Math.max(0, appearanceIndex(row)) + step + choices.length) % choices.length]
        if (row === 0) cardSizePercent = next
        else if (row === 1) cardOpeningMs = next
        else reduceHomeMotion = next
        appearanceSettings.sync()
    }
    property bool featuredDetailsOpen: novaHome.featuredInfoVisible
    property int featuredAction: 0
    onFeaturedDetailsOpenChanged: featuredAction = 0
    property string zone: "hero"
    property int heroIndex: 0
    property int railIndex: 0
    property int cardIndex: 0
    property int tabIndex: 0
    property double clockMs: Date.now()
    property var rails: [demoRail, resumeRail, tvRail, seriesRail, movieRail, discoveryRail]
    readonly property bool editingSearch: nav.searchOpen
    property bool inCatalog: novaHome.browsing
    onInCatalogChanged: {
        zone = inCatalog ? "grid" : "hero"
        nav.searchOpen = false
        page.contentY = 0
        metadataEntry = null
    }
    Timer {
        interval: 15000
        repeat: true
        running: root.visible
        onTriggered: root.clockMs = Date.now()
    }
    function revealRail() {
        const row = rails[railIndex]
        if (!row || !row.visible || row.empty) return
        const top = rows.y + row.y - nav.height - 12
        const bottom = rows.y + row.y + row.height + 12
        page.contentY = Math.max(0, Math.min(page.contentHeight - page.height,
            Math.min(top, Math.max(page.contentY, bottom - page.height))))
    }
    function stepRail(from, step) {
        for (let i = from + step; i >= 0 && i < rails.length; i += step) {
            if (rails[i].visible && !rails[i].empty) {
                zone = "rail"
                railIndex = i
                cardIndex = Math.min(from < 0 ? 0 : cardIndex, rails[i].entries.length - 1)
                revealRail()
                return
            }
        }
        if (step < 0) { zone = "hero"; page.contentY = 0 }
    }
    function move(dx, dy) {
        if (appearanceOpen) {
            if (dy) appearanceRow = Math.max(0, Math.min(4, appearanceRow + dy))
            if (dx && appearanceRow < 3) changeAppearance(appearanceRow, dx)
            return
        }
        if (metadataEntry !== null) {
            if (dy) metadataSynopsis.flick(0, -dy * 600)
            return
        }
        if (overlay.pairingVisible || overlay.qualityVisible || editingSearch) return
        if (featuredDetailsOpen) {
            if (dx) featuredAction = Math.max(0, Math.min(1, featuredAction + dx))
            return
        }
        if (zone === "nav") {
            tabIndex = Math.max(0, Math.min(8, tabIndex + dx))
            if (dy > 0) zone = inCatalog ? "grid" : "hero"
        } else if (inCatalog) {
            if (dy < 0 && overlay.atFirstRow) zone = "nav"
            else overlay.moveGrid(dx, dy)
        } else if (zone === "hero") {
            heroIndex = Math.max(0, Math.min(novaHome.featuredReady ? 1 : 0, heroIndex + dx))
            if (dy < 0) zone = "nav"
            if (dy > 0) stepRail(-1, 1)
        } else if (zone === "rail") {
            if (!rails[railIndex] || rails[railIndex].empty || !rails[railIndex].visible) { zone = "hero"; return }
            if (dy) stepRail(railIndex, dy > 0 ? 1 : -1)
            else cardIndex = Math.max(0, Math.min(rails[railIndex].entries.length - 1, cardIndex + dx))
        }
    }
    function choose() {
        if (appearanceOpen) {
            if (appearanceRow === 4) appearanceOpen = false
            else if (appearanceRow === 3) resetAppearance()
            else changeAppearance(appearanceRow, 1)
            return
        }
        if (metadataEntry !== null) { metadataEntry = null; return }
        if (overlay.pairingVisible) { overlay.pairingVisible = false; return }
        if (overlay.qualityVisible) { overlay.qualityVisible = false; return }
        if (novaHome.featuredInfoVisible) {
            const play = featuredAction === 0
            novaHome.closeFeaturedInfo()
            if (play) novaHome.playFeatured()
        } else if (editingSearch) nav.submitSearch()
        else if (zone === "nav") {
            if (tabIndex === 8) overlay.pairingVisible = true
            else if (tabIndex === 7) overlay.qualityVisible = true
            else if (tabIndex === 6) { appearanceRow = 0; appearanceOpen = true }
            else nav.activateTab(tabIndex)
        } else if (inCatalog) overlay.openSelected(novaHome.selectedItem)
        else if (zone === "hero") hero.activate(heroIndex)
        else if (zone === "rail" && rails[railIndex] && rails[railIndex].visible && !rails[railIndex].empty)
            rails[railIndex].openCard(Math.min(cardIndex, rails[railIndex].entries.length - 1))
    }
    function goBack() {
        if (appearanceOpen) { appearanceOpen = false; return }
        if (metadataEntry !== null) { metadataEntry = null; return }
        if (overlay.pairingVisible) overlay.pairingVisible = false
        else if (overlay.qualityVisible) overlay.qualityVisible = false
        else if (novaHome.featuredInfoVisible) novaHome.closeFeaturedInfo()
        else if (editingSearch) nav.searchOpen = false
        else if (!inCatalog && zone === "rail" && cardIndex > 0) cardIndex = 0
        else if (!inCatalog && zone === "rail") { zone = "nav"; page.contentY = 0 }
        else { novaHome.back(); if (!inCatalog) { zone = "hero"; page.contentY = 0 } }
    }
    Connections {
        target: novaHome
        function onDirectionPressed(dx, dy) { root.move(dx, dy) }
        function onSelectPressed() { root.choose() }
        function onBackPressed() { root.goBack() }
    }
    Shortcut { sequence: "Left"; enabled: !root.editingSearch; onActivated: root.move(-1, 0) }
    Shortcut { sequence: "Right"; enabled: !root.editingSearch; onActivated: root.move(1, 0) }
    Shortcut { sequence: "Up"; enabled: !root.editingSearch; onActivated: root.move(0, -1) }
    Shortcut { sequence: "Down"; enabled: !root.editingSearch; onActivated: root.move(0, 1) }
    Shortcut { sequence: "Return"; enabled: !root.editingSearch; onActivated: root.choose() }
    Shortcut { sequence: "Enter"; enabled: !root.editingSearch; onActivated: root.choose() }
    Shortcut { sequence: "Escape"; onActivated: root.goBack() }
    Shortcut { sequence: "F8"; enabled: root.metadataEntry === null && !root.featuredDetailsOpen && !overlay.qualityVisible && !overlay.pairingVisible && !root.editingSearch; onActivated: { root.appearanceRow = 0; root.appearanceOpen = !root.appearanceOpen } }
    Shortcut { sequence: "F9"; enabled: !root.appearanceOpen && root.metadataEntry === null && !root.featuredDetailsOpen && !overlay.pairingVisible && !root.editingSearch; onActivated: overlay.qualityVisible = !overlay.qualityVisible }

    Flickable {
        id: page
        anchors.fill: parent
        contentWidth: width
        contentHeight: Math.max(height, rows.y + rows.height + 52)
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        NovaHero {
            id: hero
            onMetadataRequested: (entry) => root.metadataEntry = entry
            width: page.width
            selectedAction: root.zone === "hero" ? root.heroIndex : -1
            railTop: root.homeRowsTop
            reduceMotion: root.reduceHomeMotion
        }
        Column {
            id: rows
            x: 0
            y: root.homeRowsTop
            width: page.width
            spacing: 18

            NovaRail {
                id: demoRail
                selected: root.zone === "rail" && root.railIndex === 0 ? root.cardIndex : -1
                now: root.clockMs
                width: rows.width
                cardScale: root.cardSizePercent / 100.0
                openingDelay: root.cardOpeningMs
                reduceMotion: root.reduceHomeMotion
                heading: "Prueba local del reproductor (no es TV en vivo)"
                entries: novaHome.demoItems
                sectionId: -1
                demo: true
                channel: true
                visible: !novaHome.catalogConnected && !novaHome.loading &&
                         novaHome.demoItems.length > 0
            }
            NovaRail {
                id: resumeRail
                selected: root.zone === "rail" && root.railIndex === 1 ? root.cardIndex : -1
                now: root.clockMs
                width: rows.width
                cardScale: root.cardSizePercent / 100.0
                openingDelay: root.cardOpeningMs
                reduceMotion: root.reduceHomeMotion
                heading: "Continuar viendo"
                entries: novaHome.continueWatching
                sectionId: -1
                channel: false
                visible: novaHome.catalogConnected
            }
            NovaRail {
                id: tvRail
                selected: root.zone === "rail" && root.railIndex === 2 ? root.cardIndex : -1
                now: root.clockMs
                width: rows.width
                cardScale: root.cardSizePercent / 100.0
                openingDelay: root.cardOpeningMs
                reduceMotion: root.reduceHomeMotion
                heading: "TV en vivo"
                entries: novaHome.channels
                sectionId: 0
                channel: true
                visible: novaHome.catalogConnected
            }
            NovaRail {
                onMetadataRequested: (entry) => root.metadataEntry = entry
                id: seriesRail
                selected: root.zone === "rail" && root.railIndex === 3 ? root.cardIndex : -1
                now: root.clockMs
                width: rows.width
                cardScale: root.cardSizePercent / 100.0
                openingDelay: root.cardOpeningMs
                reduceMotion: root.reduceHomeMotion
                heading: novaHome.seriesBackup ? "Series · Respaldo XuperTV" : "Series"
                entries: novaHome.series
                sectionId: 1
                channel: false
                visible: novaHome.catalogConnected || novaHome.seriesBackup
            }
            NovaRail {
                onMetadataRequested: (entry) => root.metadataEntry = entry
                id: movieRail
                objectName: "novaHomeMovies"
                selected: root.zone === "rail" && root.railIndex === 4 ? root.cardIndex : -1
                now: root.clockMs
                width: rows.width
                cardScale: root.cardSizePercent / 100.0
                openingDelay: root.cardOpeningMs
                reduceMotion: root.reduceHomeMotion
                heading: novaHome.moviesBackup ? "Películas · Respaldo XuperTV" : "Películas"
                entries: novaHome.movies
                sectionId: 2
                channel: false
                visible: novaHome.catalogConnected || novaHome.moviesBackup
            }
            NovaRail {
                id: discoveryRail
                onMetadataRequested: (entry) => root.metadataEntry = entry
                selected: root.zone === "rail" && root.railIndex === 5 ? root.cardIndex : -1
                now: root.clockMs
                width: rows.width
                cardScale: root.cardSizePercent / 100.0
                openingDelay: root.cardOpeningMs
                reduceMotion: root.reduceHomeMotion
                heading: "Descubrir · Solo información"
                entries: novaHome.discovery
                sectionId: 3
                visible: novaHome.discovery.length > 0
            }
            Text {
                x: 54
                width: Math.max(300,page.width - 108)
                text: novaHome.status
                elide: Text.ElideRight
                color: "#85838F"
                font.family: "Segoe UI"
                font.pixelSize: 12
                leftPadding: 54
            }
        }
    }

    NovaQtOverlay {
        anchors.fill: parent
        id: overlay
        now: root.clockMs
        gridFocused: root.zone === "grid"
        reduceMotion: root.reduceHomeMotion
        onMetadataRequested: (entry) => root.metadataEntry = entry
        z: pairingVisible || qualityVisible ? 48 : 33
    }
    NovaTopNav {
        anchors.top: parent.top
        width: parent.width
        id: nav
        onAppearanceRequested: { searchOpen = false; root.appearanceRow = 0; root.appearanceOpen = true }
        onPairRequested: { searchOpen = false; overlay.pairingVisible = true }
        onSettingsRequested: { searchOpen = false; overlay.qualityVisible = true }
        selected: root.zone === "nav" ? root.tabIndex : -1
        onTabChosen: (index) => {
            root.tabIndex = index
            if (index === 0) { root.zone = "hero"; page.contentY = 0 }
            else if (index < 5) root.zone = "grid"
        }
        visible: !root.appearanceOpen && root.metadataEntry === null && !overlay.pairingVisible && !overlay.qualityVisible && !novaHome.featuredInfoVisible
        z: 36
    }

    // Keep XuperTV registration failures visible even when public TV loaded.
    // A public playlist is not proof of a licensed XuperTV session.
    Rectangle {
        x: 52
        y: 77
        width: Math.max(300, Math.min(root.width - 104, 1050))
        height: 66
        radius: 11
        color: "#D9241820"
        border.width: 1
        border.color: "#95515E"
        visible: !root.inCatalog && !novaHome.loading &&
                 (!novaHome.serviceConnected ||
                  (!novaHome.previewsLoading &&
                   novaHome.series.length === 0 && novaHome.movies.length === 0))
        z: 35
        Text {
            anchors.fill: parent
            anchors.margins: 12
            color: "#FFE4E7"
            font.family: "Segoe UI"
            font.pixelSize: 13
            wrapMode: Text.WordWrap
            elide: Text.ElideRight
            maximumLineCount: 2
            text: !novaHome.serviceConnected
                  ? "Estado de XuperTV · " + novaHome.serviceStatus
                  : "XuperTV sin series ni películas. " + novaHome.serviceStatus
        }
    }

    // Full-screen detail view. Both actions use the current featured entry.
    Item {
        anchors.fill: parent
        visible: root.featuredDetailsOpen
        z: 50
        Rectangle { anchors.fill: parent; color: "#0B0B0D" }
        MouseArea { anchors.fill: parent }
        Image {
            anchors.right: parent.right
            anchors.top: parent.top
            width: parent.width * 0.65
            height: parent.height * 0.80
            source: root.featuredDetailsOpen ? novaHome.featuredBackdrop : ""
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            cache: true
            smooth: true
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "#FF0B0B0D" }
                GradientStop { position: 0.36; color: "#F50B0B0D" }
                GradientStop { position: 0.72; color: "#5A0B0B0D" }
                GradientStop { position: 1.0; color: "#200B0B0D" }
            }
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: "#000B0B0D" }
                GradientStop { position: 0.52; color: "#000B0B0D" }
                GradientStop { position: 1; color: "#FF0B0B0D" }
            }
        }
        Column {
            anchors.left: parent.left
            anchors.leftMargin: 54
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 60
            width: Math.min(650, parent.width * 0.56)
            spacing: 15
            Text {
                text: "NOVA  /  DESTACADO"
                color: "#E50914"; font.pixelSize: 17; font.bold: true
            }
            Text {
                width: parent.width
                text: novaHome.featuredTitle
                textFormat: Text.PlainText
                font.pixelSize: root.width < 1100 ? 34 : 44
                font.bold: true; color: "#F4F4F5"
                wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
            }
            Flickable {
                width: parent.width
                height: Math.min(150, Math.max(45, detailSynopsis.implicitHeight))
                contentHeight: detailSynopsis.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Text {
                    id: detailSynopsis
                    width: parent.width
                    text: novaHome.featuredDescription || "Sin sinopsis disponible."
                    textFormat: Text.PlainText
                    color: "#C4C4CC"; font.pixelSize: 18
                    wrapMode: Text.Wrap
                }
            }
            Row {
                spacing: 12
                Rectangle {
                    width: 180; height: 46; radius: 4
                    color: root.featuredAction === 0 ? "#F4F4F5" : "#26262C"
                    Text {
                        anchors.centerIn: parent; text: "▶  Reproducir"
                        color: root.featuredAction === 0 ? "#0B0B0D" : "#F4F4F5"
                        font.pixelSize: 16; font.bold: true
                    }
                    MouseArea {
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onEntered: root.featuredAction = 0
                        onClicked: { novaHome.closeFeaturedInfo(); novaHome.playFeatured() }
                    }
                }
                Rectangle {
                    width: 120; height: 46; radius: 4
                    color: root.featuredAction === 1 ? "#F4F4F5" : "#26262C"
                    Text {
                        anchors.centerIn: parent; text: "Volver"
                        color: root.featuredAction === 1 ? "#0B0B0D" : "#F4F4F5"
                        font.pixelSize: 16; font.bold: true
                    }
                    MouseArea {
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onEntered: root.featuredAction = 1
                        onClicked: novaHome.closeFeaturedInfo()
                    }
                }
            }
        }
    }
    Rectangle {
        anchors.fill: parent
        visible: root.metadataEntry !== null
        z: 60
        color: "#0B0B0D"
        MouseArea { anchors.fill: parent }
        Column {
            anchors.fill: parent
            anchors.margins: Math.max(34, parent.width * 0.06)
            spacing: 18
            Text { id: metadataHeading; text: "NOVA  /  DESCUBRIR"; color: "#E50914"; font.pixelSize: 18; font.bold: true }
            Text {
                width: parent.width
                objectName: "novaMetadataTitle"
                id: metadataTitle
                text: root.metadataEntry ? root.metadataEntry.title || "" : ""
                textFormat: Text.PlainText
                color: "#F4F4F5"
                font.pixelSize: 42
                font.bold: true
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
            Text { id: metadataStatus; text: "Solo información · Fuente de reproducción no disponible"; color: "#C4C4CC"; font.pixelSize: 17 }
            Flickable {
                id: metadataSynopsis
                width: parent.width
                height: Math.max(60, parent.height - metadataHeading.height - metadataTitle.height - metadataStatus.height - metadataBack.height - parent.spacing * 4)
                contentHeight: synopsis.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Text {
                    id: synopsis
                    width: parent.width
                    text: root.metadataEntry ? root.metadataEntry.description || "Sin descripción disponible." : ""
                    color: "#F4F4F5"
                    font.pixelSize: 21
                    wrapMode: Text.Wrap
                    textFormat: Text.PlainText
                }
            }
            Rectangle {
                id: metadataBack
                width: 144; height: 44; radius: 4
                color: "#F4F4F5"
                Text { anchors.centerIn: parent; text: "Volver"; color: "#0B0B0D"; font.bold: true; font.pixelSize: 17 }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.metadataEntry = null }
            }
        }
    }
    Rectangle {
        anchors.fill: parent
        visible: root.appearanceOpen
        z: 70
        color: "#DE0B0B0D"
        MouseArea { anchors.fill: parent; onClicked: root.appearanceOpen = false }
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(580, parent.width - 70)
            height: 400
            radius: 8
            color: "#18181D"
            MouseArea { anchors.fill: parent }
            Column {
                anchors.fill: parent
                anchors.margins: 20
                spacing: 12
                Text { text: "Apariencia"; color: "#F4F4F5"; font.pixelSize: 26; font.bold: true }
                Repeater {
                    model: ["Tamaño de tarjetas", "Apertura de tarjetas", "Reducir movimiento", "Restaurar valores", "Volver"]
                    delegate: Rectangle {
                        required property int index
                        required property string modelData
                        width: parent.width; height: 48; radius: 4
                        color: root.appearanceRow === index ? "#F4F4F5" : "#26262C"
                        Accessible.role: Accessible.Button
                        Accessible.name: modelData
                        Accessible.onPressAction: { if (index === 4) root.appearanceOpen = false; else if (index === 3) root.resetAppearance(); else root.changeAppearance(index, 1) }
                        Text {
                            anchors.left: parent.left; anchors.leftMargin: 12; anchors.verticalCenter: parent.verticalCenter
                            text: modelData; font.pixelSize: 16; font.bold: true
                            color: root.appearanceRow === index ? "#0B0B0D" : "#F4F4F5"
                        }
                        Text {
                            anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
                            text: index === 0 ? ["Pequeño", "Mediano", "Grande"][root.appearanceIndex(0)] + "  ›" :
                                  index === 1 ? ["Rápida", "Normal", "Lenta"][root.appearanceIndex(1)] + "  ›" :
                                  index === 2 ? (root.reduceHomeMotion ? "Sí" : "No") + "  ›" : ""
                            font.pixelSize: 15; color: root.appearanceRow === index ? "#3C3C44" : "#C4C4CC"
                        }
                        MouseArea {
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onEntered: root.appearanceRow = index
                            onClicked: { if (index === 4) root.appearanceOpen = false; else if (index === 3) root.resetAppearance(); else root.changeAppearance(index, 1) }
                        }
                    }
                }
                Text { text: "Ajustes guardados localmente · F8"; color: "#C4C4CC"; font.pixelSize: 13 }
            }
        }
    }
    Rectangle {
        anchors.fill: parent
        z: 100
        color: "black"
        opacity: 0.85 * (1 - novaHome.brightness / 100)
        Behavior on opacity { enabled: !root.reduceHomeMotion; NumberAnimation { duration: 100 } }
    }
}
