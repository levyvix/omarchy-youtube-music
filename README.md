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
omarchy plugin add https://github.com/jaypyles/omarchy-youtube-music.git --enable
```

Fork of [levyvix/omarchy-youtube-music](https://github.com/levyvix/omarchy-youtube-music).

### Develop

Edit in a clone of this repo, then refresh the running plugin:

```sh
git -C ~/github/omarchy-youtube-music commit -am '…' && git push
git -C ~/.config/omarchy/plugins/levi.youtube-music pull
omarchy-shell shell reloadPlugins
```

Or clone once and work only under `~/github/omarchy-youtube-music`, then `omarchy plugin update levi.youtube-music --yes` after each push.

Place it in the bar if needed:

```sh
omarchy bar move levi.youtube-music --section left
```

The bar shows a single music icon (fixed width). Track title and artist appear in the tooltip and popup panel, not on the bar.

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
