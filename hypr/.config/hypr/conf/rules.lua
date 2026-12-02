------------------------------
--- WINDOWS AND WORKSPACES ---
------------------------------

-- Global
hl.window_rule({ match = { class = ".*" }, suppress_event = "maximize" })
--hl.window_rule({ match = { class = "^$", title = "^$", xwayland = "1", float = true, fullscreen = "0", pinned = "0" }, no_focus = true })
hl.window_rule({
	-- Fix some dragging issues with XWayland
	name = "fix-xwayland-drags",
	match = {
		class = "^$",
		title = "^$",
		xwayland = true,
		float = true,
		fullscreen = false,
		pin = false,
	},

	no_focus = true,
})

-- System dialogs
hl.window_rule({ match = { title = "^(NetworkManager)$" }, float = true, center = true, size = { 800, 600 } })
hl.window_rule({ match = { title = "^(System Monitor)$" }, float = true, center = true, size = { 900, 700 } })
hl.window_rule({ match = { title = "^(Disk Usage)$" }, float = true, center = true, size = { 800, 600 } })
hl.window_rule({ match = { title = "^(Audio Control)$" }, float = true, center = true, size = { 600, 400 } })
hl.window_rule({ match = { title = "^(Bluetooth Manager)$" }, float = true, center = true, size = { 500, 400 } })
hl.window_rule({ match = { title = "^(Calendar)$" }, float = true, center = true, size = { 600, 500 } })
hl.window_rule({ match = { title = "^(Calculator)$" }, float = true, center = true, size = { 400, 500 } })

-- File manager
-- [Tt]hunar: opened over dbus (nextcloud, "open containing folder") the class is Thunar
hl.window_rule({ match = { class = "^[Tt]hunar$" }, float = true, center = true, size = { 1200, 800 } })

-- Generic floating
hl.window_rule({ match = { class = "type1-floating" }, float = true, center = true, size = { 1200, 600 } })

-- File choosers
hl.window_rule({ match = { class = "xdg-desktop-portal-gtk" }, float = true, center = true, size = { 900, 650 } })

-- Sidepad
hl.window_rule({ match = { class = "sidepad" }, float = true, pin = true, center = true, size = { 1000, 700 } })

-- Rofi
hl.window_rule({ match = { class = "rofi" }, opacity = "0.9 0.9" })

-- Chrome PWA
hl.window_rule({
	match = { class = "^chrome-calendar\\.google\\.com.*" },
	float = true,
	center = true,
	size = { 1400, 800 },
})
hl.window_rule({
	match = { class = "^chrome-outlook\\.live\\.com.*" },
	float = true,
	center = true,
	size = { 1400, 800 },
})
hl.window_rule({
	match = { class = "^chrome-mail\\.google\\.com.*" },
	float = true,
	center = true,
	size = { 1400, 800 },
})

-- Bluetooth
hl.window_rule({
	match = { class = "bluetuith" },
	float = true,
	center = true,
	size = { 1200, 600 },
	opacity = "1.0 override",
})

-- Document viewers
hl.window_rule({
	match = { class = "org.gnome.Papers" },
	float = true,
	center = false,
	size = { "(monitor_w * 0.45)", "(monitor_h * 0.95)" },
})

-- Text editor
hl.window_rule({
	match = { class = "org.xfce.mousepad" },
	float = true,
	center = true,
	size = { "(monitor_w * 0.45)", "(monitor_h * 0.45)" },
})

-- Image viewers
hl.window_rule({
	match = { class = "org.kde.okular" },
	float = true,
	center = true,
	size = { "(monitor_w * 0.5)", "(monitor_h * 0.6)" },
})
hl.window_rule({ match = { class = "imv" }, float = true, center = true, size = { "60%", "70%" } })

-- Calculator
hl.window_rule({ match = { class = "qalculate-gtk" }, float = true, center = true, size = { 400, 500 } })

-- Screenshot editor
hl.window_rule({ match = { class = "^(com.gabm.satty)$" }, float = true, center = true, size = { 1200, 800 } })

--- SIDEPAD
-- Bitwarden
hl.window_rule({
	match = { class = "Bitwarden" },
	--float = true,
	--move = "70% 50%",
	--size = "30% 30%",
	workspace = "special:sp_bitwarden silent",
	--no_close_for = 9999999,
}) --todo fix %
hl.window_rule({
	match = { class = "^(org.mozilla.Thunderbird)$" },
	workspace = "special:sp_bitwarden silent",
	--no_close_for = 9999999,
})
