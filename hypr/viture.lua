-- viture-hypr-xr. Load it from your Hyprland Lua config with:
--   dofile(os.getenv("HOME") .. "/.config/hypr/viture.lua")
local home = os.getenv("HOME")
local refract = (os.getenv("VITURE_XR_HOME") or home .. "/.local/share/viture-xr") .. "/refract"

-- Refract: look at the laptop, press to set the centre of the laptop lock
hl.bind("SUPER + CTRL + SPACE", hl.dsp.exec_cmd(refract .. "/tools/calibrate-lock.sh"), { description = "Refract: calibrate laptop lock (look at the laptop)" })
hl.bind("SUPER + CTRL + minus", hl.dsp.exec_cmd(home .. "/.local/bin/viture-depth less"), { description = "VR depth: less" })
hl.bind("SUPER + CTRL + equal", hl.dsp.exec_cmd(home .. "/.local/bin/viture-depth more"), { description = "VR depth: more" })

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

-- VR: start the browser after a login asked for from Refract's menu
hl.on("hyprland.start", function()
    hl.exec_cmd(refract .. "/tools/vr-session.sh start")
end)

-- start Refract when the glasses are plugged in
hl.on("hyprland.start", function()
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE XDG_CURRENT_DESKTOP AQ_DRM_DEVICES && systemctl --user restart refract-autostart")
end)
