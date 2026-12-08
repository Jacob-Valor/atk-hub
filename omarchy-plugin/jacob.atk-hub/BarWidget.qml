import QtQuick
import Quickshell.Io
import qs.Commons as Commons
import qs.Commons
import qs.Ui
import "."

BarWidget {
  id: root
  moduleName: "jacob.atk-hub"

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  Component {
    id: atkMarkComponent
    AtkMark { active: root.updateAvailable }
  }

  // Device state fed by the probe; the Panel instance below keeps the same
  // properties and drives the probe itself (it runs whether or not the panel
  // is open, so the bar icon lights up for updates too).
  property string keyboardState: "missing"
  property string mouseState: "asleep"
  property string keyboardFw: ""
  property string mouseFw: ""
  property bool updateAvailable: false

  readonly property int deviceCount:
    (keyboardState === "connected" ? 1 : 0) + (mouseState === "awake" ? 1 : 0)

  visible: deviceCount > 0
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    iconComponent: atkMarkComponent
    tooltipText: strings.t("tooltip")
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) root.openHub()
      else root.toggle()
    }
  }

  Panel {
    id: atkPanel
  }
}
