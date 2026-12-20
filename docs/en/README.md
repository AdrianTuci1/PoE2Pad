# PoE2Pad: technical description

[Русский](../ru/README.md)

For developers: how PoE2Pad enables the built-in controller support in the Mac client of Path of Exile 2, how each part
works, and what to do when a new game version comes out.

> [!NOTE]
> This text contains no game addresses: they are in `native/tools/spec.py`. [Targets](concepts.md#target) have the same
> names as in `spec.py` and in the code (`SET_MODE`, `INGAME_UPDATE`). Vtable slot numbers are given for version
> 1.0.0cc (build 27464856).

## Why it exists

The Mac client already contains almost all of the controller code: the UI with button prompts, the panels, stick
movement of the character, and the message that tells the server the input mode. It does not work for three reasons:

1. **The controller manager is a stub.** The game sees no devices.
2. **The check “is this input mode supported on this platform” knows only mouse and WASD.** The game never switches to
   the controller by itself.
3. **Reading the input mode from the settings returns mouse for “Controller”.** Everything that compares against the
   setting puts the game back on mouse.

## Components

- **The library** takes the place of `libsteam_api.dylib` in the game. When it loads, it finds the game functions and
  vtables it needs, reports the controller to the game, switches the input mode with the game's own functions, corrects
  the read of the input mode setting with a hardware breakpoint, and works around the places where the misread setting
  still puts the game back on mouse.
- **The PoE2Pad app** copies the library into the game, stores the mode at game start and shows the state in the menu
  bar.

<p align="center">
  <img src="../img/composition.en.svg" alt="PoE2Pad components">
</p>

The app and the library exchange data through macOS preferences in the `local.poe2pad` domain (the app's bundle
identifier from `Info.plist`) and the file with the players' controllers
([app](app.md#preferences-and-the-players-file)). The dashed line is installation: the app copies the library into the
game's `Contents/Frameworks`.

## Contents

| File | About |
|---|---|
| [Concepts and code map](concepts.md) | terms of this document, project files, contents of `gamepad.m` |
| [Library](library.md) | loading and parts, code constraints, log, packet parse errors |
| [Controllers](controllers.md) | reading controllers, controller manager, disconnecting and switching controllers, co-op |
| [Input mode](input-mode.md) | why the setting reads as mouse and how the read is corrected, mode switching, world UI, entering the world, skills, cursor |
| [Game options](game-options.md) | the “Controller” item, “Save” and “Cancel”, the “Input” tab |
| [New game version](game-update.md) | how targets and offsets are found, update procedure, in-game check |
| [Reference](reference.md) | hook table, target and offset references |
| [The app](app.md) | menu, installation, update check, preferences |
| [Build and release](build.md) | `build.sh`, signing, DMG, release |
