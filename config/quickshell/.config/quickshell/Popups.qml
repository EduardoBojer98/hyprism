pragma Singleton
import QtQuick

// The one open menu, dropdown or panel: opening another asks this one to dismiss() first. Each opener calls
// claim(self) when it opens and release(self) when it closes, and provides dismiss(). The island listens to claimed().
QtObject {
    property var current: null
    signal claimed(var o)
    function claim(o) {
        if (current && current !== o) current.dismiss()
        current = o
        claimed(o)
    }
    function release(o) { if (current === o) current = null }
}
