-----------------
--- AUTOSTART ---
-----------------
hl.on("hyprland.start", function()
	-- Core services
	hl.exec_cmd("waybar --config ~/.config/waybar/config --style ~/.config/waybar/style.css")
	hl.exec_cmd("swaync")
	-- battery / bluetooth notifications
	hl.exec_cmd("~/.config/swaync/scripts/bluetooth-notify.sh")
	hl.exec_cmd("~/.config/swaync/scripts/battery-notify.sh")
	hl.exec_cmd("swayosd-server --top-margin 0.99")
	hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
	hl.exec_cmd("hypridle")
	-- polkit agent, needed for password prompts
	hl.exec_cmd("/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1")

	-- hyprglass. reload instead of enable, enable asks for sudo
	if MACHINE == MSI then
		hl.exec_cmd("hyprpm reload -n")
	end

	-- Wallpaper
	--hl.exec_once("hyprpaper")
	--hl.exec_once("~/.config/hypr/scripts/random-wall-video.sh")
	hl.exec_cmd("~/.config/hypr/scripts/wallpaper.sh random")

	-- Dock & audio
	hl.exec_cmd("nwg-dock-hyprland -d -i 40 -mb 8 -nolauncher -hd 0 -l overlay")
	hl.exec_cmd("easyeffects --gapplication-service")

	-- Clipboard history daemon
	hl.exec_cmd("wl-paste --watch cliphist store")

	-- Cursor
	hl.exec_cmd("hyprctl setcursor Bibata-Modern-Ice 24")

	-- GTK theme via gsettings (libadwaita + xdg portal read these, not settings.ini)
	hl.exec_cmd("gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'")
	hl.exec_cmd("gsettings set org.gnome.desktop.interface gtk-theme 'adw-gtk3-dark'")
	hl.exec_cmd("gsettings set org.gnome.desktop.interface icon-theme 'Adwaita'")
	hl.exec_cmd("gsettings set org.gnome.desktop.interface font-name 'SF Pro Display 11'")
	hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-theme 'Bibata-Modern-Ice'")
	hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-size 24")

	-- Bitwarden
	hl.exec_cmd("bitwarden-desktop")
	hl.exec_cmd("thunderbird")

	-- Nextcloud
	hl.exec_cmd("nextcloud --background")

	--AWWW/SWWW
	hl.exec_cmd("awww-daemon")
end)
