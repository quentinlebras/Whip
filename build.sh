#!/bin/bash
set -e

APP="build/Whip.app"
mkdir -p "$APP/Contents/MacOS"
mkdir -p "$APP/Contents/Resources"

# Compile
swiftc -o "$APP/Contents/MacOS/Whip" \
  -framework Cocoa \
  -framework AVFoundation \
  Whip/Sources/*.swift

# Copy resources
cp Whip/Info.plist "$APP/Contents/Info.plist"
cp Whip/Resources/logo.png "$APP/Contents/Resources/logo.png"
cp Whip/Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp -r Whip/Resources/sounds "$APP/Contents/Resources/sounds"

echo "Built $APP"
