import QtQuick
import Quickshell.Hyprland

Rectangle {
  color: Style.componentBackground
  radius: Style.componentRadius
  clip: true
  implicitWidth: title.implicitWidth + Style.componentHorizontalPadding
  implicitHeight: title.implicitHeight + Style.componentVerticalPadding
  visible: title.text.length > 0

  Text {
    id: title
    text: Hyprland.activeToplevel ? Hyprland.activeToplevel.title : ""
    color: "white"
    font.family: Style.fontFamily
    font.pixelSize: Style.fontSize
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
    width: Math.max(0, parent.width - Style.componentHorizontalPadding)
    anchors {
      left: parent.left
      verticalCenter: parent.verticalCenter
      leftMargin: Style.componentHorizontalPadding / 2
    }
  }
}
