import QtQuick

// A button for something that can't be undone: the first press asks ("Delete 2 GB?"), the second does it; it forgets
// the first after a few seconds.
PillButton {
    id: button
    property string label: "Clear"
    property string ask: "Clear for good?"
    signal confirmed()
    text: wait.running ? ask : label
    primary: wait.running
    onClicked: { if (wait.running) { wait.stop(); confirmed() } else wait.restart() }
    Timer { id: wait; interval: 5000 }
}
