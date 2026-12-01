----------------------
------ MONITORS ------
----------------------

-- LEGION SETUP, check hyprctl monitors

hl.monitor({
	output = "eDP-1",
	mode = "preferred",
	position = "0x0",
	scale = 1,
})

-- LG Madrid
hl.monitor({
	output = "desc:LG Electronics LG ULTRAFINE 508NTPCH0448",
	mode = "3840x2160@60",
	position = "auto-up",
	scale = 1.5,
})

hl.monitor({ output = "", mode = "preferred", position = "auto-up", scale = 1 })
