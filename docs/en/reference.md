# Reference

[← Contents](README.md) · [Русский](../ru/reference.md)

Tables for working with the code and updating for a new build: which slots are hooked, how to recognize each target in
a disassembler, and which fields of game objects the library reads.

## Hooks

| Vtable | Slots | Hook | Purpose | Part |
|---|---|---|---|---|
| controller manager `MGR_VT` | 3–12 | `m_update`, `m_devices`, `m_connected`, `m_caps`, `m_state`; the rest get an empty function | the game sees the controllers ([manager](controllers.md#controller-manager)) | core |
| input handler `HANDLER_VT` | 0, 10, 11 | `h_setting`, `h_to_pad`, `h_to_kb` | choice in the options, mode switching ([switching](input-mode.md#mode-switching)) | core |
| input handler `HANDLER_VT` | 13 | `h_pad_auto` | mode switching in the world in co-op ([co-op](controllers.md#enabling-step-in-co-op)) | core |
| session listener `SESS_LISTENER_VT` | 0, 1, 4 (2 and 3 are only checked) | `h_sess_dtor`, `h_sess_ddtor`, `h_sess_notify` | the current world session ([entering the world](input-mode.md#entering-the-world-and-changing-areas)) | core |
| in-game state `INGAME_VT` | 2 | `h_ingame_update` | the controller UI scheme ([world UI](input-mode.md#world-ui)) | core |
| player controller handler `PLAYER_VT` | 20, 25 | `h_slot20`, `h_slot25` | skills without the breakpoint ([skills](input-mode.md#skills)) | core |
| incoming packet parser `PKT_HANDLER_VT` | 2 | `h_pkt_handle` | logging the number of an unparsed packet ([parse errors](library.md#packet-parse-errors)) | network |
| dropdown `DROPDOWN_VT` (all that are found) | 174, 196 | `h_add_item`, `h_set_sel` | the “Controller” item ([game options](game-options.md#the-controller-item)) | core |
| “Input” tab `OPT_PAGE_VT` | 45 | `h_page_update` | controller settings on the tab ([the “Input” tab](game-options.md#the-input-tab)) | core |
| world UI `TOAST_VT` | 0 | `h_toast` | the input mode message ([message](game-options.md#the-input-mode-message)) | separate |
| — (hardware breakpoint on `MODE_READ_ELSE`) | — | `mrb_handle` | the “Controller” setting reads as the controller ([correcting the read](input-mode.md#correcting-the-read)) | separate |

## Targets

How to recognize a target in the disassembly of a new build when its signature did not find it.

| Name | What it is | How to recognize it |
|---|---|---|
| `MGR_SINGLETON` | the input system | returns a single global object; short thunks into the manager methods are called through it |
| `ALLOC` | the game's memory allocator | allocation `(tag, size, alignment, 0, 1)`; one of the most called functions |
| `GET_MODE`, `SET_MODE` | the input mode | reads a byte (four instructions with `RET`); writes the same byte and walks the listeners |
| `SETTINGS` | the settings object | returns the single settings object; called before any setting is read |
| `SAVE_PREV`, `SET_PREF` | writing the mode to the setting | write `last_selected_KBM_input_mode` and `user_input_mode` using a table of five mode strings |
| `MODE_READ` | reading the mode from the setting | reads `GENERAL/user_input_mode` with `CFG_GET` and compares the value with `none`, `mouse_and_keyboard`, `gamepad`, `touch` and `wasd` (the length first, then the characters), but uses the result only for `mouse_and_keyboard` and `wasd`; the other values reach a `BL` whose result is dropped, followed by `mov w19, #1` |
| `SETTING_FN`, `TO_PAD_FN`, `TO_KB_FN` | the input handler | `HANDLER_VT[0]`, `[10]`, `[11]`; they call `SET_MODE` |
| `PAD_AUTO` | automatic assignment of player 1's controller | `HANDLER_VT[13]`; the world calls it every frame before `[10]` |
| `PADS`, `PAD_OF`, `PAD_ASSIGN` | controller assignment | the single assignments object and two functions that take it as the first argument |
| `PLAYER_SET_MODE` | the player's input mode | a single byte store; called from `SESS_CREATE` with the value of `GET_MODE` |
| `INGAME_UPDATE`, `INGAME_UPDATE_REST` | the in-game update | `INGAME_VT[2]`: decrements the check timer, calls `SET_UI_SCHEME`, and at the end calls the scheduler and jumps to the rest |
| `SET_UI_SCHEME`, `PLANNER_GET`, `PLANNER_TICK` | the scheme build, the build scheduler | called from `INGAME_UPDATE` |
| `SESS0`…`SESS4` | the session listener | slots 0–4 of `SESS_LISTENER_VT`; `[4]` builds packet 539 |
| `SLOT20`, `SLOT25` | player input, action execution | `PLAYER_VT[20]`, `[25]` |
| `PKT_HANDLE`, `PKT_CLASS` | the incoming packet parser | `PKT_HANDLER_VT[2]`, `[3]` |
| `SCREENS` | the screen stack | returns a `shared_ptr` to the screen stack through `x8` |
| `ADD_ITEM`, `SET_SEL` | the dropdown | `DROPDOWN_VT[174]` adds an item, `[196]` selects one |
| `LABEL_TEXT` | a ClientStrings string by number | called while the “Input Method” list is built, with the numbers of the mode labels |
| `CFG_GET`, `CFG_SET` | reading and writing the configuration | `(configuration, section, length, key, length[, value, length])` |
| `PAGE_UPDATE`, `PAGE_LISTEN`, `PAGE_VIS` | the “Input” tab | `OPT_PAGE_VT[45]`, `[169]`; `PAGE_VIS` sets the visibility by input mode |
| `ROW_HIDE`, `SET_VISIBLE` | visibility of rows and elements | called from `PAGE_VIS` |
| `TOAST_LISTEN`, `TOAST_THUNK`, `MODE_TOAST` | the input mode message | the settings listener in the world UI, its thunk (`TOAST_VT[0]`) and the function that shows the `GameInputModeChanged` string |
| `MGR_LINK`, `SESS_CREATE`, `HUD_SCHEME`, `SCREEN_ACTIVE`, `SCREENS_DRAW`, `WORLD_LOOKUP`, `STREAM_READ`, `PKT_LOOP`, `PANEL_RESET`, `PANEL_SELECT` | offset witnesses | linking the manager to the input system, session creation, reading the UI scheme, screen stack methods, getting the world from the screen stack, reading from the receive stream, the packet parse loop, resetting and selecting the world panel's object |

### Call sites

| Name | What it is |
|---|---|
| `INGAME_SITE`, `LOGIN_SITE`, `SELECT_SITE` | the calls of `HANDLER_VT[10]` in the world, on the login screen and on character selection |
| `OPT_PADS_SITE` | the device list request made while the “Input” tab is built |
| `OPT_SEL_BUILD`, `OPT_SEL_REFRESH` | selecting the list item from the setting |
| `OPT_ACCEPT_SITE` | the call of `SET_PREF` in the accept function |
| `MODE_READ_ELSE` | in `MODE_READ`, the call made for a value it does not recognize (`gamepad` included); the breakpoint goes on it |

### Label string numbers

The signatures do not check the ClientStrings numbers of `GameInputTypeGamepad` and `GameInputTypeWASD` (`LABEL_PAD`,
`LABEL_WASD` in `gamepad.m`).

> [!WARNING]
> If the numbers change, the “Controller” item gets a wrong label or is not added. Step 5 of the
> [in-game check](game-update.md#in-game-check) shows this.

## Offsets

| Object | Fields (`OFF_…`) | Witness | Disables |
|---|---|---|---|
| input system, manager | `INPUT_MANAGER`, `MANAGER_ON`, `MANAGER_OFF` | `MGR_LINK` | core |
| listener list record | `LISTENER_SIZE`, `LISTENER_CALL`, `LISTENER_SESSION` | `SET_MODE`, `SESS4` | core |
| settings object | `SETTINGS_CONFIG` | `SET_PREF` | core |
| input handler, world screen | `HANDLER_SCREEN`, `SCREEN_CAN_SWITCH` | `TO_PAD_FN` | core |
| session, player | `SESSION_PLAYER`, `PLAYER_SET_MODE_SLOT`, `PLAYER_MODE` | `SESS_CREATE`, `PLAYER_SET_MODE` | core |
| in-game state | `WORLD_UI_TIMER`, `WORLD_UI_READY`, `WORLD_HUD` | `INGAME_UPDATE` | core |
| screen stack | `SCREENS_ACTIVE`, `SCREENS_ALL`, `SCREENS_WORLD` | `SCREEN_ACTIVE`, `SCREENS_DRAW`, `WORLD_LOOKUP` | core |
| scheme object, player handler | `HUD_SCHEME`, `HUD_SCHEME_SET`, `PLAYER_INPUT_IDLE` | `HUD_SCHEME`, `SLOT20` | core |
| dropdown | `DROPDOWN_ITEMS`, `DROPDOWN_ITEMS_END` | `ADD_ITEM` | core |
| “Input” tab | `PAGE_ROWS`, `PAGE_ROW_*`, `PAGE_AIM_LIST`, `PAGE_KEYS_TABLE`, `PAGE_PAD_*` | `PAGE_VIS` | core |
| receive stream | `STREAM_*`, `PARSE_ERROR_STREAM` | `STREAM_READ`, `PKT_LOOP` | network |
| world panel | `WORLD_PANEL`, `PANEL_SEL`, `PANEL_SEL_ID`, `PANEL_LOCK` | `PANEL_RESET`, `PANEL_SELECT` | [the panel fix](input-mode.md#world-panel) |

The other numbers in the code are listed in [constraints](library.md#constraints).
