import QtQuick

// One piece of an island view. It arrives in turn, `order` × Theme.islandStagger after the island starts to
// open (a fade and a short rise), and leaves at once and faster than it came. Reduced motion: the fade only.
// Timed by hand rather than with a Behavior: a Behavior read the bound delay before it had changed, so pieces
// left with their arrival delay and lingered over the next view.
Item {
    id: part
    property bool shown: false
    property int order: 0
    property real rise: 0

    opacity: 0
    visible: opacity > 0
    transform: Translate { y: part.rise }

    ParallelAnimation {
        id: arrive
        SequentialAnimation {
            PauseAnimation { duration: Theme.islandPartDelay + Math.min(part.order, 1) * Theme.islandStagger }
            ParallelAnimation {
                NumberAnimation { target: part; property: "opacity"; to: 1; duration: Theme.islandFadeIn; easing.type: Theme.easing }
                NumberAnimation { target: part; property: "rise"; to: 0; duration: Theme.islandFadeIn + Theme.islandStagger; easing.type: Easing.OutQuint }
            }
        }
    }
    NumberAnimation { id: leave; target: part; property: "opacity"; to: 0; duration: Theme.islandFadeOut }

    function settle() {
        arrive.stop(); leave.stop()
        if (!Theme.animate) { opacity = shown ? 1 : 0; rise = 0; return }
        if (shown) { rise = Theme.moves ? 8 : 0; arrive.start() }
        else leave.start()
    }
    onShownChanged: settle()
    Component.onCompleted: { opacity = shown ? 1 : 0 }
}
