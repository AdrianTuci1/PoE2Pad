# Game options

[← Contents](README.md) · [Русский](../ru/game-options.md)

How the “Controller” item appears in the game options, why it is selected correctly, how “Save” and “Cancel” work,
and how the “Input” tab shows the controller settings. All of this is in the core ([parts](library.md#parts)), except
the input mode message, which is enabled separately.

## The “Controller” item

On the Mac the set of input modes is hard-coded in the “Input” options tab: mouse and WASD only. The tab adds the items
of the “Input Method” list with method 174 of the dropdown.

- After the WASD item, `h_add_item` adds, with the same method, an item with value 2.
- The label comes from the game's string table (ClientStrings): the `GameInputTypeGamepad` string.
- Subclasses of the dropdown use the same functions in slots 174 and 196, so the slots are hooked in every vtable that
  is found.

## Selection in the list

The game selects the item from the setting in two places, when the list is built and when the settings change, and
because of the mode reader it selects mouse unless the read is corrected
([correcting the read](input-mode.md#correcting-the-read)). In these two places (`OPT_SEL_BUILD`, `OPT_SEL_REFRESH`)
`h_set_sel` selects “Controller” while the setting holds it. A selection made by the player is left alone.

## Availability of the item

If the manager reports no controllers, the game disables the item and shows the hint “No supported game controllers
were detected, please connect a supported device to enable this input method.” (the
`OptionsGameInputModeNoDetectedGamepads` string).

For this request (`OPT_PADS_SITE`) `m_devices` reports every physically connected controller in mouse mode, and the
same ones as the game in controller mode
([which controllers the game sees](controllers.md#which-controllers-the-game-sees)).

## The player's choice

When the player picks an item, the list writes the mode to the setting, the configuration notifies its listeners, and
`h_setting` is called. It reads the value as stored:

| Selected | `pad_mode` | `kb_mode` |
|---|---|---|
| “Controller” | enabled | from `last_selected_KBM_input_mode` |
| mouse or WASD | disabled | the selected mode |

The switch itself is done by `h_to_pad` in the following frames ([mode switching](input-mode.md#mode-switching)).

`h_setting` skips the game's reaction to the mode change if “Controller” is selected or the game is currently on the
controller: the reaction would switch the mode at once, bypassing the
[switching conditions](input-mode.md#switching-conditions), and for “Controller” chosen while the game is not on the
controller it would set mouse, because the read is not corrected then.

## “Save” and “Cancel”

### How it works in the game

- When the options panel opens, it takes a snapshot of the configuration; while the values differ from the snapshot,
  it shows the “Save” and “Cancel” buttons.
- “Cancel” restores the values from the snapshot; `h_setting` gets the notification and switches the mode.
- The accept function (called by the “Save” button and by saving on exit) takes a new snapshot, then writes the input
  mode again by calling `SET_PREF` with the result of the mode reader, then saves the configuration to disk and compares
  it with the snapshot. If the setting holds “Controller”, the result is “Controller” with the corrected read (the
  setting does not change, and nothing is notified) and mouse without it.

If the result is mouse, without intervention it would be written to disk, and `h_setting`, notified of it, would turn
controller mode off. Besides, the values would differ from the snapshot, the buttons would stay on screen, and on exit
the game would ask about saving again.

### What the library does

`h_setting` recognizes these writes by the call chain (`in_accept` looks for the `OPT_ACCEPT_SITE` address in it).
Inside their notifications, before the save and the comparison, it restores the previous values with `CFG_SET`:

1. first `user_input_mode`;
2. then, in the next notification, `last_selected_KBM_input_mode`.

The configuration's notification loop allows such a nested write.

## The “Input” tab

One game function (`PAGE_VIS`) decides what is visible on the tab:

| Mode | What is visible |
|---|---|
| mouse and WASD | the aim mode, cursor tracking, the key bindings table |
| controller | the “Controller #1” and “Controller #2” sections (the `OptionsSectionTitleGamepad` string) with the “Controller Deadzone Size”, “Item Snapping” and “Navigation Speed” settings |

The controller branch exists in the client, but because of the mode reader it is taken only while the read is corrected.
`h_page_update`, the hook on the tab's per-frame update, sets the visibility to that of the controller branch while the
setting holds controller. It uses the same game functions (`SET_VISIBLE`, `ROW_HIDE`). They do nothing if an element is
already in the required state, so with the corrected read the hook and the game's branch agree.

## The input mode message

The message “Input method set to …” is shown by a settings listener in the world UI.

- For the controller, `h_toast` shows it itself (`MODE_TOAST` with mode 2).
- When the options are accepted, the message is not shown: the mode does not change there.
- If the message's targets are not found, the hook is not installed, and the game's message names the mouse when the
  controller turns on.

## Game start

If the mode at game start is mouse but the game setting still holds “Controller” from the previous run, the first call
of `h_to_pad` writes mouse to the setting. Otherwise the list would show “Controller” with the mode disabled.
