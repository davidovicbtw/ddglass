-- ddglass keybinds, autostart and window look for the Lua Hyprland config.
local bin = os.getenv("HOME") .. "/.local/bin/"
local ddglass = bin .. "ddglass"

hl.on("hyprland.start", function()
    hl.exec_cmd("awww-daemon")
    hl.exec_cmd(ddglass .. " run --replace")
    hl.exec_cmd("wl-paste --watch cliphist store")
end)

hl.bind("SUPER + Space", hl.dsp.exec_cmd(ddglass .. " launcher"))
hl.bind("SUPER + G", hl.dsp.exec_cmd(ddglass .. " wallpaper"))
hl.bind("SUPER + K", hl.dsp.exec_cmd(ddglass .. " power"))
hl.bind("SUPER + L", hl.dsp.exec_cmd(ddglass .. " lock"))
hl.bind("SUPER + V", hl.dsp.exec_cmd(ddglass .. " launcher 'v '"))
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -q set 5%+; " .. ddglass .. " osd bright"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -q set 5%-; " .. ddglass .. " osd bright"), { locked = true, repeating = true })
hl.bind("switch:on:Lid Switch", hl.dsp.exec_cmd(ddglass .. " lock"), { locked = true })
hl.bind("SUPER + S", hl.dsp.exec_cmd(ddglass .. " island toggle"))
hl.bind("SUPER + O", hl.dsp.exec_cmd(ddglass .. " settings"))
hl.bind("SUPER + P", hl.dsp.exec_cmd("qs -p " .. os.getenv("HOME") .. "/.config/quickshell/ddglass ipc call ddglass hub"))
hl.bind("Print", hl.dsp.exec_cmd(bin .. "ddglass-shot region"))
-- voice assistant (optional): see README

-- window look
hl.config({decoration={rounding=24,rounding_power=3,blur={enabled=true,size=10,passes=4,new_optimizations=true,xray=false,ignore_opacity=true}},general={border_size=0,gaps_in=6,gaps_out=10,col={active_border="rgba(00000000)",inactive_border="rgba(00000000)"}}})
hl.workspace_rule({workspace="w[tv1]s[false]",gaps_out=14})
hl.workspace_rule({workspace="f[1]s[false]",gaps_out=14})

-- Window liquid glass (HyprGlass): refraction + light blur, tuned for low GPU cost
if hl.plugin.hyprglass then
    hl.plugin.hyprglass.config({
        default_theme = "dark",
        blur_strength = 0.0,
        blur_iterations = 1,
        refraction_strength = 1.0,
        lens_distortion = 0.8,
        edge_thickness = 0.1,
        specular_strength = 0.8,
        chromatic_aberration = 0.0,
        default_preset = "liquid",
        layers = { enabled = true, live_resample = false },
        windows = { live_resample = false },
        brightness = 1.0,
        saturation = 1.0,
        adaptive_dim = 0.0,
        tint_color = 0xffffff10,
    })
    -- Apple-style lens edge: narrow crisp bend, bright rim, slight dispersion
    hl.plugin.hyprglass.preset("liquid", {
        inherits = "clear",
        blur_strength = 0.4,
        refraction_strength = 4.0,
        fresnel_strength = 0.7,
        chromatic_aberration = 0.2,
        specular_strength = 0.9,
        bevel_strength = 0.6,
        bevel_size = 3,
        lens_distortion = 0.0,
        glass_opacity = 1.0,
        focus_light = 0.6,
        focus_light_color = 0xbfe4ff40,
    })
    -- ddglass shell surfaces get the same liquid glass (alpha-masked: only the drawn pills/panels)
    for _, ns in ipairs({ "ddglass-island", "ddglass-bar", "ddglass-launcher", "ddglass-toasts", "ddglass-power", "ddglass-wallpaper", "ddglass-clipboard", "ddglass-osd" }) do
        hl.plugin.hyprglass.layer(ns, { preset = "liquid", mask_threshold = 0.05 })
    end
end

-- HyprGlass only draws window glass while Hyprland's shadow decoration exists (invisible shadow)
hl.config({ decoration = { shadow = { enabled = true, range = 1, render_power = 1, color = 0x00000000 } } })

-- overrides written by the settings app
pcall(dofile, os.getenv("HOME") .. "/.config/ddglass/glass.lua")
