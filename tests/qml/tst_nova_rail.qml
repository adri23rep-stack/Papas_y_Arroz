import QtQuick
import QtTest
import "../../ui/novaqt" as Nova

Item {
    width: 800
    height: 460
    Nova.NovaRail {
        id: rail
        width: 800
        sectionId: 3
        heading: "Descubrir"
        openingDelay: 150
        entries: ["A", "B", "C", "D", "E"].map(title => ({title, metadataOnly: true}))
    }
    TestCase {
        name: "NovaRail"
        when: windowShown
        function test_edgeExpansion() {
            const strip = findChild(rail, "novaRailList")
            verify(strip !== null)
            tryVerify(() => strip.itemAtIndex(1) !== null)
            const first = strip.itemAtIndex(0)
            const second = strip.itemAtIndex(1)
            compare(first.width, 210)
            compare(second.x - first.x - first.width, 7)
            rail.selected = 3
            tryVerify(() => strip.currentItem !== null && strip.currentItem.expanded)
            tryCompare(strip.currentItem, "width", 378)
            tryVerify(() => strip.currentItem.x + strip.currentItem.width <= strip.contentX + strip.width + 1)
            rail.selected = 0
            tryVerify(() => strip.currentItem !== null && strip.currentItem.index === 0)
            tryVerify(() => strip.currentItem.x >= strip.contentX)
        }
    }
}
