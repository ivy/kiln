// kiln's login screen (docs/design-language.md): the wallpaper, the time, the
// owner's name and a password field. It names the account it logs in to, so it
// reads differently from the boot splash's "Unlock Disk".
import QtQuick 2.15
import SddmComponents 2.0

Rectangle {
  id: root
  width: 1280
  height: 800
  color: "#11111b"

  // Sizes are for a screen 800 units tall.
  readonly property real u: height / 800
  readonly property color text: "#cdd6f4"
  readonly property color muted: "#a6adc8"
  readonly property color accent: "#cba6f7"
  readonly property color critical: "#f38ba8"

  property string user: userModel.lastUser
  property string realName: ""
  property bool failed: false
  property int session: {
    for (var i = 0; i < sessionModel.rowCount(); i++) {
      var name = (sessionModel.data(sessionModel.index(i, 0), Qt.DisplayRole) || "").toString()
      if (name.indexOf("uwsm") !== -1)
        return i
    }
    return sessionModel.lastIndex
  }

  // The account's full name, from the user model.
  Repeater {
    model: userModel
    Item {
      Component.onCompleted: {
        if (model.name === root.user && model.realName)
          root.realName = model.realName
      }
    }
  }

  Connections {
    target: sddm
    function onLoginFailed() {
      root.failed = true
      password.text = ""
      password.forceActiveFocus()
    }
  }

  Image {
    anchors.fill: parent
    source: config.background
    fillMode: Image.PreserveAspectCrop
    asynchronous: false
  }

  // A veil, so text reads against any part of the art.
  Rectangle {
    anchors.fill: parent
    color: "#11111b"
    opacity: 0.35
  }

  Column {
    anchors.horizontalCenter: parent.horizontalCenter
    y: root.height * 0.2
    spacing: 6 * root.u

    Text {
      id: clock
      anchors.horizontalCenter: parent.horizontalCenter
      font.family: "Inter"
      font.weight: Font.Light
      font.pixelSize: 84 * root.u
      color: root.text
      text: Qt.formatTime(new Date(), "h:mm")
    }
    Text {
      id: date
      anchors.horizontalCenter: parent.horizontalCenter
      font.family: "Inter"
      font.pixelSize: 16 * root.u
      color: root.muted
      text: Qt.formatDate(new Date(), "dddd, MMMM d")
    }
  }

  Timer {
    interval: 1000
    running: true
    repeat: true
    onTriggered: {
      clock.text = Qt.formatTime(new Date(), "h:mm")
      date.text = Qt.formatDate(new Date(), "dddd, MMMM d")
    }
  }

  Column {
    anchors.horizontalCenter: parent.horizontalCenter
    y: root.height * 0.54
    spacing: 14 * root.u

    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      font.family: "Inter"
      font.pixelSize: 20 * root.u
      color: root.text
      text: root.realName || root.user
    }

    Rectangle {
      id: field
      width: 300 * root.u
      height: 44 * root.u
      radius: 12 * root.u
      color: Qt.rgba(0.067, 0.067, 0.106, 0.72)
      border.width: Math.max(1, 1.5 * root.u)
      border.color: root.failed ? root.critical : (password.activeFocus ? root.accent : "#585b70")

      Text {
        anchors.left: parent.left
        anchors.leftMargin: 16 * root.u
        anchors.verticalCenter: parent.verticalCenter
        font.family: "Inter"
        font.pixelSize: 14 * root.u
        color: "#7f849c"
        text: "Password"
        visible: password.text.length === 0
      }

      TextInput {
        id: password
        anchors.fill: parent
        anchors.leftMargin: 16 * root.u
        anchors.rightMargin: 16 * root.u
        verticalAlignment: TextInput.AlignVCenter
        echoMode: TextInput.Password
        passwordCharacter: "•"
        font.family: "Inter"
        font.pixelSize: 16 * root.u
        font.letterSpacing: 2 * root.u
        color: root.text
        selectionColor: root.accent
        clip: true
        focus: true
        onTextChanged: if (text.length > 0) root.failed = false
        Keys.onReturnPressed: sddm.login(root.user, password.text, root.session)
        Keys.onEnterPressed: sddm.login(root.user, password.text, root.session)
      }
    }

    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      font.family: "Inter"
      font.pixelSize: 13 * root.u
      color: root.critical
      text: "That password didn't work"
      opacity: root.failed ? 1 : 0
    }
  }

  Component.onCompleted: password.forceActiveFocus()
}
