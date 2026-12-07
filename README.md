![YouTube Music popup](preview.png)

# Omarchy YouTube Music

A YouTube Music controller for the Omarchy Quickshell bar.

The plugin reads the browser's live MPRIS player. It shows the current track,
album art, artist, album, progress, and playback controls in a popup panel.

## Requirements

- Omarchy Quattro with Quickshell
- YouTube Music open in Brave, Google Chrome, Chromium, Firefox, or Zen
- A browser that exposes the current media tab through MPRIS

The plugin does not start a background service, use browser automation, or
store account data. It activates when MPRIS identifies YouTube Music, reports a
`music.youtube.com` URL, or -- for browsers that expose neither, such as Google
Chrome and Chromium -- when a browser player reports a non-empty
`xesam:album`, which YouTube Music sets and regular videos leave empty, or when
an open window is titled `<current track> | YouTube Music`. The window check
covers podcast episodes, which have no album, in the YouTube Music web app or a
focused browser tab.

## Install

```sh
omarchy plugin add https://github.com/levyvix/omarchy-youtube-music.git --enable
```

Place it in the bar if needed:

```sh
omarchy bar move levi.youtube-music --section left
```

## Bar options

Settings live on this widget's entry in `~/.config/omarchy/shell.json`.

| Option | Default | Description |
|--------|---------|-------------|
| `idleIconOnly` | `true` | Icon only when idle (no player, or MPRIS title is the generic `"YouTube Music"`). Set `false` to show the **YouTube Music** label when idle. A real track still shows title — artist on the bar when detected. |
| `maxLabelWidth` | `180` | Max bar label width (logical px); longer text is ellipsized. |

Widget id is always `levi.youtube-music` (from `manifest.json`), including when installed from a fork.

```sh
omarchy bar set levi.youtube-music idleIconOnly true --json
omarchy bar set levi.youtube-music idleIconOnly false --json
omarchy bar get levi.youtube-music idleIconOnly
```

Use `--json` for boolean values. Compare **while idle** (nothing playing); both settings show the track title when music is playing.

## Controls

- Left click the music icon to open or close the panel.
- Middle click toggles play/pause.
- Right click plays the next track.
- `Space` toggles play/pause.
- `n` or Right arrow plays the next track.
- `p` or Left arrow plays the previous track.
- Drag the progress bar to seek.
- `Escape` closes the panel.

The panel keeps the last detected browser player while it remains connected
*and* still reports YouTube Music, so pausing a track does not make the panel
appear idle, while switching that tab to a regular video clears it.

## Validate locally

```sh
omarchy plugin validate .
qmllint -I "$OMARCHY_PATH/shell" Panel.qml
```

## Remove

```sh
omarchy plugin remove levi.youtube-music
```

## License

MIT. See [LICENSE](LICENSE).
