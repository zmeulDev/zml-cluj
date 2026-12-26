import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons

// One notification as macOS draws it in Notification Center: a glass card with
// the app icon on the left, the title in bold with its age at the right, and
// the body below. Hovering shows a round × at the top-left corner.
Item {
  id: card

  property var row: ({})
  property string timeText: ""
  property bool closable: true
  // A collapsed stack's card: the × clears the whole group.
  property bool stacked: false

  signal activated()
  signal closeClicked()

  readonly property string app: String(row.app || "")
  readonly property var entry: app ? DesktopEntries.heuristicLookup(app) : null
  readonly property string iconSource: {
    if (entry && entry.icon) {
      var path = Quickshell.iconPath(entry.icon, true)
      if (path) return path
    }
    var own = String(row.appIcon || "")
    return own.charAt(0) === "/" ? "file://" + own : ""
  }
  readonly property string fallbackGlyph: String(row.glyph || "") || (app ? app.charAt(0).toUpperCase() : "•")
  readonly property string title: String(row.summary || "").trim() || app
  readonly property string body: String(row.body || "").trim()

  readonly property color glass: Qt.rgba(Commons.Color.popups.background.r, Commons.Color.popups.background.g,
                                         Commons.Color.popups.background.b, 0.72)
  readonly property color textColor: Commons.Color.popups.text

  implicitHeight: Math.max(icon.height, textColumn.implicitHeight) + 24
  height: implicitHeight

  Rectangle {
    id: surface
    anchors.fill: parent
    radius: 18
    color: card.glass
    border.width: 0.5
    border.color: Qt.rgba(0, 0, 0, 0.12)
  }

  HoverHandler { id: hover }

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: card.activated()
  }

  Item {
    id: icon
    x: 13
    y: 12
    width: 34
    height: 34

    Image {
      id: image
      anchors.fill: parent
      source: card.iconSource
      sourceSize.width: 68
      sourceSize.height: 68
      smooth: true
      mipmap: true
      visible: status === Image.Ready
    }

    Rectangle {
      anchors.fill: parent
      radius: 8
      visible: !image.visible
      color: Commons.Color.accent
      Text {
        anchors.centerIn: parent
        text: card.fallbackGlyph
        color: "white"
        font.family: Style.font.menuFamily
        font.pixelSize: 16
        font.weight: Font.Bold
      }
    }
  }

  Column {
    id: textColumn
    anchors.left: icon.right
    anchors.leftMargin: 10
    anchors.right: parent.right
    anchors.rightMargin: 13
    y: 11
    spacing: 1

    Item {
      width: parent.width
      height: titleText.implicitHeight

      Text {
        id: titleText
        anchors.left: parent.left
        anchors.right: timeLabel.left
        anchors.rightMargin: 8
        text: card.title
        color: card.textColor
        font.family: Style.font.menuFamily
        font.pixelSize: 13
        font.weight: Font.DemiBold
        elide: Text.ElideRight
        textFormat: Text.PlainText
      }

      Text {
        id: timeLabel
        anchors.right: parent.right
        anchors.baseline: titleText.baseline
        text: card.timeText
        color: Qt.rgba(card.textColor.r, card.textColor.g, card.textColor.b, 0.55)
        font.family: Style.font.menuFamily
        font.pixelSize: 12
      }
    }

    Text {
      width: parent.width
      visible: card.body !== ""
      text: card.body
      color: Qt.rgba(card.textColor.r, card.textColor.g, card.textColor.b, 0.85)
      font.family: Style.font.menuFamily
      font.pixelSize: 13
      lineHeight: 1.1
      wrapMode: Text.Wrap
      maximumLineCount: 4
      elide: Text.ElideRight
      textFormat: Text.PlainText
    }
  }

  // The × sits half outside the card's top-left corner, as on macOS.
  Rectangle {
    x: -7
    y: -7
    width: 20
    height: 20
    radius: 10
    visible: card.closable && (hover.hovered || closeHover.hovered)
    color: Qt.rgba(card.glass.r, card.glass.g, card.glass.b, 0.96)
    border.width: 0.5
    border.color: Qt.rgba(0, 0, 0, 0.2)

    Text {
      anchors.centerIn: parent
      text: "✕"
      color: Qt.rgba(card.textColor.r, card.textColor.g, card.textColor.b, 0.7)
      font.pixelSize: 10
    }

    HoverHandler { id: closeHover }

    MouseArea {
      anchors.fill: parent
      anchors.margins: -3
      onClicked: card.closeClicked()
    }
  }
}
