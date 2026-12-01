import QtQuick
import qs.core
import qs.services
import qs.widgets

Item {
    id: root

    property real size: 18
    property real lift: 0
    property real travel: 26

    width: size
    height: size

    function emit() {
        flight.restart();
    }

    Glyph {
        id: bolt

        x: (root.width - width) / 2
        y: (root.height - height) / 2 - root.lift
        text: "\udb85\udc0b"
        color: Theme.charge
        font.pixelSize: root.size
        opacity: 0
        scale: 0.5
    }

    SequentialAnimation {
        id: flight

        ParallelAnimation {
            NumberAnimation {
                target: bolt
                property: "opacity"
                from: 0
                to: 1
                duration: Tokens.durationQuick
            }

            NumberAnimation {
                target: bolt
                property: "scale"
                from: 0.5
                to: 1.15
                duration: Tokens.durationQuick
                easing.type: Easing.OutBack
            }
        }

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "lift"
                from: 0
                to: root.travel
                duration: Tokens.durationSlow
                easing.type: Easing.OutCubic
            }

            NumberAnimation {
                target: bolt
                property: "opacity"
                from: 1
                to: 0
                duration: Tokens.durationSlow
                easing.type: Easing.InQuad
            }

            NumberAnimation {
                target: bolt
                property: "scale"
                from: 1.15
                to: 0.9
                duration: Tokens.durationSlow
            }
        }
    }
}
