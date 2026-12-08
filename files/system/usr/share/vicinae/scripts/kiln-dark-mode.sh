#!/usr/bin/env bash
# @vicinae.schemaVersion 1
# @vicinae.title Toggle Dark Mode
# @vicinae.description Switch the desktop between light and dark, and stop following the sun
# @vicinae.packageName Appearance
# @vicinae.mode silent
# @vicinae.icon /usr/share/kiln/vicinae/icons/dark-mode.svg
# @vicinae.iconDark /usr/share/kiln/vicinae/icons/dark-mode-dark.svg
exec noctalia msg theme-mode-toggle
