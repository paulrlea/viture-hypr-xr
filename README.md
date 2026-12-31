# viture-hypr-xr

VITURE XR glasses on Hyprland: virtual desktop screens, WebXR in the browser,
YouTube VR and local VR video.

## Hardware used

Everything here was built and tested on this one setup:

| Part | Model | Used for |
|---|---|---|
| Glasses | VITURE Luma Pro (USB `35ca:1121`), 1920x1080 per eye at 60 Hz in side-by-side mode | display, head tracking (gyroscope and accelerometer) |
| Glasses camera | built in, a Sonix USB camera (`0c45:636b`), used at 640x360, 30 fps | finding the laptop |
| Laptop | Lenovo ThinkPad X1 Extreme Gen 3, Core i7-10850H, 32 GB RAM, 3840x2160 screen | everything runs here |
| Laptop camera | Windows Hello webcam with infrared camera and emitter (Azurewave, `13d3:5405`) | the emitter is the [beacon](docs/tracking.md) |
| Graphics | NVIDIA GTX 1650 Ti Mobile, driver 620.85.02 | drives the glasses, over USB-C |
| | Intel UHD Graphics | drives the laptop screen |

Software: Fedora 45, kernel 7.3.10, Hyprland 0.57.2 with the Lua config.

**What you need:** the glasses, and a USB-C port that carries DisplayPort. The
infrared camera is optional: without one, Refract finds the laptop by its bright
screen, which is less reliable.

**Not tested:** other VITURE models, AMD graphics and other distributions. Other
brands will not work as is: the 3D switching uses VITURE's SDK, and the Monado
driver has the Luma Pro's field of view built in.

## What it sets up

| Part | Source | What this repo adds |
|---|---|---|
| Virtual screens | [Refract](https://github.com/parheliatech/refract) | Hyprland support, laptop-camera screen lock, drift removal, lower screens, notifications in view, VR menu entry |
| OpenXR headset | [Monado](https://monado.freedesktop.org) | a driver for the glasses |
| Head tracking | [XRLinuxDriver](https://github.com/wheaney/XRLinuxDriver) | config |
| Browser | official Chromium snapshot (pinned) | launcher and NVIDIA workarounds |
| YouTube VR | [video2webxr](https://github.com/phit/video2webxr) | built from source |
| Video files | [xrdome](https://github.com/SDNick484/xrdome) | accepts the tracker's packets |

Nothing third-party is stored here: `install.sh` downloads it.

## Install

Build tools and libraries (Fedora; this list has not been tried on a clean system):

    sudo dnf builddep monado
    sudo dnf install git curl unzip cmake ninja-build meson nodejs npm openxr-devel \
        mpv-devel sdl2-compat-devel libepoxy-devel libcmocka-devel libglvnd-devel \
        python3-gobject gtk4 gstreamer1-plugins-good pipewire-gstreamer libnotify kitty

    ./install.sh

Using the VITURE SDK, which Refract's installer downloads, means accepting
[VITURE's licence](https://www.viture.com/viture-sdk-license-agreement).

## After installing

1. USB access: `sudo ~/.local/share/viture-xr/refract/tools/install-udev-rule.sh`
2. Add to your `hyprland.lua`:
   `dofile(os.getenv("HOME") .. "/.config/hypr/viture.lua")`
3. Screen sharing without a picker: `~/.local/share/viture-xr/refract/tools/hypr-setup.sh`
4. Make sure `~/.local/bin` is on your `PATH`, then log out and back in.

## Use

- **Virtual screens:** plug in the glasses; Refract starts by itself.
- **WebXR:** `monado-viture`, then in another terminal `chromium-xr URL`.
  Ctrl+C in the first stops VR and brings Refract back.
- **YouTube VR:** same, then click the cardboard icon in the video player.
- **Video files:** `xrdome-luma FILE` (Shift+R recenters).
- **From Refract's menu:** Global Settings, "VR browser", twice. It logs out,
  and your next login starts VR on the NVIDIA GPU.

Keys: Super+Ctrl+Space recenter, Super+Ctrl+minus / equals less / more depth.

## Lower screens

Desk's settings, "Lower screens": a second, shorter monitor under each side
screen, a little nearer and leaning back, for messages and system monitors.
Look down about 9 degrees while facing a side and the view glides to it; look
up and it glides back. The angle, height, lean and distance are in the same
menu. Only on Hyprland.

- `examples/refract-lower-apps` opens programs on them. Copy it to
  `~/.local/bin`, edit the list, and set
  `"lower_command": "~/.local/bin/refract-lower-apps"` under `"desk"` in
  `~/.config/refract/config.json` while Refract is closed.
- `examples/waybar-lower.jsonc` and `.css` give them a slim Waybar on the side.

## Looking at a screen

"Draw in the screen I look at" dims the others and moves them back a little.
"Keyboard follows my gaze" also gives it the keyboard. Both are in Desk's
settings and off at first.

## Notifications

Desktop notifications also appear in the upper right corner of the view,
whatever you look at. SwayNC's own popups go to the laptop's panel meanwhile,
and its do not disturb is respected. Emoji are left out. Turn it off in Global
Settings, "Notifications in view".

## Laptop lock

Refract keeps its screens centred on the laptop, which it finds with the glasses
camera. If the laptop has a Windows Hello infrared camera, its emitter is
blinked as a beacon, so windows and other screens are not mistaken for it. This
was tuned on one ThinkPad; other laptops may need `UNIT` in
`refract/core/beacon.py` and the `BEACON_` values in `tools/laptop-lock.py`
changed. Without a beacon it looks for a bright, screen-shaped area.

Keep the webcam shutter open: with it closed, the ThinkPad's camera puts the
emitter out after about 3 seconds, and Refract can only relight it in turns.

The webcam light stays on while the beacon runs. The beacon stops while another
program uses the webcam. To turn it off, set `"laptop_beacon": false` under
`"global"` in Refract's `config.json`.

## Yaw drift

On the Luma Pro here the view turned by itself, 0.65 to 0.8 degrees a second.
Refract learns that rate while your head is at rest and from sightings of the
beacon, and subtracts it. Over 130 seconds, 100 degrees of drift became 5. Turn
it off in Global Settings, "Remove yaw drift". The Diagnostics page shows the
rate.

[How the beacon and the drift correction work](docs/tracking.md)

## Colours

If matugen writes `~/.config/ml4w/colors/colors.json` (as the ML4W dotfiles
do), Refract's menu takes its colours from there and follows the wallpaper.
`REFRACT_PALETTE` names another file. Otherwise it keeps its own colours.

## NVIDIA laptops

On Intel graphics VR ran at about 20-25 fps here. For 60 fps the desktop itself
has to run on the NVIDIA GPU: `vr-gpu on`, log out and in, then add `--nvidia`
to both commands. It lasts for one login.

`chromium-xr --nvidia` preloads an NVIDIA library that Chromium's XR sandbox
would otherwise refuse to open. The sandbox stays on. A driver or browser
update may break this; `chromium-xr-trace` (needs `strace`) records what fails.

## Notes

- The pinned Chromium does not update itself. Use it for VR only, not daily
  browsing.
- Uninstall: delete `~/.local/share/viture-xr`, the scripts from `bin/` in
  `~/.local/bin`, `~/.config/hypr/viture.lua` and its `dofile` line, and
  `refract-autostart.service` in `~/.config/systemd/user`.

## Licences

This repository is MIT. The patches follow the project they modify (Refract:
MIT, (c) Parhelia Technology; Monado: BSL-1.0; xrdome: GPL-2.0).
Downloaded software keeps its own licence.
