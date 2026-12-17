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
| `questionmark` | the game is not found |
| `arrow.up` | a newer PoE2Pad version is available (shown only when the game needs no action) |

The menu and the icon are refreshed when the menu opens, when the mode changes and once a minute, together with the
installation check.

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
3. “Controller at Game Start”, “In game now: …”, “Button Icons”, “Cursor in Controller Mode”, “Language”.
4. Game support status and “Install in Game”, “Update in Game” or “Remove from Game”; “Choose Game…”.
5. “Keep Log”, “Show Log”.
6. “Check for Updates…”; under it, the app version is shown in gray.
7. “Quit”.

> [!NOTE]
> macOS 27 does not draw menu item images (`NSMenuItem.image`). So the controller icon is inserted into the title as an
> attachment and painted with the menu text color when drawn.

### Items that do not close the menu

Items that change something in place do not close the menu: toggles, button icons, cursor, language, controller
switching, installation, the update check. Items that open a window or another app are regular and close the menu.
Two actions of items with a view of their own also close the menu: “Download Version …” (opens the browser) and an
installation error (before the message window).

How it is done:

- **An item with a view of its own** (`StayOpenItemView`). A regular macOS item always closes the menu; an item with a
  view gets the click itself. The view draws the item's title, checkmark and note, and its highlight with the system
  selection material.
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

### Finding the game

The game is searched for in this order:

1. the app chosen manually (“Choose Game…”);
2. `PathOfExileClient.app` in the Steam game folder, in the main Steam library and in the additional ones from
   `libraryfolders.vdf`;
3. the app with the identifier `com.GGG.PathOfExile2` (the version from the game's website).

An app qualifies only if it contains `Contents/Frameworks/libsteam_api.dylib`.

### Installation state

It is determined from the contents of that file:

| File | State |
|---|---|
| no file | the game is not found |
| no `local.poe2pad` string | the real Steam API; support is not installed |
| identical to the app's library | installed |
| otherwise | a library from an earlier PoE2Pad version is installed |

### Installation and removal

- **Installation:** the real library is copied to `steam_api_orig/libsteam_api.dylib`, and the PoE2Pad library is put
  in its place. If the PoE2Pad library is already in place but there is no copy of the real one, installation fails
  with an error: the game would not start without the real library.
- **Removal:** the real library is written back to `libsteam_api.dylib`, and the `steam_api_orig` folder is deleted.
- Each file is written to a temporary file and then renamed; the quarantine attribute is removed from the copy.
- **Restoring after a game update.** If the library was installed through the app (the `installed` key), the app
  checks the state at launch and once a minute and installs the library again.

> [!IMPORTANT]
> macOS lets only programs with the App Management permission (“Privacy & Security”) change files inside another app.
> The permission is tied to the app's signature, so PoE2Pad is signed with a persistent certificate
> ([build](build.md#signing)).

### Command line

- `PoE2Pad --install`, `PoE2Pad --uninstall`: installation and removal without the menu; exit code 0 means success.
- `POE2PAD_GAME_DIR` sets the `Frameworks` folder directly, bypassing the game search, for testing installation on a
  copy.

## Preferences and the players file

The preferences are in the `local.poe2pad` domain:

| Key | Written by | Meaning |
|---|---|---|
| `startGamepad` | the app (“Controller at Game Start”) | the mode at game start; the library reads it once at load |
| `gamepadMode` | the library | the selected mode `pad_mode`, or mouse if the hooks are not installed; the app shows it while the game is running with the library installed |
| `glyphType` | the app (“Button Icons”) | 0: from the controller, 1: Xbox, 2: PlayStation |
| `cursorMode` | the app (“Cursor in Controller Mode”) | 0: hide, 1: hide when the mouse is idle for 5 seconds, 2: show ([cursor and mouse](input-mode.md#cursor-and-mouse)) |
| `logging` | the app (“Keep Log”) | keep the library log; off by default |
| `installed` | the app | the library has been installed; restore it after game updates |
| `gameApp` | the app (“Choose Game…”) | the game app chosen manually |
| `language` | the app (“Language”) | the interface language of the app and the log |
| `swapPlayers` | the app (“Switch Controller”, “Swap Players' Controllers”) | a counter; when it changes, the library moves the player to the next controller or, in co-op, swaps the players' controllers |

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
