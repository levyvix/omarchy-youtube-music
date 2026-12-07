import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Panel {
  id: root
  moduleName: "levi.youtube-music"
  ipcTarget: "levi.youtube-music"
  // Grow to the right in the bar's right section; label sits after the icon.
  property string fixedEdge: "start"

  readonly property var players: Mpris.players ? Mpris.players.values : []
  property var player: null
  // Not readonly so tests can substitute plain { title } objects.
  property var toplevels: ToplevelManager.toplevels ? ToplevelManager.toplevels.values : []

  // True when an open window's title names both YouTube Music and the
  // candidate's current track. YouTube Music titles its page
  // "<track> | YouTube Music", and that title reaches the compositor both for
  // the Omarchy web app window and for a focused browser tab.
  function hasYoutubeMusicWindowFor(candidate) {
    var track = String(candidate && candidate.trackTitle || "").toLowerCase()
    if (track === "") return false
    for (var i = 0; i < toplevels.length; i++) {
      var title = String(toplevels[i] && toplevels[i].title || "").toLowerCase()
      if (title.indexOf("youtube music") !== -1 && title.indexOf(track) !== -1) return true
    }
    return false
  }

  function isBrowser(candidate) {
    var identity = String(candidate && candidate.identity || "").toLowerCase()
    return identity.indexOf("chrome") !== -1
      || identity.indexOf("chromium") !== -1
      || identity.indexOf("brave") !== -1
      || identity.indexOf("firefox") !== -1
      || identity.indexOf("mozilla zen") !== -1
  }

  function isYoutubeMusic(candidate) {
    if (!candidate) return false
    var metadata = candidate.metadata || {}
    var url = String(metadata["xesam:url"] || "").toLowerCase()
    var identity = String(candidate.identity || "").toLowerCase()
    if (identity.indexOf("youtube music") !== -1) return true
    if (url.indexOf("music.youtube.com") !== -1) return true
    // Chromium-family browsers publish no xesam:url, and YouTube Music leaves
    // xesam:album empty for podcast episodes, so the album check below misses
    // them. A window titled "<this track> | YouTube Music" settles it. Matching
    // the track title too keeps a different tab in the same browser process
    // (which shares this one MPRIS player) from being claimed.
    if (isBrowser(candidate) && hasYoutubeMusicWindowFor(candidate)) return true
    // Chrome identifies only as "Chrome" and publishes no xesam:url at all, so
    // neither check above can ever fire for it. Of the keys Chrome does
    // publish, xesam:album is the discriminator: YouTube Music populates it,
    // while a regular YouTube video publishes it as an empty string. This is
    // much narrower than matching any playing browser.
    return isBrowser(candidate) && String(metadata["xesam:album"] || "") !== ""
  }

  function selectPlayer() {
    for (var i = 0; i < players.length; i++) {
      var candidate = players[i]
      if (isYoutubeMusic(candidate) && candidate.isPlaying) {
        player = candidate
        return
      }
    }
    // Keep a paused player only while it STILL looks like YouTube Music.
    // A browser exposes one MPRIS player for the whole process, shared by every
    // tab, so a player retained purely because it is still connected silently
    // becomes whatever that browser plays next.
    if (player && players.indexOf(player) !== -1 && isYoutubeMusic(player)) return
    player = null
  }

  Component.onCompleted: selectPlayer()
  onPlayersChanged: selectPlayer()

  Instantiator {
    model: root.players
    onObjectAdded: root.selectPlayer()
    onObjectRemoved: root.selectPlayer()
    delegate: Connections {
      required property var modelData
      target: modelData
      function onIsPlayingChanged() { root.selectPlayer() }
      // The shared player's track can change from a YouTube Music song to a
      // video without isPlaying ever toggling, so re-evaluate on metadata too.
      function onTrackTitleChanged() { root.selectPlayer() }
      function onTrackAlbumChanged() { root.selectPlayer() }
    }
  }

  // The window title can update after the MPRIS metadata does, so
  // re-evaluate when windows open, close, or retitle.
  Instantiator {
    model: root.toplevels
    onObjectAdded: root.selectPlayer()
    onObjectRemoved: root.selectPlayer()
    delegate: Connections {
      required property var modelData
      target: modelData
      ignoreUnknownSignals: true
      function onTitleChanged() { root.selectPlayer() }
    }
  }

  readonly property bool playing: player && player.playbackState === MprisPlaybackState.Playing
  // Quickshell's MPRIS player exposes trackArtUrl. Keep artUrl as a fallback
  // for older implementations that used that property name.
  readonly property string artUrl: player ? (player.trackArtUrl || player.artUrl || "") : ""
  readonly property string artistName: player ? (player.trackArtist || "") : ""
  readonly property string trackTitle: player ? (player.trackTitle || "Untitled track") : ""
  readonly property string albumName: player ? (player.trackAlbum || "") : ""
  function truthySetting(name, fallback) {
    var value = setting(name, fallback)
    return value === true || value === "true" || value === 1
  }

  // Per-widget option in shell.json (omarchy bar set levi.youtube-music idleIconOnly true --json).
  readonly property bool idleIconOnly: truthySetting("idleIconOnly", false)

  // Brave/Chromium often keep an MPRIS session while music.youtube.com is open;
  // the home/library tab reports xesam:title "YouTube Music" even when nothing is playing.
  function isGenericHomeTitle(title) {
    var normalized = String(title || "").trim().toLowerCase()
    return normalized === "" || normalized === "youtube music"
  }

  readonly property bool compactBarLabel: idleIconOnly
    && (!player || isGenericHomeTitle(player.trackTitle || ""))

  readonly property real maxLabelWidth: Number(setting("maxLabelWidth", 180))

  readonly property string barLabelPlain: compactBarLabel
    ? ""
    : (player
      ? (trackTitle + (artistName ? " — " + artistName : ""))
      : "YouTube Music")
  readonly property real barLabelClipWidth: barLabelPlain === ""
    ? 0
    : Math.min(Style.spaceReal(maxLabelWidth), barLabelMetrics.width)

  readonly property color contentForeground: bar ? bar.foreground : Commons.Color.foreground
  readonly property color dimForeground: Qt.darker(contentForeground, 1.45)
  readonly property color subtleFill: Style.normalFillFor(contentForeground, Commons.Color.accent)
  readonly property color subtleBorder: Style.normalBorderFor(contentForeground, Commons.Color.accent)
  readonly property string contentFontFamily: bar ? bar.fontFamily : Style.font.family

  implicitWidth: barRow.implicitWidth
  implicitHeight: barIcon.implicitHeight
  clip: true

  Timer {
    interval: 1000
    running: root.playing
    repeat: true
    onTriggered: if (root.player) root.player.positionChanged()
  }

  TextMetrics {
    id: barLabelMetrics
    text: root.barLabelPlain
    font.family: root.contentFontFamily
    font.pixelSize: Style.font.caption
  }

  Row {
    id: barRow
    anchors.centerIn: parent
    spacing: root.barLabelPlain === "" ? 0 : Style.space(6)

    BarIconButton {
      id: barIcon
      bar: root.bar
      text: "󰝚"
      active: false
      useActiveColor: false
      foreground: root.barForeground
      tooltipText: root.player
        ? (root.trackTitle + (root.artistName ? " — " + root.artistName : ""))
        : "YouTube Music"
    }

    Item {
      visible: root.barLabelPlain !== ""
      width: root.barLabelClipWidth
      height: barIcon.height
      clip: true

      Text {
        id: barLabel
        textFormat: Text.PlainText
        width: parent.width
        anchors.verticalCenter: parent.verticalCenter
        text: root.barLabelPlain
        color: root.barForeground
        font.family: root.contentFontFamily
        font.pixelSize: Style.font.caption
        elide: Text.ElideRight
      }
    }
  }

  MouseArea {
    anchors.fill: barRow
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    cursorShape: Qt.PointingHandCursor
    onPressed: function(mouse) {
      if (mouse.button === Qt.MiddleButton && root.player) root.player.togglePlaying()
      else if (mouse.button === Qt.RightButton && root.player && root.player.canGoNext) root.player.next()
      else if (mouse.button === Qt.LeftButton) root.toggle()
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: barRow
    owner: root
    bar: root.bar
    open: root.opened
    centerOnBar: true
    focusTarget: keyCatcher
    contentWidth: panel.fittedContentWidth(Style.space(root.player ? 348 : 238))
    contentHeight: panel.fittedContentHeight(contentColumn.implicitHeight)

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent

      onMoveRequested: function(dx, dy) {
        if (dx > 0 && root.player && root.player.canGoNext) root.player.next()
        else if (dx < 0 && root.player && root.player.canGoPrevious) root.player.previous()
      }
      onActivateRequested: if (root.player) root.player.togglePlaying()
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }
      onTextKey: function(text) {
        if (text === " " && root.player) root.player.togglePlaying()
        else if (text === "n" && root.player && root.player.canGoNext) root.player.next()
        else if (text === "p" && root.player && root.player.canGoPrevious) root.player.previous()
      }

      Column {
        id: contentColumn
        width: parent.width
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Style.space(10)

        Row {
          visible: root.player !== null
          width: parent.width
          spacing: Style.space(12)

          Rectangle {
            id: cover
            width: Style.space(92)
            height: width
            radius: Style.cornerRadius
            color: root.subtleFill
            border.width: Math.max(1, Style.space(1))
            border.color: root.subtleBorder
            clip: true

            Text {
              anchors.centerIn: parent
              text: "󰝚"
              color: Commons.Color.accent
              opacity: 0.42
              font.family: root.contentFontFamily
              font.pixelSize: Style.font.displayLarge
            }

            Image {
              id: albumArt
              anchors.fill: parent
              visible: root.artUrl !== "" && status !== Image.Error
              source: root.artUrl
              sourceSize.width: Style.space(220)
              sourceSize.height: Style.space(220)
              fillMode: Image.PreserveAspectCrop
              asynchronous: true
              cache: true
            }
          }

          Column {
            width: parent.width - cover.width - parent.spacing
            anchors.verticalCenter: cover.verticalCenter
            spacing: Style.space(4)

            Text {
              width: parent.width
              text: root.trackTitle
              color: root.contentForeground
              font.family: root.contentFontFamily
              font.pixelSize: Style.font.subtitle
              font.bold: true
              wrapMode: Text.Wrap
              elide: Text.ElideRight
              maximumLineCount: 2
            }

            Text {
              width: parent.width
            text: root.artistName || "YouTube Music"
              color: root.contentForeground
              opacity: 0.82
              font.family: root.contentFontFamily
              font.pixelSize: Style.font.body
              elide: Text.ElideRight
              maximumLineCount: 1
            }

            Text {
              visible: root.albumName !== ""
              width: parent.width
              text: root.albumName
              color: root.dimForeground
              font.family: root.contentFontFamily
              font.pixelSize: Style.font.caption
              elide: Text.ElideRight
              maximumLineCount: 1
            }
          }
        }

        Row {
          visible: root.player === null
          width: parent.width
          height: Style.space(38)
          spacing: Style.space(10)

          Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "󰝚"
            color: root.dimForeground
            font.family: root.contentFontFamily
            font.pixelSize: Style.font.icon
          }

          Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "YouTube Music is idle"
            color: root.dimForeground
            font.family: root.contentFontFamily
            font.pixelSize: Style.font.body
          }
        }

        Column {
          visible: root.player !== null
          width: parent.width
          spacing: Style.space(2)

          PanelSlider {
            id: progressSlider
            width: parent.width
            bar: root.bar
            minimum: 0
            maximum: root.player ? Math.max(1, root.player.length) : 1
            value: root.player ? root.player.position : 0
            step: 5
            trackHeight: Math.max(3, Style.space(3))
            knobSize: Style.space(10)
            onReleased: function(nextPosition) {
              if (root.player && root.player.length > 0) root.player.position = nextPosition
            }
          }

          RowLayout {
            width: parent.width

            Text {
              text: root.player ? root.formatTime(progressSlider.dragging ? progressSlider.liveValue : root.player.position) : "0:00"
              color: root.dimForeground
              font.family: root.contentFontFamily
              font.pixelSize: Style.font.caption
            }

            Item { Layout.fillWidth: true }

            Text {
              text: root.player ? root.formatTime(root.player.length) : "0:00"
              color: root.dimForeground
              font.family: root.contentFontFamily
              font.pixelSize: Style.font.caption
            }
          }
        }

        Item {
          visible: root.player !== null
          width: parent.width
          height: Style.space(34)

          Row {
            anchors.centerIn: parent
            spacing: Style.space(14)

            PanelActionButton {
              anchors.verticalCenter: parent.verticalCenter
              iconText: "\uf048"
              tooltipText: "Previous track"
              foreground: root.contentForeground
              hoverColor: Commons.Color.accent
              fontFamily: root.contentFontFamily
              fontSize: Style.font.body
              size: Style.space(28)
              bordered: false
              enabled: root.player && root.player.canGoPrevious
              onClicked: if (root.player) root.player.previous()
            }

            PanelActionButton {
              anchors.verticalCenter: parent.verticalCenter
              iconText: root.playing ? "\uf04c" : "\uf04b"
              tooltipText: root.playing ? "Pause" : "Play"
              foreground: Commons.Color.accent
              hoverColor: Commons.Color.accent
              fontFamily: root.contentFontFamily
              fontSize: Style.font.iconLarge
              size: Style.space(34)
              bordered: false
              enabled: root.player && (root.player.canTogglePlaying || root.player.canPlay || root.player.canPause || root.player.canControl)
              onClicked: if (root.player) root.player.togglePlaying()
            }

            PanelActionButton {
              anchors.verticalCenter: parent.verticalCenter
              iconText: "\uf051"
              tooltipText: "Next track"
              foreground: root.contentForeground
              hoverColor: Commons.Color.accent
              fontFamily: root.contentFontFamily
              fontSize: Style.font.body
              size: Style.space(28)
              bordered: false
              enabled: root.player && root.player.canGoNext
              onClicked: if (root.player) root.player.next()
            }
          }
        }

        Text {
          width: parent.width
          text: "Space play/pause  •  n/p or ←/→ track  •  Esc close"
          color: root.dimForeground
          font.family: root.contentFontFamily
          font.pixelSize: Style.font.caption
          horizontalAlignment: Text.AlignHCenter
          wrapMode: Text.WordWrap
        }
      }
    }
  }

  function formatTime(seconds) {
    if (!seconds || seconds <= 0) return "0:00"
    var totalSeconds = Math.floor(seconds)
    var minutes = Math.floor(totalSeconds / 60)
    var remainingSeconds = totalSeconds % 60
    return minutes + ":" + (remainingSeconds < 10 ? "0" : "") + remainingSeconds
  }
}
