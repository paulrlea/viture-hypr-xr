-- viture-hypr-xr. Load it from your Hyprland Lua config with:
--   dofile(os.getenv("HOME") .. "/.config/hypr/viture.lua")
local home = os.getenv("HOME")
local refract = (os.getenv("VITURE_XR_HOME") or home .. "/.local/share/viture-xr") .. "/refract"

-- Etalon (the patched Refract): recenter the screens (the VR view while VR runs)
hl.bind("SUPER + CTRL + SPACE", hl.dsp.exec_cmd(refract .. "/tools/calibrate-lock.sh"), { description = "Etalon: recenter" })
hl.bind("SUPER + CTRL + minus", hl.dsp.exec_cmd(home .. "/.local/bin/viture-depth less"), { description = "VR depth: less" })
hl.bind("SUPER + CTRL + equal", hl.dsp.exec_cmd(home .. "/.local/bin/viture-depth more"), { description = "VR depth: more" })

-- Etalon's screens keep their size and place when this config is reloaded, as each new
-- wallpaper may do. Etalon writes the file while it runs; without it nothing happens.
do
    local rules = loadfile((os.getenv("XDG_RUNTIME_DIR") or "") .. "/refract-monitors.lua")
    if rules then rules() end
end

-- VR: composite on the NVIDIA GPU for ONE login, armed by ~/.local/bin/vr-gpu.
-- The flag holds the session that armed it, so a reload there leaves it alone.
do
    local flag = home .. "/.config/hypr/nvidia-once"
    local f = io.open(flag, "r")
    if f then
        local armed_in = f:read("*l")
        f:close()
        if armed_in ~= os.getenv("HYPRLAND_INSTANCE_SIGNATURE") then
            os.remove(flag) -- first, so that a failed start cannot repeat
            local nvidia, intel
            for i = 0, 3 do
                local v = io.open("/sys/class/drm/card" .. i .. "/device/vendor", "r")
                if v then
                    local id = v:read("*l")
                    v:close()
                    if id == "0x10de" then nvidia = "/dev/dri/card" .. i end
                    if id == "0x8086" or id == "0x1002" then intel = "/dev/dri/card" .. i end
                end
            end
            if nvidia and intel then
                hl.env("AQ_DRM_DEVICES", nvidia .. ":" .. intel)
            end
        end
    end
end

-- VR: start the browser after a login asked for from Etalon's menu
hl.on("hyprland.start", function()
    hl.exec_cmd(refract .. "/tools/vr-session.sh start")
end)

-- start Etalon when the glasses are plugged in
hl.on("hyprland.start", function()
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE XDG_CURRENT_DESKTOP AQ_DRM_DEVICES && systemctl --user restart refract-autostart")
end)
