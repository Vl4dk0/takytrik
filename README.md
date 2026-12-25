# Trackpad

A macOS menu bar app. While you hold ⌘, your trackpad is a control pad. When you let go, it is a trackpad again.

## What it does

- **Edges:** sliders on the left, right and bottom. Volume, brightness, keyboard brightness, scroll, zoom, switching apps, tabs or desktops, undo and redo, or two actions of your own.
- **Top:** up to 8 buttons. Media, screen, window, tab and editing actions, a keyboard shortcut, typed text, a Shortcut, or an app, file, folder or link.
- **Middle:** draw a shape to run an action. You can teach your own shapes.
- Each app can have its own layout.

The pad takes one finger. Two or more fingers scroll, pinch and swipe as usual, and a mouse keeps working.

## Requirements

- macOS 27 or later
- A Mac with Apple silicon
- The built-in trackpad or an Apple trackpad

The app reads touches through a private Apple framework (MultitouchSupport), so a macOS update can break it. Some actions, such as media and lock screen, use private parts of macOS too.

## Install

The release is signed ad hoc and is not notarized, so macOS does not know who made it.

1. Download the zip from the Releases page of this repository and unzip it.
2. Move `Trackpad.app` to Applications and open it.
3. If macOS blocks it, open System Settings, Privacy & Security, and click Open Anyway.
4. In the Trackpad window, click Open System Settings and turn on Trackpad under Accessibility.

After an update, macOS may ask for the permission again. If the switch is on and the pad does not work, remove Trackpad from the Accessibility list and add it again.

## First use

Hold either ⌘ and put one finger on the trackpad. The whole pad shows at the bottom right of the screen when you touch a control, or after you hold the key for 600 ms. You can change this delay in Settings, General. Keyboard shortcuts with ⌘ work as before.

The first config has these parts, unless an app has its own:

- Left edge: brightness. Right edge: volume.
- Buttons: sleep display, screenshot, open Claude, open Chrome.
- Shapes: a circle takes a screenshot of an area, swipe up shows the desktop, swipe down takes a screenshot. Four more shapes send keyboard shortcuts (⌥/, ⌥⌘/, ⌥⌘← and ⌥⌘→), which do something only if an app on your Mac uses them.

It also has layouts for Claude, Ghostty, Codex, Antigravity, Chrome, Spotify, IINA and Finder. Some buttons expect a particular setup, such as the folders `~/Projects` and `~/School` in Finder, or a Ctrl+F binding in Ghostty. A button for an app or folder that you do not have will not work, so change it in Settings.

Open Settings from the menu bar to change the buttons, sliders, shapes, key and on-screen indicator, or to open the app at login.

## Config

Everything is in `~/.config/trackpad/config.json`. The settings window edits the same file, and edits by hand apply without a restart. If the file has an error, the last good config stays active and the menu bar shows the error.

## Build from source

You need Xcode 27 and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
swift test
```

To install your own build, copy `Local.xcconfig.example` to `Local.xcconfig`, fill in your signing identity and run `scripts/install.sh`. It replaces `/Applications/Trackpad.app`.

`scripts/release.sh` writes the ad hoc signed zip of a release to `dist/`.
