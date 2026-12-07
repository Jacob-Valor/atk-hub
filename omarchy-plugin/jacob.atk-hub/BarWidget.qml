import QtQuick
import Quickshell.Io
import qs.Commons as Commons
import qs.Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "jacob.atk-hub"

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  property string state: "hidden" // hidden | keyboard | mouse | both
  property string keyboardFw: ""
  property string mouseFw: ""
  property bool popupOpen: false

  function close() { popupOpen = false }

  function openHub() {
    if (root.bar) root.bar.run("xdg-open https://hub.atk.pro/")
  }

  // Probe the connected ATK devices (hidraw ACLs come from the
  // atk-hub-linux-style udev rule; without it this stays "not found").
  Process {
    id: probeProc
    command: ["atk-hub-probe"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          const s = JSON.parse(text.trim())
          root.state = s.state
          root.keyboardFw = s.keyboardFw
          root.mouseFw = s.mouseFw
        } catch (e) {
          root.state = "hidden"
        }
      }
    }
  }

  Timer {
    id: probeTimer
    interval: 15000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: if (!probeProc.running) probeProc.running = true
  }

  visible: root.state !== "hidden"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "\u{F030C}" // md-keyboard
    tooltipText: strings.t("tooltip")
    active: root.state === "keyboard"
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.LeftButton) { root.popupOpen = !root.popupOpen }
      else { root.openHub() }
    }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(260))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(6)

      Text {
        textFormat: Text.PlainText
        text: strings.t("title")
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.subtitle
        font.bold: true
      }
      Text {
        textFormat: Text.PlainText
        text: strings.t("keyboard") + (root.keyboardFw ? " " + root.keyboardFw : "")
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }
      Text {
        textFormat: Text.PlainText
        text: strings.t("mouse") + (root.mouseFw ? " " + root.mouseFw : "")
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }
      Text {
        textFormat: Text.PlainText
        text: strings.t("openHub")
        color: Commons.Color.accent
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }
    }
  }
}
