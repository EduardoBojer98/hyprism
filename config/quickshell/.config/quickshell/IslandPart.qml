import QtQuick

// One piece of an island view. It arrives in turn, `order` × Theme.islandStagger after the island starts to
// open (a fade and a short rise), and leaves at once and faster than it came. Reduced motion: the fade only.
Item {
    id: part
    property bool shown: false
    property int order: 0
    readonly property int delay: shown ? 70 + order * Theme.islandStagger : 0
    readonly property int duration: shown ? Theme.islandFadeIn : Theme.islandFadeOut

    opacity: shown ? 1 : 0
    visible: opacity > 0
    property real rise: shown || !Theme.moves ? 0 : 8
    transform: Translate { y: part.rise }

    Behavior on opacity {
        enabled: Theme.animate
        SequentialAnimation {
            PauseAnimation { duration: part.delay }
            NumberAnimation { duration: part.duration; easing.type: Easing.OutCubic }
        }
    }
    Behavior on rise {
        enabled: Theme.animate
        SequentialAnimation {
            PauseAnimation { duration: part.delay }
            NumberAnimation { duration: part.duration + 60; easing.type: Easing.OutQuint }
        }
    }
}
