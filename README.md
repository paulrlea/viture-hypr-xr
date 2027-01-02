# viture-hypr-xr

VITURE XR glasses on Hyprland: virtual desktop screens, WebXR in the browser,
YouTube VR and local VR video.

The virtual screens are **Etalon**, a modified version of
[Refract](https://github.com/parheliatech/refract) by Parhelia Technology. Inside
it is still called `refract`: the folder, the settings in `~/.config/refract`,
the service and the monitors. The commands are `etalon` and `etalon-ctl`.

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
infrared camera is optional: without one, Etalon finds the laptop by its bright
screen, which is less reliable.

**Not tested:** other VITURE models, AMD graphics and other distributions. Other
brands will not work as is: the 3D switching uses VITURE's SDK, and the Monado
driver has the Luma Pro's field of view built in.

## What it sets up

| Part | Source | What this repo adds |
|---|---|---|
| Virtual screens | [Refract](https://github.com/parheliatech/refract) | the patch that makes it **Etalon**: Hyprland support, laptop-camera screen lock, drift removal, small screens above and below, nods, focus by gaze, cinema mode, notifications in view, VR menu entry |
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
3. Screen sharing without a picker, and Hyprland told about the screens: `~/.local/share/viture-xr/refract/tools/hypr-setup.sh`
4. Make sure `~/.local/bin` is on your `PATH`, then log out and back in.

## Use

- **Virtual screens:** plug in the glasses; Etalon starts by itself.
- **WebXR:** `monado-viture`, then in another terminal `chromium-xr URL`.
  Ctrl+C in the first stops VR and brings Etalon back.
- **YouTube VR:** same, then click the cardboard icon in the video player.
- **Video files:** `xrdome-luma FILE` (Shift+R recenters).
- **From Etalon's menu:** Global Settings, "VR browser", twice. It logs out,
  and your next login starts VR on the NVIDIA GPU.

Keys: Super+Ctrl+Space recenter, Super+Ctrl+minus / equals less / more depth.

## Small screens above and below

Desk's settings, "Lower screens" and "Upper screens": a second, shorter monitor
under and over each side screen, a little nearer and tipped towards you, for
messages and system monitors. Only on Hyprland.

**Nod to reach them.** While facing a side screen, one quick nod down moves the
view a row down, a nod up moves it a row up, and it stays there with your head
level. Three nods still open the menu. "Nod size" sets how big a nod must be.
"Change rows by: looking" holds a row only while you look down or up instead.

- `examples/refract-lower-apps` opens programs on them. Copy it to
  `~/.local/bin`, edit the list, and set
  `"lower_command": "~/.local/bin/refract-lower-apps"` under `"desk"` in
  `~/.config/refract/config.json` while Etalon is closed.
- `examples/waybar-lower.jsonc` and `.css` give them a slim Waybar on the side.

## Looking at a screen

"Draw in the screen I look at" dims the others and moves them back a little.
"Keyboard + mouse follow gaze" gives it the focus, as the keys for its workspace
would: after 0.4 seconds ("Follow gaze after"), and not while the mouse is
moving. Both are in Desk's settings and off at first.

## Cinema mode

One big flat screen for films, fixed to your view instead of the room. Look at
the screen with the film and choose "Cinema mode: this screen" in the menu, or
run `etalon-ctl cinema`; the same again leaves it. Nods and gaze do nothing
meanwhile, and the laptop lock's camera and infrared light are off. The picture
sits at the same distance as the other screens; if you see double, change "Cinema
distance", and if its edges look cut off, make "Cinema size" smaller.

## New wallpapers and other reloads

Hyprland forgets monitors made by a program when it reloads its config, which
matugen makes it do for every wallpaper. Etalon keeps them in
`$XDG_RUNTIME_DIR/refract-monitors.lua`, and `hypr/viture.lua` loads that, so a
reload leaves the screens alone. (`tools/hypr-setup.sh` adds the same to
`custom.lua`, which the ML4W dotfiles load.)

## Notifications

Desktop notifications also appear in the upper right corner of the view,
whatever you look at. SwayNC's own popups go to the laptop's panel meanwhile,
and its do not disturb is respected. Emoji are left out. Turn it off in Global
Settings, "Notifications in view".

## Laptop lock

Etalon keeps its screens centred on the laptop, which it finds with the glasses
camera. If the laptop has a Windows Hello infrared camera, its emitter is
blinked as a beacon, so windows and other screens are not mistaken for it. This
was tuned on one ThinkPad; other laptops may need `UNIT` in
`refract/core/beacon.py` and the `BEACON_` values in `tools/laptop-lock.py`
changed. Without a beacon it looks for a bright, screen-shaped area.

Keep the webcam shutter open: with it closed, the ThinkPad's camera puts the
emitter out after about 3 seconds, and Etalon can only relight it in turns.

The webcam light stays on while the beacon runs. The beacon stops while another
program uses the webcam. To turn it off, set `"laptop_beacon": false` under
`"global"` in Etalon's `config.json`.

## Drift

On the Luma Pro here the view turned by itself, 0.65 to 0.8 degrees a second on
most days and 2.4 on a bad one. Etalon learns that rate while your head is at
rest and from sightings of the beacon, and subtracts it: on the bad day, 2.2
degrees a second became 0.02 with the head still. Turn it off in Global
Settings, "Remove drift". The Diagnostics page shows the rate.

[How the beacon and the drift correction work](docs/tracking.md)

## Colours

If matugen writes `~/.config/ml4w/colors/colors.json` (as the ML4W dotfiles
do), Etalon's menu takes its colours from there and follows the wallpaper.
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
