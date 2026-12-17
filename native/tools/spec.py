# What the library needs to find in the game (addresses are for version 1.0.0cc, build 27464856, image base 0x100000000).
FUNCS = {
 "MGR_SINGLETON": 0x1036E24F8, "ALLOC": 0x10331B478, "GET_MODE": 0x1027C5150, "SET_MODE": 0x1027C5074,
 "SETTINGS": 0x102065BA0, "SAVE_PREV": 0x102079B74, "SET_PREF": 0x102079A18, "SETTING_FN": 0x101BBC7B8,
 "TO_PAD_FN": 0x10080E2A4, "TO_KB_FN": 0x10080E468, "PAD_AUTO": 0x10080E250, "PADS": 0x102095C74, "PAD_OF": 0x102096424,
 "PAD_ASSIGN": 0x102096060, "PLAYER_SET_MODE": 0x101C6E148, "INGAME_UPDATE": 0x10193F9F4,
 "SET_UI_SCHEME": 0x10193D828, "PLANNER_GET": 0x101B9CE6C, "PLANNER_TICK": 0x101B9EAC0,
 "INGAME_UPDATE_REST": 0x10193FAC4, "SESS0": 0x101EFA238, "SESS1": 0x101EFA250, "SESS2": 0x101EFA268,
 "SESS3": 0x101EFA270, "SESS4": 0x101EFA278, "SLOT20": 0x100836F54, "SLOT25": 0x10083DD6C,
 "PKT_HANDLE": 0x1031F0224, "PKT_CLASS": 0x1026CC7F0, "SCREENS": 0x100075994,
 "ADD_ITEM": 0x103984B28, "SET_SEL": 0x103985F54, "CFG_GET": 0x102065694, "CFG_SET": 0x1020632B8,
 "TOAST_LISTEN": 0x101A14BFC, "TOAST_THUNK": 0x101A14D28, "MODE_TOAST": 0x101A148C4,
 "PAGE_UPDATE": 0x10127FE4C, "PAGE_LISTEN": 0x101280E10, "ROW_HIDE": 0x10126056C, "SET_VISIBLE": 0x10394C468,
 "LABEL_TEXT": 0x102A1A758,
 # Witness functions: the library does not call them; field offsets are checked against their code (OFFSETS).
 "MGR_LINK": 0x1036E2594, "SESS_CREATE": 0x101ECD3CC, "HUD_SCHEME": 0x103920DD4, "SCREEN_ACTIVE": 0x101F0BB90,
 "SCREENS_DRAW": 0x101F0D2D0, "PAGE_VIS": 0x10127DBF0, "STREAM_READ": 0x1031F0F34, "PKT_LOOP": 0x1031F079C,
 "WORLD_LOOKUP": 0x1000DD9F8, "PANEL_RESET": 0x101945AE0, "PANEL_SELECT": 0x10193670C,
}
# Field offsets of the game objects the library works with: name -> (function, instruction position in it[, guard]).
# The generator reads the value from that game instruction and writes it to sigs_gen.h as OFF_<name>. At load the
# library checks the instruction; on a mismatch it disables the part the guard function belongs to (by default the
# function itself).
OFFSETS = {
 # input system: the controller manager and its "connected" / "disconnected" listener lists
 "INPUT_MANAGER": ("MGR_LINK", 0x10, "MGR_SINGLETON"), "MANAGER_ON": ("MGR_LINK", 0x24, "MGR_SINGLETON"),
 "MANAGER_OFF": ("MGR_LINK", 0x34, "MGR_SINGLETON"),
 # listener list record: the "record size" and "notify" methods (vtable offsets)
 "LISTENER_SIZE": ("SET_MODE", 0x58), "LISTENER_CALL": ("SET_MODE", 0x74), "LISTENER_SESSION": ("SESS4", 0x14),
 # settings object -> configuration
 "SETTINGS_CONFIG": ("SET_PREF", 0x44),
 # input handler -> world screen; the screen's "may the input mode change" method (vtable offset)
 "HANDLER_SCREEN": ("TO_PAD_FN", 0x1C), "SCREEN_CAN_SWITCH": ("TO_PAD_FN", 0x34),
 # session -> player; the player's "set input mode" method (vtable offset) and its byte
 "SESSION_PLAYER": ("SESS_CREATE", 0x18, "PLAYER_SET_MODE"), "PLAYER_SET_MODE_SLOT": ("SESS_CREATE", 0x28, "PLAYER_SET_MODE"),
 "PLAYER_MODE": ("PLAYER_SET_MODE", 0x0),
 # in-game state: scheme check delay, build finished, scheme object; in the scheme object: scheme and "scheme is set"
 "WORLD_UI_TIMER": ("INGAME_UPDATE", 0x20), "WORLD_UI_READY": ("INGAME_UPDATE", 0x4C), "WORLD_HUD": ("INGAME_UPDATE", 0x54),
 "HUD_SCHEME_SET": ("HUD_SCHEME", 0x18, "SLOT20"), "HUD_SCHEME": ("HUD_SCHEME", 0x20, "SLOT20"),
 # player controller handler: "input is not being processed"
 "PLAYER_INPUT_IDLE": ("SLOT20", 0x24),
 # screen stack: active {screen, refcount}, all from bottom to top, the current world
 "SCREENS_ACTIVE": ("SCREEN_ACTIVE", 0x48, "SCREENS"), "SCREENS_ALL": ("SCREENS_DRAW", 0x20, "SCREENS"),
 "SCREENS_WORLD": ("WORLD_LOOKUP", 0x5C, "SCREENS"),
 # dropdown: 16-byte items (begin and end)
 "DROPDOWN_ITEMS": ("ADD_ITEM", 0x38), "DROPDOWN_ITEMS_END": ("ADD_ITEM", 0x34),
 # "Input" options tab: row container; rows (index and "present" flag); elements and controller sections
 "PAGE_ROWS": ("PAGE_VIS", 0x2C, "PAGE_UPDATE"),
 "PAGE_ROW_KEYS_RESET": ("PAGE_VIS", 0x30, "PAGE_UPDATE"), "PAGE_ROW_KEYS_RESET_HAS": ("PAGE_VIS", 0x24, "PAGE_UPDATE"),
 "PAGE_ROW_KEYS_HINT": ("PAGE_VIS", 0x44, "PAGE_UPDATE"), "PAGE_ROW_KEYS_HINT_HAS": ("PAGE_VIS", 0x38, "PAGE_UPDATE"),
 "PAGE_ROW_AIM": ("PAGE_VIS", 0x110, "PAGE_UPDATE"), "PAGE_ROW_AIM_HAS": ("PAGE_VIS", 0x104, "PAGE_UPDATE"),
 "PAGE_ROW_CURSOR": ("PAGE_VIS", 0x124, "PAGE_UPDATE"), "PAGE_ROW_CURSOR_HAS": ("PAGE_VIS", 0x118, "PAGE_UPDATE"),
 "PAGE_AIM_LIST": ("PAGE_VIS", 0x6C, "PAGE_UPDATE"), "PAGE_KEYS_TABLE": ("PAGE_VIS", 0x18, "PAGE_UPDATE"),
 "PAGE_PAD_A": ("PAGE_VIS", 0x4C, "PAGE_UPDATE"), "PAGE_PAD_B": ("PAGE_VIS", 0x5C, "PAGE_UPDATE"),
 "PAGE_PAD_SECTIONS": ("PAGE_VIS", 0x7C, "PAGE_UPDATE"), "PAGE_PAD_SECTIONS_END": ("PAGE_VIS", 0x80, "PAGE_UPDATE"),
 # packet receive stream: start, available, read offset, ring, "not enough data", last packet
 # number; the stream inside the parse error object
 "STREAM_START": ("STREAM_READ", 0xA8, "PKT_HANDLE"), "STREAM_AVAIL": ("STREAM_READ", 0x5C, "PKT_HANDLE"),
 "STREAM_READ_POS": ("STREAM_READ", 0x40, "PKT_HANDLE"), "STREAM_RING": ("STREAM_READ", 0x4C, "PKT_HANDLE"),
 "STREAM_RING_END": ("STREAM_READ", 0x48, "PKT_HANDLE"), "STREAM_WAIT": ("STREAM_READ", 0x18, "PKT_HANDLE"),
 "STREAM_LAST_PID": ("PKT_LOOP", 0x164, "PKT_HANDLE"),
 "PARSE_ERROR_STREAM": ("STREAM_READ", 0x160, "PKT_HANDLE"),
 # in-game state -> world panel (recreated with each area); in the panel: the current object (atomic pointer), its
 # number and the mutex the game writes them under
 "WORLD_PANEL": ("PANEL_RESET", 0x0), "PANEL_SEL": ("PANEL_RESET", 0x10), "PANEL_SEL_ID": ("PANEL_RESET", 0xC),
 "PANEL_LOCK": ("PANEL_SELECT", 0xA0, "PANEL_RESET"),
}
# Call sites, as return addresses: the calls of the input handler's [10] (world, login, character selection) and
# places in the options code.
SITES = {"INGAME_SITE": 0x101941DB0, "LOGIN_SITE": 0x101F13E94, "SELECT_SITE": 0x101A130FC, "OPT_PADS_SITE": 0x10127A9B8,
         "OPT_SEL_BUILD": 0x101277DA8, "OPT_SEL_REFRESH": 0x101280F94,
         "OPT_ACCEPT_SITE": 0x10128D058}
# Vtables: name -> (base, {slot: function name}).
VTABLES = {
 "HANDLER_VT": (0x1049725E0, {0: "SETTING_FN", 10: "TO_PAD_FN", 11: "TO_KB_FN", 13: "PAD_AUTO"}),
 "SESS_LISTENER_VT": (0x104C5EF50, {0: "SESS0", 1: "SESS1", 2: "SESS2", 3: "SESS3", 4: "SESS4"}),
 "INGAME_VT": (0x104C00C00, {2: "INGAME_UPDATE"}),
 "PKT_HANDLER_VT": (0x104CA7648, {2: "PKT_HANDLE", 3: "PKT_CLASS"}),
 "PLAYER_VT": (0x104972B40, {20: "SLOT20", 25: "SLOT25"}),
 "DROPDOWN_VT": (0x104D58D68, {174: "ADD_ITEM", 196: "SET_SEL"}),
 "TOAST_VT": (0x104C04700, {-3: "TOAST_LISTEN", 0: "TOAST_THUNK"}),
 "OPT_PAGE_VT": (0x104B14DA8, {45: "PAGE_UPDATE", 169: "PAGE_LISTEN"}),
}
# Controller manager stubs (slots 3..12 of MGR_VT).
MGR_VT = 0x104D48588
MGR_STUBS = [0x1036E271C, 0x1036E2720, 0x1036E2724, 0x1036E2728, 0x1036E272C, 0x1036E2730, 0x1036E2734, 0x1036E2740, 0x1036E2748, 0x1036E2750]
