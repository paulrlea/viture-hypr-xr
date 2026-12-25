#!/usr/bin/env bash
# Fetch, patch and build everything under ~/.local/share/viture-xr. No sudo.
# usage: ./install.sh [step...]   steps: refract monado xrdriver xrdome chromium extension files
set -euo pipefail
repo=$(dirname "$(readlink -f "$0")")
vx=${VITURE_XR_HOME:-$HOME/.local/share/viture-xr}
bin=$HOME/.local/bin
config=${XDG_CONFIG_HOME:-$HOME/.config}

# tested versions
refract_url=https://github.com/parheliatech/refract      refract_rev=d21c35f
monado_url=https://gitlab.freedesktop.org/monado/monado.git monado_rev=70160224c8c3b773dae54bd9f0b02415143ca3bd
xrdome_url=https://github.com/SDNick484/xrdome           xrdome_rev=6f7740d8adbf39deb8c11c1ac3721445ed935e95
ext_url=https://github.com/phit/video2webxr              ext_rev=c3dc6af2783da07389eee9c6c8062676ec42404a
xrdriver_url=https://github.com/wheaney/XRLinuxDriver/releases/download/v2.12.2/xrDriver-x86_64.tar.gz
chromium_url=https://commondatastorage.googleapis.com/chromium-browser-snapshots/Linux_x64/1782218/chrome-linux.zip

say() { printf '\n== %s\n' "$*"; }
need() { for c; do command -v "$c" >/dev/null || { echo "missing command: $c (see README)" >&2; exit 1; }; done; }

# checkout URL REV DIR [PATCH]: an existing directory is left as it is
checkout() {
    [[ -e $3 ]] && { echo "$3 exists; delete it to reinstall"; return 0; }
    git clone -q "$1" "$3.part"
    git -C "$3.part" checkout -q "$2"
    [[ -z ${4:-} ]] || git -C "$3.part" apply --whitespace=nowarn "$4"
    mv "$3.part" "$3"
}

step_refract() {
    checkout $refract_url $refract_rev "$vx/refract" "$repo/patches/refract-hyprland.patch"
    "$vx/refract/install.sh"
}
step_monado() {
    need cmake ninja
    checkout $monado_url $monado_rev "$vx/monado" "$repo/patches/monado-viture.patch"
    cmake -S "$vx/monado" -B "$vx/monado/build" -G Ninja -DCMAKE_BUILD_TYPE=Release
    ninja -C "$vx/monado/build"
}
step_xrdriver() {
    need curl tar
    if [[ ! -e $vx/xrdriver ]]; then
        mkdir -p "$vx/xrdriver.part"
        curl -fL "$xrdriver_url" | tar -xz -C "$vx/xrdriver.part"
        # the release archive holds xr_driver/ and xr_driver_lib/
        mv "$vx/xrdriver.part" "$vx/xrdriver"
    fi
    [[ -x $vx/xrdriver/xr_driver/bin/xrDriver ]] || { echo "unexpected xrDriver layout" >&2; exit 1; }
    if [[ -e $config/xr_driver/config.ini ]]; then
        echo "keeping your $config/xr_driver/config.ini (it needs the lines in config/xr_driver.ini)"
    else
        install -Dm644 "$repo/config/xr_driver.ini" "$config/xr_driver/config.ini"
    fi
}
step_xrdome() {
    need meson
    checkout $xrdome_url $xrdome_rev "$vx/xrdome" "$repo/patches/xrdome-48-byte-packets.patch"
    [[ -e $vx/xrdome/build/build.ninja ]] || meson setup "$vx/xrdome/build" "$vx/xrdome"
    meson compile -C "$vx/xrdome/build"
}
step_chromium() {
    need curl unzip
    [[ -e $vx/chromium ]] && { echo "$vx/chromium exists"; return 0; }
    mkdir -p "$vx/chromium.part"
    curl -fL -o "$vx/chromium.part/chrome.zip" "$chromium_url"
    unzip -q "$vx/chromium.part/chrome.zip" -d "$vx/chromium.part"
    rm "$vx/chromium.part/chrome.zip"
    mv "$vx/chromium.part" "$vx/chromium"
}
step_extension() {
    need node npm
    checkout $ext_url $ext_rev "$vx/video2webxr-src"
    (cd "$vx/video2webxr-src" && npm ci --ignore-scripts --no-audit --no-fund && node scripts/build.mjs)
    rm -rf "$vx/video2webxr"
    cp -r "$vx/video2webxr-src/dist" "$vx/video2webxr"
}
step_files() {
    mkdir -p "$bin"
    install -m755 "$repo"/bin/* "$bin/"
    install -Dm644 "$repo/hypr/viture.lua" "$config/hypr/viture.lua"
    install -Dm644 "$repo/config/refract-autostart.service" "$config/systemd/user/refract-autostart.service"
    systemctl --user daemon-reload 2>/dev/null || true
}

need git
mkdir -p "$vx"
all=(refract monado xrdriver xrdome chromium extension files)
for s in "${@:-${all[@]}}"; do
    [[ " ${all[*]} " == *" $s "* ]] || { echo "unknown step: $s" >&2; exit 2; }
    say "$s"
    "step_$s"
done

say "done. Finish the steps under 'After installing' in README.md"
