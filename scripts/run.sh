#!/bin/sh

"$HOME/.config/chadwm/scripts/displays.sh"

xrdb merge ~/.Xresources 
xbacklight -set 10 &
feh --bg-fill ~/.config/chadwm/chad.png &
xset r rate 200 50 &
picom --config "$HOME/.config/chadwm/picom.conf" &
eww daemon </dev/null >/dev/null 2>&1 &

dash ~/.config/chadwm/scripts/bar.sh &
while type chadwm >/dev/null; do chadwm && continue || break; done
