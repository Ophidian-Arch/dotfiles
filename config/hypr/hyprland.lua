-- This is an example Hyprland Lua config file.
-- Refer to the wiki for more information.
-- https://wiki.hypr.land/configuring/

-- Please note not all available settings / options are set here.
-- For a full list, see the wiki

-- You can (and should!!) split this configuration into multiple files
-- Create your files separately and then require them like this:
-- require("myColors")


------------------
---- MONITORS ----
------------------

-- See https://wiki.hypr.land/configuring/core/monitors/
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
})


---------------------
---- MY PROGRAMS ----
---------------------

-- Set programs that you use
local terminal    = "kitty"
local fileManager = "thunar"
local menu        = "fuzzel"
local browser     = "firefox"


-------------------
---- AUTOSTART ----
-------------------

-- See https://wiki.hypr.land/configuring/core/autostart/

-- Autostart necessary processes (like notifications daemons, status bars, etc.)
-- Or execute your favorite apps at launch like this:
--
-- hl.on("hyprland.start", function () 
--   hl.exec_cmd(terminal)
--   hl.exec_cmd("nm-applet")
--   hl.exec_cmd("waybar & hyprpaper & firefox")
-- end)
hl.on("hyprland.start", function ()
  hl.exec_cmd("hyprpaper")
  hl.exec_cmd("~/.config/hypr/scripts/easyeffects-start")
  hl.exec_cmd("FCITX_NO_PREEDIT_APPS=^sublime_text$ fcitx5 -d")
  hl.exec_cmd("sh -c 'sleep 1; wl-paste --type text --watch cliphist -max-items 200 store'")
  hl.exec_cmd("sh -c 'sleep 1; wl-paste --type image --watch cliphist -max-items 200 store'")
  hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP=Hyprland && systemctl --user start hyprpolkitagent")
  hl.exec_cmd("~/.config/hypr/scripts/idle-start")
end)


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

-- See https://wiki.hypr.land/configuring/core/environment-variables/

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("VISUAL", "mousepad --disable-server")


-----------------------
----- PERMISSIONS -----
-----------------------

-- See https://wiki.hypr.land/configuring/core/advanced-configuration/permissions/
-- Please note permission changes here require a Hyprland restart and are not applied on-the-fly
-- for security reasons

-- hl.config({
--   ecosystem = {
--     enforce_permissions = true,
--   },
-- })

-- hl.permission("/usr/(bin|local/bin)/grim", "screencopy", "allow")
-- hl.permission("/usr/(lib|libexec|lib64)/xdg-desktop-portal-hyprland", "screencopy", "allow")
-- hl.permission("/usr/(bin|local/bin)/hyprpm", "plugin", "allow")


-----------------------
---- LOOK AND FEEL ----
-----------------------

-- Refer to https://wiki.hypr.land/configuring/core/config-options/
hl.config({
    general = {
        gaps_in  = 3,
        gaps_out = { top = 6, right = 10, bottom = 10, left = 10 },

        border_size = 1,

        col = {
            active_border   = { colors = { "rgba(39ff14ff)", "rgba(0a1f0aff)" }, angle = 45 },
            inactive_border = "rgba(595959aa)",
        },

        -- Set to true to enable resizing windows by clicking and dragging on borders and gaps
        resize_on_border = false,

        -- Please see https://wiki.hypr.land/configuring/extra/tearing/ before you turn this on
        allow_tearing = false,

        layout = "dwindle",
    },

    decoration = {
        rounding       = 3,
        rounding_power = 2,

        -- Change transparency of focused and unfocused windows
        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        shadow = {
            enabled      = true,
            range        = 4,
            render_power = 3,
            color        = 0xee1a1a1a,
        },

        blur = {
            enabled   = true,
            size      = 3,
            passes    = 1,
            vibrancy  = 0.1696,
            noise     = 0,
            popups    = true,
            popups_ignorealpha = 0.3,
        },
    },

    animations = {
        enabled = true,
    },
})

-- Default curves and animations, see https://wiki.hypr.land/configuring/core/animations/
hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1}    } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1}    } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}       } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1}    } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}     } })

-- Default springs
hl.curve("easy",           { type = "spring", mass = 1, stiffness = 238.1191, damping = 24.21279333 })

hl.animation({ leaf = "global",        enabled = true,  speed = 10,   bezier = "default" })
hl.animation({ leaf = "border",        enabled = true,  speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true,  speed = 4.79, spring = "easy" })
hl.animation({ leaf = "windowsIn",     enabled = true,  speed = 4.1,  spring = "easy",         style = "popin 87%" })
hl.animation({ leaf = "windowsOut",    enabled = true,  speed = 1.49, bezier = "linear",       style = "popin 87%" })
hl.animation({ leaf = "fadeIn",        enabled = true,  speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true,  speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true,  speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true,  speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true,  speed = 4,    bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true,  speed = 1.5,  bezier = "linear",       style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true,  speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true,  speed = 1.39, bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",    enabled = true,  speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesIn",  enabled = true,  speed = 1.21, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesOut", enabled = true,  speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "zoomFactor",    enabled = true,  speed = 7,    bezier = "quick" })

-- Ref https://wiki.hypr.land/configuring/core/rules/workspace-rules/
-- "Smart gaps" / "No gaps when only"
-- uncomment all if you wish to use that.
-- hl.workspace_rule({ workspace = "w[tv1]", gaps_out = 0, gaps_in = 0 })
-- hl.workspace_rule({ workspace = "f[1]",   gaps_out = 0, gaps_in = 0 })
-- hl.window_rule({
--     name  = "no-gaps-wtv1",
--     match = { float = false, workspace = "w[tv1]" },
--     border_size = 0,
--     rounding    = 0,
-- })
-- hl.window_rule({
--     name  = "no-gaps-f1",
--     match = { float = false, workspace = "f[1]" },
--     border_size = 0,
--     rounding    = 0,
-- })

-- See https://wiki.hypr.land/configuring/layouts/dwindle-layout/ for more
hl.config({
    dwindle = {
        preserve_split = true, -- You probably want this
    },
})

-- See https://wiki.hypr.land/configuring/layouts/master-layout/ for more
hl.config({
    master = {
        new_status = "master",
    },
})

-- See https://wiki.hypr.land/configuring/layouts/scrolling-layout/ for more
hl.config({
    scrolling = {
        fullscreen_on_one_column = true,
    },
})

----------------
----  MISC  ----
----------------

hl.config({
    misc = {
        force_default_wallpaper = -1,    -- Set to 0 or 1 to disable the anime mascot wallpapers
        disable_hyprland_logo   = false, -- If true disables the random hyprland logo / anime girl background. :(
    },
})


----------------
---- LAYERS ----
----------------

hl.config({
    layers = {
        allow_new_top_layers_over_existing_fullscreen = true, -- Set to false to make newly mapped top layers render below existing covering fullscreen window
    },
})


---------------
---- INPUT ----
---------------

-- Keyboard layouts: per-machine list from ~/.local/state/hypr-keyboard/layouts
-- (line 1 = layouts, line 2 = variants). Falls back to plain ipa on any problem.
local kb_layout, kb_variant = "ipa", ""
pcall(function()
  local f = io.open(os.getenv("HOME") .. "/.local/state/hypr-keyboard/layouts", "r")
  if not f then return end
  local l, v = f:read("*l"), f:read("*l")
  f:close()
  if l and v and l:match("^ipa[%w_,]*$") and v:match("^[%w_,%-]*$") then
    kb_layout, kb_variant = l, v
  end
end)

hl.config({
    input = {
        kb_layout  = kb_layout,
        kb_variant = kb_variant,
        kb_model   = "",
        kb_options = "",
        kb_rules   = "",

        follow_mouse = 1,

        sensitivity = 0, -- -1.0 - 1.0, 0 means no modification.

        touchpad = {
            natural_scroll = false,
        },
    },
})

hl.gesture({
    fingers = 3,
    direction = "horizontal",
    action = "workspace"
})

-- Example per-device config
-- See https://wiki.hypr.land/configuring/core/devices/ for more
hl.device({
    name        = "epic-mouse-v1",
    sensitivity = -0.5,
})


---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER" -- Sets "Windows" key as main modifier

-- Example binds, see https://wiki.hypr.land/configuring/core/binds/ for more
hl.bind(mainMod .. " + Q", hl.dsp.exec_cmd(terminal))  -- desc: Terminal
local closeWindowBind = hl.bind(mainMod .. " + C", hl.dsp.window.close())  -- desc: Close window
-- closeWindowBind:set_enabled(false)
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"))  -- desc: Exit Hyprland
hl.bind(mainMod .. " + F", hl.dsp.exec_cmd(fileManager))  -- desc: File manager
hl.bind(mainMod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))  -- desc: Fullscreen toggle
hl.bind(mainMod .. " + T", hl.dsp.window.float({ action = "toggle" }))  -- desc: Floating toggle
hl.bind("SUPER_L", hl.dsp.exec_cmd("pkill -x fuzzel || fuzzel"), { release = true })  -- desc: App launcher (tap again to close)
hl.bind(mainMod .. " + V", hl.dsp.exec_cmd("~/.config/hypr/scripts/cliphist-fuzzel-img"))  -- desc: Clipboard history
hl.bind(mainMod .. " + S", hl.dsp.exec_cmd("~/.config/hypr/scripts/screenshot.sh"))  -- desc: Screenshot menu
hl.bind(mainMod .. " + CTRL + L", hl.dsp.exec_cmd("hyprlock"))  -- desc: Lock screen
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd(browser))  -- desc: Browser
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())  -- desc: Pseudotile toggle
hl.bind(mainMod .. " + CTRL + J", hl.dsp.layout("togglesplit"))    -- dwindle only  -- desc: Toggle split direction

-- Move focus with mainMod + arrow keys
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }))  -- desc: Focus left (arrow)
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))  -- desc: Focus right (arrow)
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }))  -- desc: Focus up (arrow)
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }))  -- desc: Focus down (arrow)
hl.bind(mainMod .. " + H", hl.dsp.focus({ direction = "left" }))  -- desc: Focus left
hl.bind(mainMod .. " + J", hl.dsp.focus({ direction = "down" }))  -- desc: Focus down
hl.bind(mainMod .. " + K", hl.dsp.focus({ direction = "up" }))  -- desc: Focus up
hl.bind(mainMod .. " + L", hl.dsp.focus({ direction = "right" }))  -- desc: Focus right
hl.bind(mainMod .. " + SHIFT + H", hl.dsp.window.move({ direction = "left" }))  -- desc: Move window left
hl.bind(mainMod .. " + SHIFT + J", hl.dsp.window.move({ direction = "down" }))  -- desc: Move window down
hl.bind(mainMod .. " + SHIFT + K", hl.dsp.window.move({ direction = "up" }))  -- desc: Move window up
hl.bind(mainMod .. " + SHIFT + L", hl.dsp.window.move({ direction = "right" }))  -- desc: Move window right
hl.bind(mainMod .. " + ALT + H", hl.dsp.window.resize({ x = -40, y = 0, relative = true }), { repeating = true })  -- desc: Resize narrower
hl.bind(mainMod .. " + ALT + J", hl.dsp.window.resize({ x = 0, y = 40, relative = true }), { repeating = true })  -- desc: Resize taller
hl.bind(mainMod .. " + ALT + K", hl.dsp.window.resize({ x = 0, y = -40, relative = true }), { repeating = true })  -- desc: Resize shorter
hl.bind(mainMod .. " + ALT + L", hl.dsp.window.resize({ x = 40, y = 0, relative = true }), { repeating = true })  -- desc: Resize wider
hl.bind(mainMod .. " + X", hl.dsp.workspace.toggle_special("magic"))  -- desc: Scratchpad show/hide
hl.bind(mainMod .. " + SHIFT + X", hl.dsp.window.move({ workspace = "special:magic" }))  -- desc: Send window to scratchpad

-- Switch workspaces with mainMod + [0-9]
-- Move active window to a workspace with mainMod + SHIFT + [0-9]
--# SUPER + 1..0 | Switch to workspace
--# SUPER + SHIFT + 1..0 | Move window to workspace
for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    hl.bind(mainMod .. " + " .. key,             hl.dsp.focus({ workspace = i}))
    hl.bind(mainMod .. " + SHIFT + " .. key,     hl.dsp.window.move({ workspace = i }))
end

-- Scroll through existing workspaces with mainMod + scroll
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))  -- desc: Next workspace (scroll)
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))  -- desc: Previous workspace (scroll)

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })  -- desc: Move window (drag)
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })  -- desc: Resize window (right-drag)

-- Laptop multimedia keys for volume and LCD brightness
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("~/.config/hypr/scripts/osd volume up"), { locked = true, repeating = true })  -- desc: Volume up
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("~/.config/hypr/scripts/osd volume down"),      { locked = true, repeating = true })  -- desc: Volume down
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("~/.config/hypr/scripts/osd volume mute"),     { locked = true, repeating = true })  -- desc: Mute speakers
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("~/.config/hypr/scripts/osd mic mute"),   { locked = true, repeating = true })  -- desc: Mute microphone
hl.bind("XF86MonBrightnessUp",  hl.dsp.exec_cmd("~/.config/hypr/scripts/osd brightness up"),                  { locked = true, repeating = true })  -- desc: Brightness up
hl.bind("XF86MonBrightnessDown",hl.dsp.exec_cmd("~/.config/hypr/scripts/osd brightness down"),                  { locked = true, repeating = true })  -- desc: Brightness down

-- Requires playerctl
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })  -- desc: Next track
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })  -- desc: Play/pause
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })  -- desc: Play/pause
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })  -- desc: Previous track


--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- See https://wiki.hypr.land/configuring/core/rules/

-- Example window rules that are useful

local suppressMaximizeRule = hl.window_rule({
    -- Ignore maximize requests from all apps. You'll probably like this.
    name  = "suppress-maximize-events",
    match = { class = ".*" },

    suppress_event = "maximize",
})
-- suppressMaximizeRule:set_enabled(false)

hl.window_rule({
    -- Fix some dragging issues with XWayland
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },

    no_focus = true,
})

-- Layer rules also return a handle.
-- local overlayLayerRule = hl.layer_rule({
--     name  = "no-anim-overlay",
--     match = { namespace = "^my-overlay$" },
--     no_anim = true,
-- })
-- overlayLayerRule:set_enabled(false)

-- Blur for the bar, notifications (mako) and launcher (fuzzel)
hl.layer_rule({ match = { namespace = "^waybar$" }, blur = true, ignore_alpha = 0.3 })
hl.layer_rule({ match = { namespace = "^notifications$" }, blur = true, ignore_alpha = 0.3 })
hl.layer_rule({ match = { namespace = "^launcher$" }, blur = true, ignore_alpha = 0.3 })

-- Hyprland-run windowrule
hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },

    move  = "20 monitor_h-120",
    float = true,
})

-- Custom snappy animations
hl.animation({ leaf = "windows",    enabled = true, speed = 3, bezier = "quick", style = "slide" })
hl.animation({ leaf = "windowsIn",  enabled = true, speed = 2, bezier = "quick", style = "slide" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2, bezier = "quick", style = "slide" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3, bezier = "quick", style = "slide" })
hl.animation({ leaf = "layers",     enabled = true, speed = 2, bezier = "quick", style = "fade" })
hl.animation({ leaf = "fade",       enabled = true, speed = 2, bezier = "quick" })
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")

-- NVIDIA variables: only when the NVIDIA kernel driver is loaded
local nv = io.open("/sys/module/nvidia/version", "r")
if nv then
    nv:close()
    hl.env("LIBVA_DRIVER_NAME", "nvidia")
    hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
end

-- Satty: float, centre and keep opaque so the toolbar is never cut off
hl.window_rule({
    name   = "float-satty",
    match  = { class = "com.gabm.satty" },
    float  = true,
    center = true,
    size   = { "monitor_w * 0.7", "monitor_h * 0.7" },
    opaque = true,
})

-- Toggle full opacity on the active window (view images/video without the frosted look)
hl.bind(mainMod .. " + O", hl.dsp.window.set_prop({ prop = "opaque", value = "toggle" }))  -- desc: Toggle full opacity

-- Targeted opacity for GTK apps that cannot draw their own transparency
hl.window_rule({ name = "thunar-opacity", match = { class = "^(thunar|Thunar)$" }, opacity = "0.75 0.70" })
hl.window_rule({ name = "portal-opacity", match = { class = "^xdg-desktop-portal-gtk$" }, opacity = "0.75 0.70" })
hl.window_rule({ name = "mousepad-opacity", match = { class = "^org\\.xfce\\.mousepad$" }, opacity = "0.75 0.70" })
hl.window_rule({ name = "sublime-opacity", match = { class = "^sublime_text$" }, opacity = "0.75 0.70" })

-- Sublime Save/Open dialogs: GTK asks for a window taller than 1366x768, so keep them on screen
hl.window_rule({
    name   = "sublime-file-dialog",
    match  = { class = "sublime_text", title = "^(Open|Save) File$" },
    float  = true,
    center = true,
    size   = { "monitor_w * 0.7", "monitor_h * 0.7" },
})

-- btop: small floating centred window opened from the Waybar CPU/RAM/TEMP modules
hl.window_rule({
    name   = "float-btop",
    match  = { class = "^btop-float$" },
    float  = true,
    center = true,
    size   = { "monitor_w * 0.6", "monitor_h * 0.7" },
})

-- theme colours (written by theme-apply)
pcall(dofile, os.getenv("HOME") .. "/.local/state/hypr-theme/hypr.lua")
