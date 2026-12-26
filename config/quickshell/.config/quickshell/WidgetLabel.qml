import QtQuick

// Text on a widget: body, title, caption (quiet, small), or figure (a large number).
Text {
    property string look: "body"
    color: look === "caption" ? Theme.subtext : Theme.text
    textFormat: Text.PlainText
    elide: Text.ElideRight
    font {
        family: look === "figure" ? Theme.displayFont : Theme.font
        pixelSize: ({ title: Theme.fontTitle, caption: Theme.fontCaption, figure: Theme.fontDisplay })[look] ?? Theme.fontSize
        weight: look === "title" ? Font.DemiBold : look === "figure" ? Theme.displayWeight : Font.Normal
        features: { "tnum": 1 }
    }
}
