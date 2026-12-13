#!/bin/dash

. ~/.config/chadwm/scripts/bar_themes/tundra
# . ~/.config/chadwm/scripts/bar_themes/nord

# Match the bar's background and use a little space between the readings.
segment() {
  printf '^c%s^%s %s ^c%s^%s ^d^^f6^' "$1" "${4:-}" "$2" "$white" "$3"
}

pkg_updates() {
  command -v checkupdates >/dev/null || return
  packages=$(timeout 20 checkupdates 2>/dev/null)
  [ $? -eq 0 ] && [ -n "$packages" ] || return
  count=$(printf '%s\n' "$packages" | wc -l)
  segment "$blue" "" "$count"
}

battery() {
  for bat in /sys/class/power_supply/BAT*; do
    [ -r "$bat/capacity" ] && read -r level < "$bat/capacity" || continue
    case "$level" in ''|*[!0-9]*) continue ;; esac
    state=
    [ -r "$bat/status" ] && read -r state < "$bat/status"
    color=$green
    if [ "$state" = Charging ]; then
      icon=
      color=$blue
    elif [ "$level" -le 15 ]; then
      icon=
      color=$red
    elif [ "$level" -le 35 ]; then
      icon=
    elif [ "$level" -le 65 ]; then
      icon=
    elif [ "$level" -le 85 ]; then
      icon=
    else
      icon=
    fi
    if [ "$state" = Charging ]; then
      segment "$color" "$icon" "$level%"
    else
      segment "$color" "$icon" "$level%" "^j^"
    fi
  done
}

render() {
  # ChadWM draws the fields on opposite sides of the title area.
  printf '%s\t%s' "$(LC_TIME=C date '+%a %d %b - %H:%M')" "$updates"
  memory=$(LC_ALL=C free -h | awk '/^Mem:/ { sub(/i$/, "", $3); print $3 }')
  [ -z "$memory" ] || segment "$blue" "" "$memory" "^i^"
  battery
  printf '\t%s' "$links"
}

interval=0
updates=
links=00
panel_commands="$HOME/.config/chadwm/scripts/panel-menu.sh"
while true; do
  if [ $((interval % 3)) -eq 0 ]; then
    links=$("$panel_commands" status-links)
  fi
  xsetroot -name "$(render)"
  if [ "$interval" -eq 0 ]; then
    updates=$(pkg_updates)
  fi
  interval=$(((interval + 1) % 3600))
  sleep 1
done
