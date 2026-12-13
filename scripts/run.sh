#!/bin/sh

# Extend the desktop and scale down the UI when the external monitor is connected.
if xrandr --query | awk '$1 == "DP-2" && $2 == "connected" { found = 1 } END { exit !found }'; then
  xrandr --output eDP-1 --auto --primary \
    --output DP-2 --auto --right-of eDP-1 --scale 1.25x1.25
fi

xrdb merge ~/.Xresources 
xbacklight -set 10 &
feh --bg-fill ~/.config/chadwm/chad.png &
xset r rate 200 50 &
picom --config "$HOME/.config/chadwm/picom.conf" &

dash ~/.config/chadwm/scripts/bar.sh &
while type chadwm >/dev/null; do chadwm && continue || break; done
