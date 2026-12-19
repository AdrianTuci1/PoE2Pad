# The app

[← Contents](README.md) · [Русский](../ru/app.md)

The app (`main.swift`) copies the library into the game and removes it, stores the mode at game start, shows the state
in the menu bar and checks for PoE2Pad updates.

## Menu bar icon

`barIcon` draws the icon: full for the controller, dimmed for the mouse. This is the mode in the game, and while the
game is not running, the mode at game start. When an action is needed, a badge appears to the right of the wings:

| Badge | Meaning |
|---|---|
| `arrow.down` | support is not installed in the game |
| `arrow.clockwise` | the game has a previous version of the library |
| `questionmark` | no game copy, or the current copy is unavailable, not found or not supported |
| `arrow.up` | a newer PoE2Pad version is available (shown only when the game needs no action) |

The menu and the icon are refreshed when the menu opens, when the mode or the running game changes and once a minute,
together with the installation check.

## Menu

From top to bottom:

1. **Controllers**: a row for each controller visible through `GameController`: a type icon, the name, and below it the
   type and the battery level.
   - Icons: PlayStation, Xbox, otherwise a generic game controller (macOS has no Nintendo icon).
   - A Pro Controller that is read only over HID is shown as a separate row.
   - While the game is running with the library installed, the players' controllers are labeled “Player 1” or
     “Player 2”.
2. “Switch Controller” (“Swap Players' Controllers” in co-op). It is shown in controller mode when more than one
   controller is connected, and in co-op ([switching the controller](controllers.md#switching-the-controller)).
3. “Controller at Game Start”, the game line, “Button Icons”, “Cursor in Controller Mode”, “Language”. The game line
   is shown while the game is running:
   - “In game now: controller” or “In game now: mouse and keyboard”, if the running game has the library loaded with
     its hooks installed;
   - otherwise, if the game runs from the current copy: “PoE2Pad could not connect to this game version” (the library
     is loaded, its hooks are not installed), “Restart the game to turn on PoE2Pad” (the copy has the library, but the
     running game has not loaded it) or “Game is running without PoE2Pad”.
4. While the game runs from a copy other than the current one: “Game is running from another copy”, with the path,
   version, build and PoE2Pad state of that copy under it; “Switch to Running Game” makes it the current copy; “Copy
   Path” copies its path.
5. The current copy ([game copies](#game-copies)):
   - the game support status, with the path, version and build of the copy under it;
   - “Install in Game”, “Update in Game” or “Remove from Game”;
   - the “Game Copy” submenu: a row for each copy (“Steam” for a Steam copy, otherwise the app name; under it the path,
     version and build, the PoE2Pad state and “running” for the running copy), the current copy checked; “Add Game
     Copy…” (the chosen app becomes the current copy); “Remove Copy from List”.
6. “Keep Log”, “Show Log”.
7. “Check for Updates…”; under it, the app version is shown in gray.
8. “Quit”.

> [!NOTE]
> macOS 27 does not draw menu item images (`NSMenuItem.image`). So the controller icon is inserted into the title as an
> attachment and painted with the menu text color when drawn.

### Items that do not close the menu

Items that change something in place do not close the menu: toggles, button icons, cursor, language, controller
switching, installation, choosing a game copy, “Switch to Running Game”, “Remove Copy from List”, the update check.
Items that open a window or another app are regular and close the menu, and so is “Copy Path”. Actions of items with a
view of their own also close the menu when a window follows: “Download Version …” (opens the browser), an installation
error and a deleted game copy (before the message window).

How it is done:

- **An item with a view of its own** (`StayOpenItemView`). A regular macOS item always closes the menu; an item with a
  view gets the click itself. The view draws the item's title, checkmark and note, and its highlight with the system
  selection material. A note longer than 300 pt wraps, as a regular item's subtitle does.
- **Checkmark column** (`keepStateColumn`). macOS keeps it only if a regular item has a state, so “Quit” has a blank
  state image as wide as the checkmark.
- **A language change** does not rebuild the menu: the item titles change in place (`fixedTitles`).
- **Main run loop instead of the GCD queue** (`onMain`). While the status item's menu is open, the main GCD queue is
  not served, so the update check result and re-adding the item go through the main run loop in its common modes.
- **Re-adding an item.** An open status item menu takes a new item height only from an item that is inserted into the
  menu again. So when the height changes (a note appears or disappears), the item is re-added.

> [!NOTE]
> Items with a view of their own cannot be chosen with the keyboard, only with the mouse.

## Update check

- **When.** At launch, once a day (from the per-minute installation check, `maintain`) and on “Check for Updates…”
  (`checkUpdate`).
- **How.** The app requests `https://github.com/coperius/PoE2Pad/releases/latest` without following the redirect. The
  redirect address, `releases/tag/v1.2.3`, holds the version of the latest release.
- **Why not the GitHub API.** It allows 60 requests an hour per IP address, and users behind a shared VPN address run
  out of them.

What is shown:

| Case | What is shown |
|---|---|
| a version newer than `CFBundleShortVersionString` is found | the `arrow.up` badge on the icon; the item “Download Version …” opens the release page |
| a check is running (either kind) | “Checking…” under the item; the item is disabled |
| manual check: latest version | “Latest version: …” under the item |
| a manual check failed | the reason under the item, for example “Could not check: GitHub answered 404” |
| automatic check: no new version, or the request failed | nothing |

The result line under the item is cleared once the menu is closed. Without a check, the app version is shown under
the item.

## Installing into the game

### Game copies

The game runs from a Steam copy (started through Steam) or from the copy that the version from pathofexile2.com keeps in
its data folder: started from elsewhere, for example from `/Applications`, it restarts into that copy. The list in
“Game Copy” holds:

1. the copies found automatically: `PathOfExileClient.app` in the Steam game folder, in the main Steam library and in
   the additional ones from `libraryfolders.vdf`, and
   `~/Library/Application Support/Path of Exile 2/Path of Exile 2.app`;
2. the copies added with “Add Game Copy…” or “Switch to Running Game” (the `gameApps` key);
3. the copies PoE2Pad is installed in (`installedApps`);
4. the current copy (`currentGame`).

A copy found automatically or added by hand qualifies only if it contains `Contents/Frameworks/libsteam_api.dylib`.
Installation and removal work on one copy at a time.

- **Current copy.** The game support status, installation and removal act on it. It is the copy chosen in “Game
  Copy”; until one is chosen, the running copy, otherwise the first one found. Installing or removing makes it the
  chosen copy.
- **Running copy.** The app with the identifier `com.GGG.PathOfExile2` that has run for at least 10 seconds and is not
  a temporary copy in `/private/var/folders` (the updater of the version from pathofexile2.com).
- **A copy on a disk that is not connected** (its path is under `/Volumes/<disk>`, and the disk is absent) is shown as
  unavailable and stays in the list.
- **A deleted copy** (the disk is connected, the app is not there) leaves the list: at app launch without a message, on
  an action with it (choosing it, installing, removing) with the message “Game copy not found”.
- **“Remove Copy from List”** removes the current copy, unless it was found automatically or has PoE2Pad installed.
- **Version and build** are read from the game executable: `Info.plist` has `1.0` as the version. The app reads the
  Mach-O header and the `__TEXT,__cstring` section (about 260 KB of 84 MB) and finds there the strings ` tags/1.0.0cc`
  and ` 334594` next to each other: the game joins them into one string with the key `Build`. The build number is the
  same as `CFBundleVersion`; it is not the Steam build ID.

### Installation state

It is determined from the contents of that file:

| File | State |
|---|---|
| no file | the copy is not supported |
| no `local.poe2pad` string | the real Steam API; support is not installed |
| identical to the app's library | installed |
| otherwise | a library from an earlier PoE2Pad version is installed |

### Installation and removal

- **Installation:** the real library is copied to `steam_api_orig/libsteam_api.dylib`, and the PoE2Pad library is put
  in its place. If the PoE2Pad library is already in place but there is no copy of the real one, installation fails
  with an error: the game would not start without the real library.
- **Removal:** the real library is written back to `libsteam_api.dylib`, and the `steam_api_orig` folder is deleted.
- Each file is written to a temporary file and then renamed; the quarantine attribute is removed from the copy.
- **Restoring after a game update.** In the copies where the library was installed through the app (the
  `installedApps` key) and that are in place, the app checks the state at launch and once a minute and installs the
  library again.

> [!IMPORTANT]
> macOS lets only programs with the App Management permission (“Privacy & Security”) change files inside another app.
> The permission is tied to the app's signature, so PoE2Pad is signed with a persistent certificate
> ([build](build.md#signing)).

### Command line

- `PoE2Pad --install`, `PoE2Pad --uninstall`: installation and removal in the current copy without the menu; exit code
  0 means success.
- `POE2PAD_GAME_DIR` sets the `Frameworks` folder of the only copy directly, bypassing the game search, for testing
  installation on a copy. The lists of that test are kept apart, in the `local.poe2pad.test` domain.

## Preferences and the players file

The preferences are in the `local.poe2pad` domain:

| Key | Written by | Meaning |
|---|---|---|
| `startGamepad` | the app (“Controller at Game Start”) | the mode at game start; the library reads it once at load |
| `gamepadMode` | the library | the selected mode `pad_mode`, or mouse if the hooks are not installed; the app shows it while the running game has the hooks installed (the `loaded` file) |
| `glyphType` | the app (“Button Icons”) | 0: from the controller, 1: Xbox, 2: PlayStation |
| `cursorMode` | the app (“Cursor in Controller Mode”) | 0: hide, 1: hide when the mouse is idle for 5 seconds, 2: show ([cursor and mouse](input-mode.md#cursor-and-mouse)) |
| `logging` | the app (“Keep Log”) | keep the library log; off by default |
| `gameApps` | the app (“Add Game Copy…”, “Switch to Running Game”) | the game copies added by hand |
| `installedApps` | the app (“Install in Game”, “Remove from Game”) | the copies the library is installed in; it is restored there after game updates |
| `currentGame` | the app (“Game Copy”, installation) | the current copy |
| `language` | the app (“Language”) | the interface language of the app and the log |
| `swapPlayers` | the app (“Switch Controller”, “Swap Players' Controllers”) | a counter; when it changes, the library moves the player to the next controller or, in co-op, swaps the players' controllers |

PoE2Pad 0.1.2 kept one copy in the `gameApp` and `installed` keys. At the first launch the app moves them to
`gameApps`, `currentGame` and `installedApps` and deletes them.

At game start the library writes the game's pid and whether its hooks are installed (`1` or `0`) to the file
`~/Library/Application Support/PoE2Pad/loaded`. The app shows the mode in the game only if that pid is the running
game's and the hooks are installed: the library file in a copy can be PoE2Pad's while the running game has the original
one loaded.

The library writes the controller models of players 1 and 2 to the file
`~/Library/Application Support/PoE2Pad/players`, one line per player. The app uses them to label the controller rows
“Player 1” and “Player 2”.

- A separate library thread (`players_thread`) writes the file once a second and only on a change.
- The game's main thread only stores the players' controller IDs.
- If the hooks are not installed, the library deletes the file.

## Translations

The strings in `main.swift` are in English and serve as translation keys (`L("…")`). The translations are in
`lang/<code>.lproj/Localizable.strings`; a new string must be added to every translation. The translations of the
library log messages are in the same files ([log](library.md#log)).
