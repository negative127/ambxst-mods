pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.config
import qs.modules.theme
import qs.modules.globals

Item {
    id: root

    property string username: ""
    property bool authenticating: false
    property string errorMessage: ""
    property int failLockSecondsLeft: 0
    property bool capsLockOn: false
    property bool passwordRevealed: false
    property bool showErrorBorder: false

    property Item backdrop: null
    property real surfaceOpacity: 0.45
    property bool keepLive: false
    property bool pillShape: false

    signal submitRequested(string password)
    signal escapePressed()
    signal clearErrorRequested()

    readonly property bool hasErrorState: root.showErrorBorder || root.failLockSecondsLeft > 0
    readonly property bool inputHasFocus: passwordInput.activeFocus
    readonly property string avatarSource: `file://${Quickshell.env("HOME")}/.face.icon?${GlobalStates.avatarCacheBuster}`
    readonly property real innerRadius: root.pillShape ? 25 : Math.max(4, authPill.radius - 10)

    width: 424
    implicitWidth: 424
    height: 70
    implicitHeight: 70

    function focusInput() {
        passwordInput.forceActiveFocus();
    }

    function feedTextAndFocus(keyText, key) {
        if (root.authenticating)
            return;
        if (key === Qt.Key_Escape) {
            if (passwordInput.text.length > 0) {
                passwordInput.text = "";
                root.passwordRevealed = false;
            } else {
                root.escapePressed();
            }
            passwordInput.forceActiveFocus();
            return;
        }
        if (key === Qt.Key_Return || key === Qt.Key_Enter) {
            passwordInput.forceActiveFocus();
            if (passwordInput.text.length > 0) {
                const pwd = passwordInput.text;
                passwordInput.text = "";
                root.passwordRevealed = false;
                root.submitRequested(pwd);
            }
            return;
        }
        if (key === Qt.Key_Backspace) {
            if (passwordInput.text.length > 0)
                passwordInput.text = passwordInput.text.slice(0, -1);
            passwordInput.forceActiveFocus();
            return;
        }
        if (keyText && keyText.length > 0 && keyText >= " " && keyText !== "\x7f")
            passwordInput.text += keyText;
        if (key === Qt.Key_CapsLock)
            capsDelayTimer.restart();
        passwordInput.forceActiveFocus();
    }

    function clearInput() {
        passwordInput.text = "";
        root.passwordRevealed = false;
    }

    function refreshCapsLock() {
        capsCheckProc.running = false;
        capsCheckProc.running = true;
    }

    function triggerFailureFeedback() {
        passwordInput.text = "";
        root.passwordRevealed = false;
        root.showErrorBorder = true;
        errorClearTimer.restart();
        if (Config.animDuration > 0) {
            wrongPasswordAnim.start();
        }
        Qt.callLater(() => passwordInput.forceActiveFocus());
    }

    onErrorMessageChanged: {
        if (errorMessage !== "") {
            errorClearTimer.restart();
        } else if (failLockSecondsLeft <= 0) {
            root.showErrorBorder = false;
        }
    }

    Timer {
        id: errorClearTimer
        interval: 4000
        repeat: false
        onTriggered: {
            if (root.failLockSecondsLeft <= 0) {
                root.showErrorBorder = false;
                root.clearErrorRequested();
            }
        }
    }

    Timer {
        id: capsDelayTimer
        interval: 35
        repeat: false
        onTriggered: root.refreshCapsLock()
    }

    Process {
        id: capsCheckProc
        command: ["sh", "-c", "grep -q '^1$' /sys/class/leds/*capslock*/brightness 2>/dev/null && echo 1 || echo 0"]
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                root.capsLockOn = (text.trim() === "1");
            }
        }
    }

    LockSurface {
        id: authPill
        anchors.fill: parent
        backdrop: root.backdrop
        surfaceOpacity: root.surfaceOpacity
        keepLive: root.keepLive || wrongPasswordAnim.running
        highlighted: passwordInput.activeFocus
        errorState: root.hasErrorState
        radius: root.pillShape ? Math.round(height / 2) : Styling.radius(4)

        property real shakeOffset: 0
        onShakeOffsetChanged: authPill.syncBackdropRect()
        transform: Translate {
            x: authPill.shakeOffset
        }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 12

            // Concentric bare 50x50 shell avatar (no thick opaque ring)
            ClippingRectangle {
                id: avatarClip
                Layout.preferredWidth: 50
                Layout.preferredHeight: 50
                Layout.alignment: Qt.AlignVCenter
                radius: root.innerRadius
                color: Qt.rgba(1, 1, 1, 0.08)
                contentUnderBorder: true
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.14)

                Image {
                    id: userAvatar
                    anchors.fill: parent
                    mipmap: true
                    fillMode: Image.PreserveAspectCrop
                    smooth: true
                    asynchronous: true
                    source: root.avatarSource
                    visible: status === Image.Ready
                }

                Text {
                    anchors.centerIn: parent
                    visible: userAvatar.status !== Image.Ready
                    text: Icons.user
                    font.family: Icons.font
                    font.pixelSize: 19
                    color: Colors.overBackground
                }
            }

            // Open frosted glass password input (matches Media card glass directly)
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 8

                TextField {
                    id: passwordInput
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    placeholderText: root.username !== "" ? root.username : "Password"
                    placeholderTextColor: root.hasErrorState
                        ? Qt.rgba(Colors.error.r, Colors.error.g, Colors.error.b, 0.78)
                        : Qt.rgba(Colors.overBackground.r, Colors.overBackground.g, Colors.overBackground.b, 0.62)
                    font.family: Config.theme.font
                    font.pixelSize: Styling.fontSize(2)
                    color: root.hasErrorState ? Colors.error : Colors.overBackground
                    selectionColor: Qt.rgba(Colors.primary.r, Colors.primary.g, Colors.primary.b, 0.45)
                    selectedTextColor: Colors.overBackground
                    background: null
                    padding: 0
                    echoMode: root.passwordRevealed ? TextInput.Normal : TextInput.Password
                    verticalAlignment: TextInput.AlignVCenter
                    enabled: !root.authenticating

                    onTextChanged: {
                        if (text.length > 0 && root.errorMessage !== "" && root.failLockSecondsLeft <= 0) {
                            root.showErrorBorder = false;
                            root.clearErrorRequested();
                        }
                    }

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_CapsLock) {
                            capsDelayTimer.restart();
                        } else if (event.key === Qt.Key_Escape) {
                            if (text.length > 0) {
                                text = "";
                                root.passwordRevealed = false;
                            } else {
                                root.escapePressed();
                            }
                            event.accepted = true;
                        }
                    }

                    Keys.onReleased: event => {
                        if (event.key === Qt.Key_CapsLock) {
                            capsDelayTimer.restart();
                        }
                    }

                    onAccepted: {
                        if (root.authenticating || passwordInput.text.length === 0)
                            return;
                        const pwd = passwordInput.text;
                        passwordInput.text = "";
                        root.passwordRevealed = false;
                        root.submitRequested(pwd);
                    }
                }

                // Translucent Caps Lock chip
                Rectangle {
                    visible: root.capsLockOn
                    radius: root.pillShape ? 11 : Math.max(4, root.innerRadius - 2)
                    color: Qt.rgba(Colors.primary.r, Colors.primary.g, Colors.primary.b, 0.22)
                    border.width: 1
                    border.color: Qt.rgba(Colors.primary.r, Colors.primary.g, Colors.primary.b, 0.52)
                    Layout.preferredWidth: capsRow.implicitWidth + 12
                    Layout.preferredHeight: 22
                    Layout.alignment: Qt.AlignVCenter

                    RowLayout {
                        id: capsRow
                        anchors.centerIn: parent
                        spacing: 3

                        Text {
                            text: Icons.shift
                            font.family: Icons.font
                            font.pixelSize: 11
                            color: Colors.overBackground
                        }

                        Text {
                            text: "CAPS"
                            font.family: Config.theme.monoFont
                            font.pixelSize: 10
                            font.bold: true
                            color: Colors.overBackground
                        }
                    }
                }

                // Password reveal toggle
                Item {
                    visible: passwordInput.text.length > 0 || root.passwordRevealed
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    Layout.alignment: Qt.AlignVCenter

                    HoverHandler { id: revealHover }

                    Rectangle {
                        anchors.fill: parent
                        radius: root.pillShape ? 14 : Math.max(4, root.innerRadius - 2)
                        color: Qt.rgba(1, 1, 1, 0.14)
                        opacity: revealHover.hovered ? 1 : 0

                        Behavior on opacity {
                            enabled: Config.animDuration > 0
                            NumberAnimation { duration: Config.animDuration / 3 }
                        }
                    }

                    Canvas {
                        anchors.centerIn: parent
                        width: 16
                        height: 16
                        antialiasing: true

                        property bool revealed: root.passwordRevealed
                        property color strokeColor: revealHover.hovered ? Styling.srItem("overprimary") : Colors.overBackground

                        onRevealedChanged: requestPaint()
                        onStrokeColorChanged: requestPaint()

                        onPaint: {
                            const ctx = getContext("2d");
                            ctx.reset();
                            ctx.strokeStyle = strokeColor;
                            ctx.fillStyle = strokeColor;
                            ctx.lineWidth = 1.6;
                            ctx.lineCap = "round";
                            ctx.lineJoin = "round";

                            const cx = width / 2;
                            const cy = height / 2;

                            ctx.beginPath();
                            ctx.moveTo(1.5, cy);
                            ctx.quadraticCurveTo(cx, 2.2, width - 1.5, cy);
                            ctx.quadraticCurveTo(cx, height - 2.2, 1.5, cy);
                            ctx.stroke();

                            ctx.beginPath();
                            ctx.arc(cx, cy, 2.1, 0, Math.PI * 2);
                            ctx.fill();

                            if (revealed) {
                                ctx.beginPath();
                                ctx.moveTo(2.5, height - 2.5);
                                ctx.lineTo(width - 2.5, 2.5);
                                ctx.stroke();
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.passwordRevealed = !root.passwordRevealed;
                            passwordInput.forceActiveFocus();
                        }
                    }
                }
            }

            // Concentric 50x50 Submit / Authenticating button
            Rectangle {
                id: submitBtn
                readonly property bool readyToSubmit: passwordInput.text.length > 0 && !root.authenticating
                Layout.preferredWidth: 50
                Layout.preferredHeight: 50
                Layout.alignment: Qt.AlignVCenter
                radius: root.innerRadius
                color: readyToSubmit
                    ? (submitHover.hovered ? Colors.primaryFixed : Colors.primary)
                    : Qt.rgba(1, 1, 1, 0.08)
                border.width: readyToSubmit ? 0 : 1
                border.color: Qt.rgba(1, 1, 1, 0.08)

                Behavior on color {
                    enabled: Config.animDuration > 0
                    ColorAnimation { duration: Config.animDuration / 3 }
                }

                HoverHandler { id: submitHover }

                Text {
                    anchors.centerIn: parent
                    text: root.authenticating ? Icons.circleNotch : Icons.arrowRight
                    font.family: Icons.font
                    font.pixelSize: 20
                    color: submitBtn.readyToSubmit
                        ? Colors.overPrimary
                        : (root.authenticating ? Styling.srItem("overprimary") : Qt.rgba(Colors.overBackground.r, Colors.overBackground.g, Colors.overBackground.b, 0.55))

                    RotationAnimation on rotation {
                        running: root.authenticating
                        from: 0
                        to: 360
                        duration: 900
                        loops: Animation.Infinite
                    }

                    onTextChanged: {
                        if (!root.authenticating)
                            rotation = 0;
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: submitBtn.readyToSubmit ? Qt.PointingHandCursor : Qt.ArrowCursor
                    enabled: submitBtn.readyToSubmit
                    onClicked: {
                        const pwd = passwordInput.text;
                        passwordInput.text = "";
                        root.passwordRevealed = false;
                        root.submitRequested(pwd);
                    }
                }
            }
        }

        SequentialAnimation {
            id: wrongPasswordAnim
            NumberAnimation { target: authPill; property: "shakeOffset"; to: 10; duration: 45; easing.type: Easing.InOutQuad }
            NumberAnimation { target: authPill; property: "shakeOffset"; to: -10; duration: 85; easing.type: Easing.InOutQuad }
            NumberAnimation { target: authPill; property: "shakeOffset"; to: 7; duration: 75; easing.type: Easing.InOutQuad }
            NumberAnimation { target: authPill; property: "shakeOffset"; to: -4; duration: 60; easing.type: Easing.InOutQuad }
            NumberAnimation { target: authPill; property: "shakeOffset"; to: 0; duration: 45; easing.type: Easing.InOutQuad }
        }
    }
}
