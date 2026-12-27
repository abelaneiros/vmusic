#!/usr/bin/env bash

readonly WINDOW_HEIGHT=750

disable_gnome_ping() {
  local id
  for id in $(xwininfo -root -tree 2>/dev/null | awk '/"qemu-system-x86_64" "Emulator"/ {print $1}'); do
    if xprop -id "$id" WM_PROTOCOLS 2>/dev/null | grep -q _NET_WM_PING; then
      xprop -id "$id" -f WM_PROTOCOLS 32a -set WM_PROTOCOLS "WM_DELETE_WINDOW, WM_TAKE_FOCUS, _NET_WM_SYNC_REQUEST" 2>/dev/null
    fi
  done
}

set_window_height() {
  local avd="$HOME/.android/avd/medium_phone.avd"
  local lcd_height dpi scale
  lcd_height=$(awk -F= '/^hw\.lcd\.height/ {print $2 + 0}' "$avd/config.ini")
  dpi=$(xrdb -query 2>/dev/null | awk '/^Xft\.dpi:/ {print $2}')
  scale=$(LC_ALL=C awk -v h="$WINDOW_HEIGHT" -v l="$lcd_height" -v d="${dpi:-96}" 'BEGIN {printf "%.6f", h / l / (d / 96)}')
  sed -i "s/^window\.scale = .*/window.scale = $scale/" "$avd/emulator-user.ini"
}

set_window_height
android emulator start medium_phone &

until [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ]; do
  disable_gnome_ping
  sleep 1
done
wait

(
  trap '' HUP
  while pgrep -f 'qemu-system-x86_64 @medium_phone$' >/dev/null; do
    disable_gnome_ping
    sleep 1
  done
) </dev/null >/dev/null 2>&1 &
