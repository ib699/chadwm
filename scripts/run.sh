#!/bin/sh

project_dir="$HOME/.config/chadwm"

if ! command -v chadwm >/dev/null; then
    printf 'ChadWM is missing from PATH. Build and install it from %s/chadwm.\n' "$project_dir" >&2
    exit 1
fi

# Keep the root window dark while XRandR configures the displays.
xsetroot -solid '#25282d'
"$project_dir/scripts/displays.sh"
"$project_dir/scripts/theme-menu.sh" --restore

# D-Bus-activated GTK apps need the display from this X11 session.
if command -v dbus-update-activation-environment >/dev/null; then
    dbus-update-activation-environment --systemd DISPLAY XAUTHORITY
fi

[ ! -r "$HOME/.Xresources" ] || xrdb merge "$HOME/.Xresources"
if command -v xbacklight >/dev/null; then
    xbacklight -set 10 &
fi
xset r rate 200 50 &

if command -v xcompmgr >/dev/null; then
    xcompmgr -c -C -t -5 -l -5 -r 8 -o 0.50 &
fi

eww daemon </dev/null >/dev/null 2>&1 &

"$project_dir/scripts/bar.sh" &
while chadwm; do
    :
done
