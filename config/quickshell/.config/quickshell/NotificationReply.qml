import QtQuick

// A field for a typed answer (chat apps); Enter sends it.
TextField {
    required property var of
    visible: of.canReply
    placeholder: of.notification?.inlineReplyPlaceholder || "Write a reply"
    onTextChanged: of.replying = text !== ""
    onAccepted: if (text.trim() !== "") { of.notification.sendInlineReply(text); text = "" }
}
