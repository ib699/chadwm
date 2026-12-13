#!/bin/sh

report_error() {
  printf '%s\n' "$1" >&2
  if command -v notify-send >/dev/null; then
    notify-send "ChadWM" "$1"
  fi
}

wifi_state() {
  case $(LC_ALL=C nmcli radio wifi 2>/dev/null) in
    enabled) printf 'On\n' ;;
    disabled) printf 'Off\n' ;;
    *) printf 'Unavailable\n' ;;
  esac
}

wifi_connected() {
  for interface in /sys/class/net/wl*/operstate; do
    [ -r "$interface" ] && read -r state < "$interface" && [ "$state" = up ] && return 0
  done
  return 1
}

bluetooth_state() {
  LC_ALL=C rfkill --noheadings --output TYPE,SOFT,HARD 2>/dev/null |
    awk '$1 == "bluetooth" {
      found = 1
      if ($3 == "unblocked") usable = 1
      if ($2 == "unblocked" && $3 == "unblocked") enabled = 1
    }
    END {
      if (enabled) print "On"
      else if (usable) print "Off"
      else if (found) print "Blocked"
      else print "Unavailable"
    }'
}

bluetooth_connected() {
  [ "$(bluetooth_state)" = On ] || return 1
  for device in $(busctl --system --timeout=1s --auto-start=no --list tree org.bluez 2>/dev/null); do
    case "$device" in
      /org/bluez/hci*/dev_*/*) continue ;;
      /org/bluez/hci*/dev_*)
        if [ "$(busctl --system --timeout=1s --auto-start=no get-property \
            org.bluez "$device" org.bluez.Device1 Connected 2>/dev/null)" = "b true" ]; then
          return 0
        fi ;;
    esac
  done
  return 1
}

link_label() {
  if "$1"; then
    printf 'Connected\n'
  else
    printf 'Disconnected\n'
  fi
}

valid_percent() {
  case "$1" in ''|*[!0-9]*) return 1 ;; esac
  [ "$1" -le 100 ]
}

power_action() {
  if ! error=$(systemctl "$1" 2>&1); then
    report_error "${error:-Could not run $1.}"
    return 1
  fi
}

case "$1" in
  quick-settings|bluetooth|network|audio|power)
    # Older ChadWM builds still call the individual menu actions.
    primary=$(xrandr --listmonitors 2>/dev/null |
      awk '$2 ~ /\*/ { sub(/:$/, "", $1); print $1; exit }')
    primary=${primary:-0}
    screen=${2:-$primary}
    panel_size=large
    [ "$screen" = "$primary" ] || panel_size=compact
    exec eww open --toggle --screen "$screen" --arg "panel_size=$panel_size" quick-settings ;;
  close-quick-settings)
    eww close quick-settings &&
      eww update qs_confirm= qs_notice= qs_disconnect_target= qs_section_expanded=false qs_section_window=0 qs_section_height=0 ;;
  os-name)
    if [ -r /etc/os-release ]; then
      . /etc/os-release
    fi
    printf '%s\n' "${NAME:-Linux}" ;;
  wifi-state) wifi_state ;;
  wifi-link) link_label wifi_connected ;;
  wifi-toggle)
    case $(wifi_state) in
      On) nmcli radio wifi off || report_error "Could not disable Wi-Fi." ;;
      Off) nmcli radio wifi on || report_error "Could not enable Wi-Fi." ;;
    esac ;;
  bluetooth-state) bluetooth_state ;;
  bluetooth-link) link_label bluetooth_connected ;;
  bluetooth-settings)
    if ! command -v blueman-manager >/dev/null; then
      eww update 'qs_notice=Install Blueman to open Bluetooth settings.'
      exit 1
    fi
    "$0" close-quick-settings
    exec blueman-manager ;;
  status-links)
    if wifi_connected; then printf 1; else printf 0; fi
    if bluetooth_connected; then printf '1\n'; else printf '0\n'; fi ;;
  bluetooth-toggle)
    case $(bluetooth_state) in
      On) rfkill block bluetooth || report_error "Could not disable Bluetooth." ;;
      Off) rfkill unblock bluetooth || report_error "Could not enable Bluetooth." ;;
    esac ;;
  network-settings) exec nm-connection-editor ;;
  mute-state)
    if [ "$(LC_ALL=C pactl get-sink-mute @DEFAULT_SINK@ 2>/dev/null)" = "Mute: yes" ]; then
      printf 'true\n'
    else
      printf 'false\n'
    fi ;;
  mute) pactl set-sink-mute @DEFAULT_SINK@ toggle ;;
  volume)
    valid_percent "$2" && pactl set-sink-volume @DEFAULT_SINK@ "$2%" ;;
  brightness)
    valid_percent "$2" && [ "$2" -ge 1 ] && brightnessctl -q -c backlight set "$2%" ;;
  lock) exec slock ;;
  suspend|hibernate) exec slock /bin/sh "$0" "$1-after-lock" ;;
  suspend-after-lock) power_action suspend ;;
  hibernate-after-lock) power_action hibernate ;;
  reboot|poweroff) power_action "$1" ;;
esac
