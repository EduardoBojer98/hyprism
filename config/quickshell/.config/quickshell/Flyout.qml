import Quickshell
import QtQuick
import QtQuick.Layouts

// A bar item's own small panel: one Control Center section (or a few) in the panel frame, beside the item.
// It has its own PanelState, so folding a list or closing it never touches the Control Center.
// Like the calendar it opens with a headline (a big figure in the accent, a title, a line under it) and ends
// with a link to its Settings page; leave `title` or `page` empty for none.
//   Flyout { id: f; name: "volume"; big: "80%"; title: "Sound"; sub: "Speakers"; page: "sound"
//            ControlCenterSliders { host: f.host; parts: ["sound", "mic"] } }
Scope {
    id: flyout
    property string name                         // CursorPopup name: the bar item's `opens`
    property string fixed: ""                    // the one list always folded out ("wifi", "bt")
    property string big: ""                      // the headline's figure ("80%")
    property string title: ""
    property string sub: ""
    property string page: ""                     // Settings page of the link at the foot
    property string pageLabel: ""
    default property alias content: body.data
    readonly property PanelState host: PanelState { popup: popup; fixed: flyout.fixed }
    readonly property bool open: popup.open
    signal opened()
    signal closed()
    function toggle() { popup.toggle() }
    function hide() { popup.hide() }

    CursorPopup {
        id: popup
        name: flyout.name
        placement: "topRight"
        boxWidth: ControlCenter.customWidth
        boxHeight: frame.implicitHeight + ControlCenter.pad * 2
        onOpened: { flyout.host.reset(); flyout.opened() }
        onClosed: flyout.closed()

        Glass {
            anchors.fill: parent
            strong: true
            radius: Theme.radiusPanel
            ColumnLayout {
                id: frame
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: ControlCenter.pad }
                spacing: ControlCenter.gap

                // headline, body, foot arrive in turn as the panel opens, like the island's views
                PanelPart {
                    visible: flyout.title !== ""
                    shown: popup.open; order: 0
                    PanelHead { width: parent.width; big: flyout.big; title: flyout.title; sub: flyout.sub }
                }
                PanelPart {
                    shown: popup.open; order: 1
                    ColumnLayout {
                        id: body
                        width: parent.width
                        spacing: ControlCenter.gap
                    }
                }
                PanelPart {
                    visible: flyout.page !== ""
                    shown: popup.open; order: 2
                    PanelFoot {
                        width: parent.width
                        page: flyout.page
                        label: flyout.pageLabel || flyout.title + " settings"
                        onActivated: Flyouts.hideAll()
                    }
                }
            }
        }
    }
}
