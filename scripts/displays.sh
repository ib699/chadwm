#!/bin/sh

# DP-2 can reconnect in a fallback mode even when its transform is preserved.
if xrandr --query --verbose | awk -v hotplug="${1:-}" '
  $1 == "eDP-1" && $2 == "connected" { laptop = 1 }
  /^[^[:space:]]+ (connected|disconnected)/ {
    external = ($1 == "DP-2" && $2 == "connected")
  }
  external && $1 == "Transform:" {
    scale_x = ($2 == 1.25)
    if (getline > 0) scale_y = ($2 == 1.25)
  }
  external && $1 == "1920x1080" {
    native_available = 1
    if (/\*current/) native_active = 1
  }
  END { exit !(laptop && native_available &&
               (hotplug != "--hotplug" || !native_active || !scale_x || !scale_y)) }
'; then
  exec xrandr --output eDP-1 --auto --primary \
    --output DP-2 --mode 1920x1080 --rate 60 --right-of eDP-1 --scale 1.25x1.25
fi
