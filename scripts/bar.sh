#!/bin/dash

. ~/.config/chadwm/scripts/bar_themes/tundra
# . ~/.config/chadwm/scripts/bar_themes/nord

# Keep each label and value together, with a six-pixel gap between groups.
segment() {
  printf '^b%s^^c%s^ %s ^c%s^%s ^d^^f6^' "$grey" "$1" "$2" "$white" "$3"
}

pkg_updates() {
  command -v checkupdates >/dev/null || return
  packages=$(timeout 20 checkupdates 2>/dev/null)
  case $? in
    0) count=$(printf '%s\n' "$packages" | wc -l)
       segment "$blue" "" "$count" ;;
    2) segment "$green" "" "Current" ;;
  esac
}

battery() {
  for bat in /sys/class/power_supply/BAT*; do
    [ -r "$bat/capacity" ] && read -r level < "$bat/capacity" || continue
    state=
    [ -r "$bat/status" ] && read -r state < "$bat/status"
    color=$green
    label=BAT
    if [ "$state" = Charging ]; then
      label=CHG
      color=$blue
    elif [ "$level" -le 20 ]; then
      color=$red
    fi
    segment "$color" "$label" "$level%"
  done
}

wlan() {
  offline=
  for device in /sys/class/net/wl*/operstate; do
    [ -r "$device" ] && read -r state < "$device" || continue
    if [ "$state" = up ]; then
      segment "$blue" "󰤨" "Wi-Fi"
      return
    fi
    offline=yes
  done
  [ -z "$offline" ] || segment "$red" "󰤭" "Offline"
}

render() {
  printf '%s' "$updates"
  read -r load rest < /proc/loadavg
  segment "$green" LOAD "$load"
  memory=$(LC_ALL=C free -h | awk '/^Mem:/ { sub(/i$/, "", $3); print $3 }')
  segment "$blue" RAM "$memory"
  wlan
  battery
  printf '^b%s^^c%s^ %s ^c%s^ 󱑆 ^c%s^%s ^d^' \
    "$grey" "$white" "$(date '+%a %d %b')" "$blue" "$white" "$(date '+%H:%M')"
}

interval=0
updates=
while true; do
  xsetroot -name "$(render)"
  if [ "$interval" -eq 0 ]; then
    updates=$(pkg_updates)
  fi
  interval=$(((interval + 1) % 3600))
  sleep 1
done
