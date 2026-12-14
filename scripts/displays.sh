#!/bin/sh

if [ -n "${XDG_RUNTIME_DIR:-}" ]; then
  exec 9>"$XDG_RUNTIME_DIR/chadwm-displays.lock" || exit 1
  flock 9 || exit 1
fi

snapshot=$(LC_ALL=C xrandr --query) || exit
args=$(printf '%s\n' "$snapshot" | awk '
  function place(i,    w, h, size, mode, native, needs_native) {
    w = width[i]
    h = height[i]
    native = (name[i] == "DP-2" && has_1080p[i])
    if (native) {
      w = 2400
      h = 1350
      needs_native = (width[i] != w || height[i] != h || !at_1080p[i] ||
                      (has_60hz[i] && !at_60hz[i]))
    } else if (!w) {
      mode = preferred[i] ? preferred[i] : first_mode[i]
      match(mode, /^[0-9]+x[0-9]+/)
      split(substr(mode, RSTART, RLENGTH), size, "x")
      w = size[1]
      h = size[2]
    }

    args = args "\n--output\n" name[i] "\n--pos\n" right "x0"
    if (i == primary)
      args = args "\n--primary"
    if (needs_native)
      args = args "\n--mode\n1920x1080\n--rate\n60\n--rotate\nnormal\n--scale\n1.25x1.25"
    else if (!width[i])
      args = args "\n--mode\n" mode "\n--rotate\nnormal\n--scale\n1x1"

    if (!width[i] || x[i] != right || y[i] != 0 || needs_native)
      changed = 1
    right += w
    if (h > tallest)
      tallest = h
    placed[i] = 1
  }

  /^Screen / {
    for (field = 1; field <= NF; field++)
      if ($field == "current") {
        screen_w = $(field + 1) + 0
        screen_h = $(field + 3) + 0
      }
  }

  /^[^[:space:]]+ (connected|disconnected|unknown connection)([[:space:]]|$)/ {
    name[++output] = $1
    connection[output] = $2
    is_primary[output] = ($3 == "primary")
    if (match($0, /[0-9]+x[0-9]+[+-][0-9]+[+-][0-9]+/)) {
      geometry = substr($0, RSTART, RLENGTH)
      split(geometry, size, /[x+-]/)
      width[output] = size[1] + 0
      height[output] = size[2] + 0
      match(geometry, /[+-][0-9]+/)
      x[output] = substr(geometry, RSTART, RLENGTH) + 0
      y[output] = substr(geometry, RSTART + RLENGTH) + 0
    }
    next
  }

  /^[[:space:]]+[0-9]+x[0-9]+/ && connection[output] == "connected" {
    if (!first_mode[output])
      first_mode[output] = $1
    if ($0 ~ /[0-9][[:space:]*]*\+/ && !preferred[output])
      preferred[output] = $1
    if ($1 == "1920x1080") {
      has_1080p[output] = 1
      at_1080p[output] = ($0 ~ /\*/)
      for (field = 2; field <= NF; field++)
        if ($field ~ /^60([.]0+)?[*+]*$/) {
          has_60hz[output] = 1
          at_60hz[output] = ($field ~ /\*/)
        }
    }
  }

  END {
    for (i = 1; i <= output; i++) {
      if (connection[i] == "disconnected") {
        if (width[i]) {
          args = args "\n--output\n" name[i] "\n--off"
          changed = 1
        }
        continue
      }
      if (!width[i] && !first_mode[i])
        continue
      available[i] = 1
      if (!first)
        first = i
      if (is_primary[i])
        previous_primary = i
      if (!laptop && name[i] ~ /^(eDP|LVDS|DSI)/)
        laptop = i
    }
    primary = laptop ? laptop : (previous_primary ? previous_primary : first)
    if (!primary)
      exit

    right = tallest = 0
    place(primary)

    # Keep active screens in their current order. Append new outputs on the right.
    while (1) {
      next_output = 0
      for (i = 1; i <= output; i++)
        if (available[i] && !placed[i] && width[i] &&
            (!next_output || x[i] < x[next_output]))
          next_output = i
      if (!next_output)
        break
      place(next_output)
    }
    for (i = 1; i <= output; i++)
      if (available[i] && !placed[i])
        place(i)

    if (changed || !is_primary[primary] || right != screen_w || tallest != screen_h)
      print substr(args, 2)
  }
') || exit

# RandR mode changes also generate hotplug events. Skip reapplying a correct layout.
[ -n "$args" ] || exit 0
set -f
IFS='
'
set -- $args
exec xrandr "$@"
