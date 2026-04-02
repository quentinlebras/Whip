# Whip

A macOS app that replaces your cursor with a physics-driven flogger whip. Move your mouse and the fringes follow with realistic gravity. Whip fast and stop suddenly to hear a crack.

![macOS](https://img.shields.io/badge/macOS-13%2B-blue)

## Features

- 14 individually simulated fringes with Verlet physics
- Gravity-affected fringe movement
- Handle sways with cursor movement
- Real whip crack sounds triggered by fast movements
- Transparent click-through overlay on all screens
- Menu bar icon to quit

## Build

```bash
swiftc -o build/Whip.app/Contents/MacOS/Whip \
  -framework Cocoa \
  -framework AVFoundation \
  Whip/Sources/*.swift
```

## Run

```bash
open build/Whip.app
```

Or download a pre-built release from the [Releases](../../releases) page.

## Permissions

The app needs **Accessibility** permissions for global mouse tracking:
System Settings > Privacy & Security > Accessibility

## Quit

Click the knot icon in the menu bar and select "Quit Whip".
