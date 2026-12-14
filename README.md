# ChadWM

An X11 desktop with six workspaces, a built-in status bar, and an Eww panel for Wi-Fi, Bluetooth, audio, brightness, and power. Based on [siduck/chadwm](https://github.com/siduck/chadwm).

[Install](#install-on-arch-linux) · [Shortcuts](#shortcuts) · [Themes](#wallpapers-and-bar-themes) · [Customize](#customize)

![ChadWM desktop preview](assets/wallpaper%203.png)

![ChadWM desktop with an alternate wallpaper](assets/wallpaper.png)

## Install on Arch Linux

### Install the base packages and Eww

```sh
sudo pacman -S --needed base-devel git libx11 libxinerama libxft libxrender \
  libxi libxrandr fontconfig freetype2 imlib2
sudo pacman -S --needed xorg-server xorg-xinit xorg-xrandr xorg-xrdb \
  xorg-xset xorg-xsetroot xorg-setxkbmap dash feh ttf-jetbrains-mono-nerd \
  rofi alacritty psmisc
```

For Quick Settings, install [`eww` from the AUR](https://aur.archlinux.org/packages/eww) with your preferred AUR helper, or follow [Eww’s X11 build guide](https://elkowar.github.io/eww/eww.html). Check that `eww --version` runs.

### Build ChadWM and link Quick Settings

The keybindings and session scripts expect the checkout at `~/.config/chadwm`. If it already exists there, start at `make`.

```sh
mkdir -p "$HOME/.config"
git clone https://github.com/ib699/chadwm.git "$HOME/.config/chadwm"
make -C "$HOME/.config/chadwm/chadwm"
sudo make -C "$HOME/.config/chadwm/chadwm" install
```

Link Eww so edits in the repo take effect when you reload it. If you have an existing Eww config, move it to a backup path first. Skip the link command if it already points to this checkout.

```sh
config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
mkdir -p "$config_home"
ln -sT "$HOME/.config/chadwm/eww" "$config_home/eww"
```

### Start ChadWM

From a text console, run:

```sh
startx "$HOME/.config/chadwm/scripts/run.sh"
```

<details>
<summary>Start from a graphical login screen</summary>

Create `/usr/share/xsessions/chadwm.desktop` with the following content. Replace `/home/YOUR_USER` with your absolute home directory, then select **ChadWM** at login.

```ini
[Desktop Entry]
Name=ChadWM
Exec=/home/YOUR_USER/.config/chadwm/scripts/run.sh
Type=Application
```

</details>

## Enable the features you use

| Feature | Arch packages | Setup |
| --- | --- | --- |
| Wi-Fi | `networkmanager`, `python-gobject`, `nm-connection-editor` | NetworkManager must manage the adapter. The editor package is for the **Network settings** button. |
| Bluetooth | `bluez`, `blueman`, `python-gobject` | Start `bluetooth.service`. Blueman handles pairing prompts. |
| Audio | `libpulse` | Provides `pactl`. Use a running PulseAudio server or PipeWire with `pipewire-pulse` and `wireplumber`. |
| Brightness | `brightnessctl` | Requires a backlight device. If installed, `xorg-xbacklight` also sets the initial brightness on supported displays. |
| Lock and sleep | `slock` | ChadWM uses systemd for suspend and hibernate. Configure hibernation on your system before using it. |
| Update count | `pacman-contrib` | Adds the `checkupdates` command used by the bar. |
| Shadows and transparency | `xcompmgr` | Starts automatically when installed. |
| Extra shortcuts | `flameshot`, `chromium`, `thunar` | Powers Print Screen, Alt+D, and Alt+E respectively. |

If you're setting up Bluetooth, run `sudo systemctl enable --now bluetooth.service`. If NetworkManager is your chosen network manager, run `sudo systemctl enable --now NetworkManager.service`. Migrate any existing connections before switching from another network service.

## Shortcuts

| Keys | Action |
| --- | --- |
| Alt+Ctrl+U | Toggle Quick Settings |
| Alt+U | Mount a USB drive at `~/media` |
| Alt+Shift+U | Unmount the USB drive from `~/media` |
| Alt+Shift+T | Open the desktop theme switcher |
| Alt+Enter | Open Alacritty |
| Alt+C | Open Rofi |
| Alt+1 to Alt+6 | Switch workspace |
| Alt+, / Alt+. | Focus the previous or next monitor |
| Alt+P | Refresh the display layout |
| F6 / F7 | Lower or raise brightness |
| Alt+L | Lock and hibernate |
| Alt+Ctrl+Q | End the session |

Click the network, Bluetooth, audio, or power icon in the bar to open Quick Settings. Use the Wi-Fi and Bluetooth arrows to browse connections. Right-click a connected row for **Disconnect**. **Power** expands its controls below the button.

### Monocle and window tabs

Monocle stacks the tiled windows on the current workspace so the focused window fills the available space. With two or more windows open, a tab bar appears at the bottom. Click a tab to switch windows. The layout indicator shows the window count, such as `[3]`.

| Keys | Action |
| --- | --- |
| Alt+Shift+F | Switch to Monocle |
| Alt+T | Return to regular tiling |
| Alt+J / Alt+K | Focus the next or previous window |
| Alt+Shift+J / Alt+Shift+K | Move the focused window forward or backward in the tab order |
| Alt+Ctrl+W | Switch the bottom tab bar between automatic and hidden |
| Alt+Space | Toggle between the current and previous layout for this workspace |

### USB drives

**Alt+U** opens a terminal for the sudo prompt. If several USB filesystems are available, pick one in Rofi. The drive mounts at `~/media`, so that directory must be empty before mounting. A USB icon appears immediately to the left of the RAM icon while the drive is mounted. Press **Alt+Shift+U** and wait for confirmation before unplugging it. You can also run [`scripts/usb-media.py`](scripts/usb-media.py) with `mount` or `unmount` from your terminal.

## Wallpapers and bar themes

Press **Alt+Shift+T** or run `~/.config/chadwm/scripts/theme-menu.sh`. The switcher uses your Rofi launcher theme. Pick **Match wallpaper and desktop colors** to browse wallpapers that go with a palette, or use **Change wallpaper** and **Change desktop colors** independently. Desktop colors apply to the bar and Quick Settings. Your selection is saved in `${XDG_STATE_HOME:-$HOME/.local/state}/chadwm/theme` and restored at login.

The menu groups **24 images** from the [ML4W wallpaper collection](https://github.com/mylinuxforwork/wallpaper) across the eight bar palettes. Choose **Download ML4W wallpapers** once, or run the command below. It uses `curl` and stores the images in the checkout’s ignored `wallpapers/` directory.

```sh
~/.config/chadwm/scripts/theme-menu.sh --download
```

The bar blends between palettes. Wallpapers fade in with an active X11 compositor such as `xcompmgr` and Python GTK bindings (`python-gobject` and `gtk3` on Arch). Without those, wallpaper changes apply immediately.

If upgrading an existing installation, [rebuild ChadWM](#customize) and start a fresh session once to load the shortcut and live bar colors. Subsequent switches apply in the running session.

## Customize

- [`chadwm/config.def.h`](chadwm/config.def.h) sets keybindings, layouts, and colors for windows and tabs. [`scripts/bar_themes/`](scripts/bar_themes/) holds the switchable bar palettes, and [`scripts/wallpapers.tsv`](scripts/wallpapers.tsv) groups the wallpapers.
- [`scripts/displays.sh`](scripts/displays.sh) keeps the laptop display primary and extends the desktop to newly connected displays on its right. ChadWM runs it when an output connects. After unplugging a monitor, press **Alt+P** or run `~/.config/chadwm/scripts/displays.sh` to turn off the disconnected output and shrink the desktop. The `DP-2` preset keeps its 1080p mode and 1.25× scale.
- [`scripts/run.sh`](scripts/run.sh) starts the session, sets the desktop wallpaper, and launches the compositor, Eww, and the bar.
- [`scripts/bar.sh`](scripts/bar.sh) controls the clock, battery, RAM, updates, and connection indicators.
- [`eww/eww.yuck`](eww/eww.yuck) controls the panel layout, and [`eww/eww.scss`](eww/eww.scss) controls its colors. Run `eww reload` to apply changes.
- Try the bundled [Rofi theme](rofi/config.rasi) with `rofi -config "$HOME/.config/chadwm/rofi/config.rasi" -show drun`.

<details>
<summary>Rebuild after editing config.def.h</summary>

Save any local changes to the generated `config.h` before copying over it.

```sh
cd "$HOME/.config/chadwm/chadwm"
cp config.def.h config.h
make
sudo make install
```

Start a new ChadWM session to load the rebuilt binary.

</details>

## Troubleshooting

- **ChadWM doesn't start.** Run `command -v chadwm`. The default install location is `/usr/local/bin/chadwm`.
- **Quick Settings doesn't open.** Check that `eww list-windows` shows `quick-settings`. To test the launcher, run `~/.config/chadwm/scripts/panel-menu.sh quick-settings` from the X11 session. Check `eww logs` for errors.
- **Wi-Fi or Bluetooth is missing.** Check that the corresponding service is active and the adapter is available. The feature table above lists the packages for each control.
