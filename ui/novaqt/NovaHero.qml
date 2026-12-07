import QtQuick

Item {
    id: hero
    property int selectedAction: -1
    property bool reduceMotion: false
    readonly property var editorialMetadata: !novaHome.featuredReady && novaHome.discovery.length
        ? novaHome.discovery[0] : null
    signal metadataRequested(var entry)
    function activate(index) {
        if (editorialMetadata) { metadataRequested(editorialMetadata); return }
        if (novaHome.loading) return
        if (!novaHome.featuredReady) novaHome.refresh()
        else if (index === 1) novaHome.moreInfoFeatured()
        else novaHome.playFeatured()
    }
    property real railTop: 460
    height: railTop + 85
    width: parent ? parent.width : 1280

    Rectangle {
        anchors.fill: parent
        color: "#0B0B0D"
    }
    Image {
        id: backdrop
        // Portrait-only titles keep a portrait on the right. Never enlarge
        // a catalog thumbnail into a full-screen landscape.
        readonly property bool wide: implicitWidth >= 1200 && implicitWidth >= implicitHeight * 1.45
        anchors.right: parent.right
        anchors.rightMargin: wide ? 0 : parent.width * 0.09
        anchors.verticalCenter: parent.verticalCenter
        width: wide ? parent.width : Math.min(parent.width * 0.36, implicitWidth)
        height: wide ? parent.height : Math.min(parent.height * 0.83, implicitHeight)
        source: novaHome.featuredBackdrop
        fillMode: wide ? Image.PreserveAspectCrop : Image.PreserveAspectFit
        asynchronous: true
        cache: true
        smooth: true
        mipmap: true
        visible: novaHome.featuredReady
    }
    // Fade from image to almost-black at the LEFT where the metadata lives.
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "#EB0B0B0D" }
            GradientStop { position: 0.28; color: "#990B0B0D" }
            GradientStop { position: 0.58; color: "#140B0B0D" }
            GradientStop { position: 0.75; color: "#000B0B0D" }
        }
    }
    // Fade into the browse rails BELOW. Never end on a bright blue strip.
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.58; color: "#000B0B0D" }
            GradientStop { position: 0.86; color: "#BF0B0B0D" }
            GradientStop { position: 1.0; color: "#FF0B0B0D" }
        }
    }
    Text {
        x: 34
        anchors.bottom: featuredTitle.top
        anchors.bottomMargin: 8
        width: Math.min(710,hero.width - 110)
        text: hero.editorialMetadata ? "DESCUBRIR" : novaHome.featuredReady ? "DESTACADO" :
              novaHome.loading ? "CONECTANDO" :
              novaHome.catalogConnected ? "TU CATÁLOGO" : "CONEXIÓN PENDIENTE"
        color: "#E50914"
        font.family: "Segoe UI"
        font.pixelSize: 12
        font.weight: Font.Bold
        font.letterSpacing: 2
    }

    Text {
        id: featuredTitle
        objectName: "novaFeaturedTitle"
        x: 34
        anchors.bottom: synopsis.top
        anchors.bottomMargin: 10
        width: Math.min(710, hero.width * 0.48)
        textFormat: Text.PlainText
        text: hero.editorialMetadata ? hero.editorialMetadata.title : novaHome.featuredReady ? novaHome.featuredTitle :
              novaHome.catalogConnected ? "Explora tu catálogo" : "Catálogo desconectado"
        font.family: "Segoe UI"
        font.pixelSize: hero.width > 1640 ? 54 : 45
        font.weight: Font.Bold
        color: "#FFFFFF"
        wrapMode: Text.WordWrap
        maximumLineCount: 2
        elide: Text.ElideRight
        renderType: Text.QtRendering
        style: Text.Raised
        styleColor: "#96000000"
    }
    Text {
        id: synopsis
        x: 34
        y: Math.max(248,hero.railTop - 142)
        width: Math.min(560,hero.width * 0.46)
        height: 63
        textFormat: Text.PlainText
        text: hero.editorialMetadata ? (hero.editorialMetadata.description || "Sin sinopsis disponible.") : novaHome.featuredReady
            ? (novaHome.featuredDescription || "Sin sinopsis disponible en el catálogo.")
            : novaHome.loading ? "Conectando al servicio y consultando tu contenido..."
            : novaHome.status
        color: "#DDDDE3"
        font.family: "Segoe UI"
        font.pixelSize: 16
        lineHeight: 1.2
        maximumLineCount: 3
        wrapMode: Text.WordWrap
        elide: Text.ElideRight
        renderType: Text.QtRendering
    }
    Row {
        x: 34
        y: Math.max(319,hero.railTop - 67)
        spacing: 13
        Rectangle {
            border.width: hero.selectedAction === 0 ? 3 : 0
            border.color: "#F4F4F5"
            width: 194
            height: 50
            radius: 4
            antialiasing: true
            color: novaHome.loading ? "#4A4850" :
                   playMouse.containsMouse ? "#FFFFFF" : "#F4F4F5"
            scale: playMouse.containsMouse && !hero.reduceMotion ? 1.035 : 1
            Behavior on scale {
                enabled: !hero.reduceMotion
                NumberAnimation { duration: 90; easing.type: Easing.OutCubic }
            }
            Text {
                anchors.centerIn: parent
                text: hero.editorialMetadata ? "ⓘ  Más información" : novaHome.featuredReady ? "▶︎  Reproducir" : "↻  Reintentar"
                color: "#17131D"
                font.family: "Segoe UI"
                font.pixelSize: 17
                font.weight: Font.Bold
            }
            MouseArea {
                id: playMouse
                anchors.fill: parent
                hoverEnabled: true
                enabled: !!hero.editorialMetadata || !novaHome.loading
                cursorShape: Qt.PointingHandCursor
                onClicked: hero.activate(0)
            }
        }
        Rectangle {
            visible: novaHome.featuredReady
            width: 144
            height: 50
            radius: 4
            antialiasing: true
            color: moreMouse.containsMouse ? "#34343A" : "#D918181D"
            border.width: hero.selectedAction === 1 ? 2 : 0
            border.color: "#F4F4F5"
            Behavior on color { ColorAnimation { duration: 170 } }
            Text {
                anchors.centerIn: parent
                text: "ⓘ  Más info"
                color: "#FFFFFF"
                font.family: "Segoe UI"
                font.pixelSize: 16
                font.weight: Font.DemiBold
            }
            MouseArea {
                id: moreMouse
                anchors.fill: parent
                hoverEnabled: true
                enabled: novaHome.featuredReady
                cursorShape: Qt.PointingHandCursor
                onClicked: novaHome.moreInfoFeatured()
            }
        }
    }
}
