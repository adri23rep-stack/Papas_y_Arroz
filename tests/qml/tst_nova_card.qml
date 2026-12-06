import QtQuick
import QtTest
import "../../ui/novaqt" as Nova

Item {
    id: scene
    width: 800
    height: 480
    Nova.NovaCard {
        id: card
        x: 30; y: 30
        cinematicExpansion: true
        entry: ({title: "Fixture", description: "Offline test", metadataOnly: true})
    }
    SignalSpy { id: activation; target: card; signalName: "activated" }
    TestCase {
        name: "NovaCard"
        when: windowShown
        function init() {
            mouseMove(scene, 760, 450)
            card.focused = false
            card.channel = false
            card.cinematicExpansion = true
            card.entry = {title: "Fixture", description: "Offline test", metadataOnly: true}
            tryCompare(card, "expanded", false)
            tryCompare(card, "width", 232)
            activation.clear()
        }
        function test_expandAndCollapse() {
            card.focused = true
            wait(200)
            compare(card.expanded, false)
            tryCompare(card, "expanded", true, 2000)
            tryCompare(card, "width", 400, 800)
            card.focused = false
            tryCompare(card, "expanded", false)
            tryCompare(card, "width", 232, 800)
        }
        function test_cancelDwell() {
            card.focused = true
            wait(200)
            card.focused = false
            wait(1300)
            compare(card.expanded, false)
        }
        function test_singleClick() {
            mouseClick(card, 50, 50)
            compare(activation.count, 1)
        }
        function test_liveCardDoesNotExpand() {
            card.channel = true
            card.cinematicExpansion = false
            card.focused = true
            wait(1400)
            compare(card.expanded, false)
            compare(card.width, 246)
        }
    }
}
