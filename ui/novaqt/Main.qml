import QtQuick
import QtQuick.Window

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
    }
    Timer {
        interval: 15000
        repeat: true
        running: root.visible
        onTriggered: root.clockMs = Date.now()
    }
    function revealRail() {
        const row = rails[railIndex]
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
                cardIndex = 0
                revealRail()
                return
            }
        }
        if (step < 0) { zone = "hero"; page.contentY = 0 }
    }
    function move(dx, dy) {
        if (metadataEntry !== null || overlay.pairingVisible || overlay.qualityVisible || novaHome.featuredInfoVisible || editingSearch) return
        if (zone === "nav") {
            tabIndex = Math.max(0, Math.min(6, tabIndex + dx))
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
        if (metadataEntry !== null) { metadataEntry = null; return }
        if (overlay.pairingVisible) { overlay.pairingVisible = false; return }
        if (overlay.qualityVisible) { overlay.qualityVisible = false; return }
        if (novaHome.featuredInfoVisible) {
            novaHome.closeFeaturedInfo()
            novaHome.playFeatured()
        } else if (editingSearch) nav.submitSearch()
        else if (zone === "nav") {
            if (tabIndex === 6) overlay.pairingVisible = true
            else if (tabIndex === 5) overlay.qualityVisible = true
            else nav.activateTab(tabIndex)
        } else if (inCatalog) overlay.openSelected(novaHome.selectedItem)
        else if (zone === "hero") hero.activate(heroIndex)
        else if (zone === "rail") rails[railIndex].openCard(cardIndex)
    }
    function goBack() {
        if (metadataEntry !== null) { metadataEntry = null; return }
        if (overlay.pairingVisible) overlay.pairingVisible = false
        else if (overlay.qualityVisible) overlay.qualityVisible = false
        else if (novaHome.featuredInfoVisible) novaHome.closeFeaturedInfo()
        else if (editingSearch) nav.searchOpen = false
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
    Shortcut { sequence: "F9"; enabled: root.metadataEntry === null; onActivated: overlay.qualityVisible = !overlay.qualityVisible }

    Flickable {
        id: page
        anchors.fill: parent
        contentWidth: width
        contentHeight: Math.max(height, rows.y + rows.height + 52)
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        NovaHero {
            id: hero
            width: page.width
            selectedAction: root.zone === "hero" ? root.heroIndex : -1
            railTop: root.homeRowsTop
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
                heading: "TV en vivo"
                entries: novaHome.channels
                sectionId: 0
                channel: true
                visible: novaHome.catalogConnected
            }
            NovaRail {
                id: seriesRail
                selected: root.zone === "rail" && root.railIndex === 3 ? root.cardIndex : -1
                now: root.clockMs
                width: rows.width
                heading: "Series"
                entries: novaHome.series
                sectionId: 1
                channel: false
                visible: novaHome.catalogConnected
            }
            NovaRail {
                id: movieRail
                selected: root.zone === "rail" && root.railIndex === 4 ? root.cardIndex : -1
                now: root.clockMs
                width: rows.width
                heading: "Películas"
                entries: novaHome.movies
                sectionId: 2
                channel: false
                visible: novaHome.catalogConnected
            }
            NovaRail {
                id: discoveryRail
                onMetadataRequested: (entry) => root.metadataEntry = entry
                selected: root.zone === "rail" && root.railIndex === 5 ? root.cardIndex : -1
                now: root.clockMs
                width: rows.width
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
        onMetadataRequested: (entry) => root.metadataEntry = entry
        z: pairingVisible || qualityVisible ? 48 : 33
    }
    NovaTopNav {
        anchors.top: parent.top
        width: parent.width
        id: nav
        onPairRequested: { searchOpen = false; overlay.pairingVisible = true }
        onSettingsRequested: { searchOpen = false; overlay.qualityVisible = true }
        selected: root.zone === "nav" ? root.tabIndex : -1
        onTabChosen: (index) => {
            root.tabIndex = index
            if (index === 0) { root.zone = "hero"; page.contentY = 0 }
            else if (index < 4) root.zone = "grid"
        }
        visible: !overlay.pairingVisible && !overlay.qualityVisible && !novaHome.featuredInfoVisible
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
        visible: !novaHome.loading &&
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

    // A real information view: never opens a random movie or reuses another
    // title's plot. Both actions reference the SAME featured catalog entry.
    Item {
        anchors.fill: parent
        visible: novaHome.featuredInfoVisible
        z: 50
        Rectangle {
            anchors.fill: parent
            color: "#DD000000"
            MouseArea {
                anchors.fill: parent
                onClicked: novaHome.closeFeaturedInfo()
            }
        }
        Rectangle {
            id: detailsCard
            width: Math.min(620,root.width - 80)
            height: Math.min(400,root.height - 90)
            anchors.centerIn: parent
            color: "#18181D"
            border.color: "#26262C"
            border.width: 1
            radius: 19
            antialiasing: true
            Text {
                x: 30; y: 31
                width: parent.width - 65
                text: novaHome.featuredTitle
                font.family: "Segoe UI"
                font.pixelSize: 31
                font.weight: Font.Bold
                color: "#FFFFFF"
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
            Text {
                x: 31; y: 112
                width: parent.width - 65
                height: parent.height - 205
                text: novaHome.featuredDescription || "El catálogo no proporciona una sinopsis para este título."
                font.family: "Segoe UI"
                font.pixelSize: 17
                lineHeight: 1.25
                color: "#CBC9D1"
                wrapMode: Text.WordWrap
                maximumLineCount: 7
                elide: Text.ElideRight
            }
            Rectangle {
                x: 30
                y: parent.height - 72
                width: 168
                height: 43
                radius: 11
                color: infoPlayMouse.containsMouse ? "#E8E4F5" : "#F5F2FA"
                Text {
                    anchors.centerIn: parent
                    text: "▶  Reproducir"
                    color: "#18131F"
                    font.family: "Segoe UI"
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                }
                MouseArea {
                    id: infoPlayMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        novaHome.closeFeaturedInfo()
                        novaHome.playFeatured()
                    }
                }
            }
            Text {
                x: parent.width - 38
                y: 11
                text: "×"
                font.pixelSize: 27
                color: "#FFFFFF"
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: novaHome.closeFeaturedInfo()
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
            Text { text: "NOVA  /  DESCUBRIR"; color: "#E50914"; font.pixelSize: 18; font.bold: true }
            Text {
                width: parent.width
                text: root.metadataEntry ? root.metadataEntry.title || "" : ""
                textFormat: Text.PlainText
                color: "#F4F4F5"
                font.pixelSize: 42
                font.bold: true
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
            Text { text: "Solo información · Fuente de reproducción no disponible"; color: "#C4C4CC"; font.pixelSize: 17 }
            Flickable {
                width: parent.width
                height: Math.max(100, parent.height - 250)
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
                width: 144; height: 44; radius: 4
                color: "#F4F4F5"
                Text { anchors.centerIn: parent; text: "Volver"; color: "#0B0B0D"; font.bold: true; font.pixelSize: 17 }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.metadataEntry = null }
            }
        }
    }
    Rectangle {
        anchors.fill: parent
        z: 100
        color: "black"
        opacity: 0.85 * (1 - novaHome.brightness / 100)
        Behavior on opacity { NumberAnimation { duration: 100 } }
    }
}
