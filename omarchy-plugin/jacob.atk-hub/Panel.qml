import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import qs.Ui as Ui
import "."

Panel {
  id: root
  moduleName: "jacob.atk-hub"
  ipcTarget: "jacob.atk-hub"

  // ---- device state (fed by the probe process) ----
  property string keyboardState: "unknown"   // connected | missing
  property string mouseState: "asleep"       // awake | asleep
  property string mouseFw: ""
  property string dongleFw: ""
  property string mouseBattery: ""
  property string keyboardFw: "V2.10"
  property bool updateAvailable: false
  property string lastProbe: ""
  property bool probeRunning: false
  property bool probePending: false

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  readonly property int deviceCount:
    (root.keyboardState === "connected" ? 1 : 0) + (root.mouseState === "awake" ? 1 : 0)

  function refresh() {
    if (probeProc.running) { probePending = true; return }
    probeRunning = true
    probeProc.running = true
  }

  function openHub() {
    if (root.bar) root.bar.run("xdg-open https://hub.atk.pro/")
  }

  function openHubFirmware() {
    if (root.bar) root.bar.run("xdg-open https://hub.atk.pro/?tab=firmware")
  }

  ShellIpc {
    target: "jacob.atk-hub"
    function open(): void { root.open() }
    function refresh(): void { root.refresh() }
  }

  Process {
    id: probeProc
    command: ["/home/jacob/.local/bin/atk-hub-probe"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          const s = JSON.parse(text.trim())
          root.keyboardState = s.keyboardState
          root.mouseState = s.mouseState
          root.mouseFw = s.mouseFw
          root.dongleFw = s.dongleFw
          root.mouseBattery = s.mouseBattery
          root.updateAvailable = s.updateAvailable
          const d = new Date()
          root.lastProbe = Qt.formatTime(d, "HH:mm:ss")
        } catch (e) { /* keep previous state */ }
        root.probeRunning = false
        if (root.probePending) { root.probePending = false; Qt.callLater(root.refresh) }
      }
    }
  }

  Timer {
    interval: 15000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refresh()
  }

  // ---- bar icon ----
  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    iconComponent: atkMarkComponent
    tooltipText: strings.t("tooltip")
    onPressed: function(b) {
      if (b === Qt.RightButton) root.openHub()
      else root.toggle()
    }
  }

  Component {
    id: atkMarkComponent
    AtkMark { active: root.updateAvailable }
  }

  // ---- panel content model, defined outside the panel so the panel's own
  // contentHeight can read it (id scoping inside content delegates is late) ----
  Item {
    id: panelContent
    visible: false
    width: 400
    Column { id: panelColumn; spacing: Style.space(14); width: 400 }
  }

  Component {
    id: contentComponent
    ScrollView {
      id: scrollArea
      anchors.fill: parent
      clip: true
      ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
      ScrollBar.vertical.policy: panelContent.implicitHeight > height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
  
      Column {
        width: scrollArea.availableWidth
        spacing: Style.space(14)
  
        // ---------- hero ----------
        PanelHero {
          width: parent.width
          title: strings.t("panel.title")
          meta: strings.tn("panel.devices", root.deviceCount)
                  + " · " + strings.t("panel.probeAge").arg(root.lastProbe)
          iconComponent: heroMarkComponent
        }
  
        Component {
          id: heroMarkComponent
          AtkMark { width: 40; height: 40 }
        }
  
        PanelSeparator {}
  
        // ---------- keyboard section ----------
        PanelSectionHeader { width: parent.width; text: strings.t("section.keyboard") }
  
        Row {
          width: parent.width
          spacing: Style.space(10)
  
          Text { textFormat: Text.PlainText; text: strings.t("kb.name"); color: Commons.Color.foreground; font.pixelSize: Style.font.body }
          Text { textFormat: Text.PlainText; text: strings.t("kb.conn"); color: Commons.Color.muted; font.pixelSize: Style.font.caption }
        }
  
        Row {
          width: parent.width
          spacing: Style.space(10)
          Text { textFormat: Text.PlainText; text: strings.t("row.firmware"); color: Commons.Color.muted; font.pixelSize: Style.font.caption }
          Item { width: 1; height: 1 }
          Text {
            textFormat: Text.PlainText
            text: root.keyboardFw + (root.updateAvailable ? " ⬆" : " ✓")
            color: root.updateAvailable ? Commons.Color.warning : Commons.Color.success
            font.pixelSize: Style.font.caption
          }
        }
  
        Row {
          width: parent.width
          spacing: Style.space(8)
          Button {
            text: strings.t("btn.firmwarePage")
            onClicked: root.openHubFirmware()
          }
          Button {
            text: strings.t("btn.reprobe")
            onClicked: root.refresh()
          }
        }
  
        PanelSeparator {}
  
        // ---------- mouse section ----------
        PanelSectionHeader { width: parent.width; text: strings.t("section.mouse") }
  
        // awake: full rows / asleep: single muted line
        Column {
          width: parent.width
          spacing: Style.space(10)
          visible: root.mouseState === "awake"
  
          Row {
            width: parent.width
            spacing: Style.space(10)
            Text { textFormat: Text.PlainText; text: strings.t("mouse.name"); color: Commons.Color.foreground; font.pixelSize: Style.font.body }
            Text { textFormat: Text.PlainText; text: strings.t("mouse.conn"); color: Commons.Color.muted; font.pixelSize: Style.font.caption }
          }
  
          Row {
            width: parent.width
            spacing: Style.space(10)
            Text { textFormat: Text.PlainText; text: strings.t("row.battery"); color: Commons.Color.muted; font.pixelSize: Style.font.caption }
            Item { width: 1; height: 1 }
            Text { textFormat: Text.PlainText; text: root.mouseBattery; color: Commons.Color.foreground; font.pixelSize: Style.font.caption }
          }
  
          Row {
            width: parent.width
            spacing: Style.space(10)
            Text { textFormat: Text.PlainText; text: strings.t("row.firmware"); color: Commons.Color.muted; font.pixelSize: Style.font.caption }
            Item { width: 1; height: 1 }
            Text {
              textFormat: Text.PlainText
              text: root.mouseFw + (root.updateAvailable ? " ⬆" : " ✓")
              color: root.updateAvailable ? Commons.Color.warning : Commons.Color.success
              font.pixelSize: Style.font.caption
            }
          }
  
          Row {
            width: parent.width
            spacing: Style.space(10)
            Text { textFormat: Text.PlainText; text: strings.t("row.dongle"); color: Commons.Color.muted; font.pixelSize: Style.font.caption }
            Item { width: 1; height: 1 }
            Text { textFormat: Text.PlainText; text: root.dongleFw; color: Commons.Color.success; font.pixelSize: Style.font.caption }
          }
        }
  
        Text {
          width: parent.width
          visible: root.mouseState !== "awake"
          textFormat: Text.PlainText
          text: strings.t("mouse.asleep")
          color: Commons.Color.muted
          font.pixelSize: Style.font.caption
        }
  
        Row {
          width: parent.width
          spacing: Style.space(8)
          visible: root.mouseState === "awake"
          Button {
            text: strings.t("btn.firmwarePage")
            onClicked: root.openHubFirmware()
          }
          Button {
            text: strings.t("btn.pair")
            onClicked: { /* pairing flow, later */ }
          }
        }
  
        PanelSeparator {}
  
        // ---------- updates section ----------
        PanelSectionHeader { width: parent.width; text: strings.t("section.updates") }
  
        Row {
          width: parent.width
          spacing: Style.space(10)
  
          Text {
            textFormat: Text.PlainText
            text: root.updateAvailable ? strings.t("updates.available") : strings.t("updates.uptodate")
            color: root.updateAvailable ? Commons.Color.warning : Commons.Color.success
            font.pixelSize: Style.font.body
          }
  
          Item { Layout.fillWidth: true; height: 1 }
  
          Button {
            text: root.updateAvailable ? strings.t("btn.updateNow") : strings.t("btn.openHub")
            onClicked: root.openHub()
          }
        }
      }
    }
  }

  // ---- panel ----
  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    contentWidth: panel.fittedContentWidth(Style.space(400))
    contentHeight: panel.fittedContentHeight(panelColumn.implicitHeight, Style.space(560))

    content: contentComponent

  }
}
