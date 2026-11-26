# ddglass

A pitch-black notch for Hyprland, built with Quickshell, plus rounded liquid-glass windows through [HyprGlass](https://github.com/hyprnux/hyprglass).

- notch that widens on hover and opens on click: home, media, notifications
- Wi-Fi, Bluetooth and sound sheets, live activities (workspace, music, charger, recording)
- launcher, power menu and wallpaper picker that grow out of the notch
- lock screen with several styles and a Face ID style animation (visual only, it unlocks with your password), synced lyrics card
- settings app (`SUPER+O`) with live glass tuning and profiles
- screenshots, screen recording, night light, idle handling, drive automount
- optional voice assistant (`ddai`): hold a key and talk

## Install

```sh
git clone https://github.com/davidovicbtw/ddglass
cd ddglass
./install.sh
```

Then add the `dofile(...)` line the installer prints to your `hyprland.lua`. It does not edit your config.

For window glass, install HyprGlass with `hyprpm` (0.11.0 or newer). Without it the shell still runs.

## Usage

```sh
ddglass run --replace
ddglass list
ddglass settings
ddglass lockdemo "preview"     # preview the lock screen
```

Keys: `SUPER+Space` launcher, `SUPER+O` settings, `SUPER+G` wallpapers, `SUPER+K` power, `SUPER+L` lock, `SUPER+V` clipboard.

## Voice assistant (optional)

`ddai` uses the Gemini API, so audio and requests are sent to Google. Put your own key in `~/.config/ddai/env`:

```sh
GEMINI_API_KEY=your-key
```

It can control your computer, including running commands, when computer control is enabled in settings (`aiActions`, on by default). Read `bin/ddai` first, or turn it off with `ddglass set aiActions=false`. Bind it yourself, for example to right Ctrl calling `ddai press`.

## Requirements

Hyprland (Lua config), Quickshell, awww, hyprlock, Python + Pillow, kitty, NetworkManager, BlueZ, brightnessctl, wl-clipboard, cliphist, fd, grim, slurp, libnotify, PipeWire, Inter and Geist Mono fonts.

Optional: hyprpicker, hypridle, hyprsunset, gpu-screen-recorder, udisks2, ydotool, power-profiles-daemon.

## Status

Work in progress, tested on one Arch laptop. The installer has not been run on a clean system. Idle handling, night light, drive automount and multi-monitor support are untested.

## Credits

The Face ID glyph is a Canvas port of [sheepymeh/faceid-css](https://github.com/sheepymeh/faceid-css) (MIT). Synced lyrics come from [lrclib.net](https://lrclib.net). Everything else is MIT.

## License

MIT
