import QtQuick

Item {
    id: rail
    property int selected: -1
    property double now: 0
    signal metadataRequested(var entry)
    function openCard(index) {
        if (!entries || index < 0 || index >= entries.length) return
        if (entries[index].metadataOnly) { metadataRequested(entries[index]); return }
        if (demo) novaHome.openDemo(index)
        else if (sectionId === -1) novaHome.openContinue(index)
        else novaHome.openHomeCard(sectionId, index)
    }
    property string heading: ""
    property var entries: []
    property bool channel: false
    property bool demo: false
    property real cardScale: 1.0
    property int openingDelay: 1200
    property bool reduceMotion: false
    readonly property int posterHeight: Math.round(311 * cardScale)
    readonly property int resumeHeight: Math.round(189 * cardScale)
    readonly property int railBody: channel ? 204 : sectionId === -1 ? resumeHeight + 52 : Math.max(300, posterHeight) + 59
    property int sectionId: -1
    property bool showBrowse: sectionId >= 0
    readonly property bool empty: !entries || entries.length === 0
    height: empty ? 90 : railBody + 54
    width: parent ? parent.width : 1280

    Text {
        id: headingText
        x: 34
        y: 0
        text: rail.heading
        font.family: "Segoe UI"
        font.pixelSize: 23
        font.weight: Font.DemiBold
        color: "#F4F3F7"
        renderType: Text.QtRendering
    }

    Text {
        x: rail.width - 145
        y: 7
        visible: rail.showBrowse
        text: "Ver todo   ›"
        font.family: "Segoe UI"
        font.pixelSize: 15
        color: browseMouse.containsMouse ? "#F4F4F5" : "#B3B1BD"
        Behavior on color { enabled: !rail.reduceMotion; ColorAnimation { duration: 170 } }
        MouseArea {
            id: browseMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: novaHome.openSection(rail.sectionId)
        }
    }

    Text {
        x: 34
        y: 49
        width: rail.width - 110
        text: rail.demo ? "No hay video de prueba en esta instalación." :
              rail.sectionId === -1
            ? "Tus episodios pendientes aparecerán aquí cuando tengas progreso guardado."
            : novaHome.loading ? "Conectando al catálogo..."
            : novaHome.previewsLoading ? "Cargando portadas en segundo plano. Pulsa Ver todo para navegar."
            : "No hay contenido en esta sección."
        color: "#85848F"
        font.family: "Segoe UI"
        font.pixelSize: 14
        visible: rail.empty
        elide: Text.ElideRight
    }

    ListView {
        id: strip
        objectName: "novaRailList"
        x: 0
        y: headingText.implicitHeight + 2
        width: rail.width
        leftMargin: 34
        rightMargin: 34
        height: rail.railBody
        model: rail.entries
        orientation: ListView.Horizontal
        spacing: 7
        interactive: true
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        maximumFlickVelocity: 2200
        flickDeceleration: 4800
        cacheBuffer: 350
        currentIndex: rail.selected

        delegate: NovaCard {
            required property var modelData
            required property int index
            entry: modelData
            inRail: true
            onWidthChanged: {
                if (focused && expanded && !strip.dragging && !strip.flicking)
                    Qt.callLater(strip.revealSelected)
            }
            channel: rail.channel
            cinematicExpansion: !rail.channel && rail.sectionId >= 0
            artWidth: rail.channel ? 224 : Math.round((rail.sectionId === -1 ? 336 : 210) * rail.cardScale)
            artHeight: rail.channel ? 126 : rail.sectionId === -1 ? rail.resumeHeight : rail.posterHeight
            openingDelay: rail.openingDelay
            reduceMotion: rail.reduceMotion
            live: rail.channel && !rail.demo
            now: rail.now
            focused: rail.selected === index
            onActivated: rail.openCard(index)
        }
        function revealSelected() {
            if (currentIndex >= 0 && currentIndex < count)
                positionViewAtIndex(currentIndex,ListView.Contain)
        }
        onCurrentIndexChanged: revealSelected()
        WheelHandler {
            target: null
            onWheel: (ev) => {
                // Ordinary vertical scrolling belongs to the home page.
                // Use horizontal wheels/trackpads or Shift+wheel for this rail.
                const delta = ev.angleDelta.x !== 0 ? ev.angleDelta.x :
                    (ev.modifiers & Qt.ShiftModifier) ? ev.angleDelta.y : 0
                if (!delta || strip.contentWidth <= strip.width) { ev.accepted = false; return }
                strip.contentX = Math.max(strip.originX - strip.leftMargin,Math.min(
                    strip.originX + strip.contentWidth + strip.rightMargin - strip.width,
                    strip.contentX - delta / 120 * 225))
                ev.accepted = true
            }
        }
    }
}
