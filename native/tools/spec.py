# What the library needs to find in the game (addresses are for version 1.0.0cc, build 27491293, image base 0x100000000).
FUNCS = {
 "MGR_SINGLETON": 0x1036E247C, "ALLOC": 0x10331B3FC, "GET_MODE": 0x1027C50D4, "SET_MODE": 0x1027C4FF8,
 "SETTINGS": 0x102065B24, "SAVE_PREV": 0x102079AF8, "SET_PREF": 0x10207999C, "SETTING_FN": 0x101BBC73C,
 "TO_PAD_FN": 0x10080E240, "TO_KB_FN": 0x10080E404, "PAD_AUTO": 0x10080E1EC, "PADS": 0x102095BF8, "PAD_OF": 0x1020963A8,
 "PAD_ASSIGN": 0x102095FE4, "PLAYER_SET_MODE": 0x101C6E0CC, "INGAME_UPDATE": 0x10193F978,
 "SET_UI_SCHEME": 0x10193D7AC, "PLANNER_GET": 0x101B9CDF0, "PLANNER_TICK": 0x101B9EA44,
 "INGAME_UPDATE_REST": 0x10193FA48, "SESS0": 0x101EFA1BC, "SESS1": 0x101EFA1D4, "SESS2": 0x101EFA1EC,
 "SESS3": 0x101EFA1F4, "SESS4": 0x101EFA1FC, "SLOT20": 0x100836EF0, "SLOT25": 0x10083DD08,
 "PKT_HANDLE": 0x1031F01A8, "PKT_CLASS": 0x1026CC774, "SCREENS": 0x1000758B4,
 "ADD_ITEM": 0x103984AAC, "SET_SEL": 0x103985ED8, "CFG_GET": 0x102065618, "CFG_SET": 0x10206323C,
 "TOAST_LISTEN": 0x101A14B80, "TOAST_THUNK": 0x101A14CAC, "MODE_TOAST": 0x101A14848,
 "PAGE_UPDATE": 0x10127FDC4, "PAGE_LISTEN": 0x101280D88, "ROW_HIDE": 0x1012604E4, "SET_VISIBLE": 0x10394C3EC,
 "LABEL_TEXT": 0x102A1A6DC,
 # Reads the input mode from the setting (GENERAL/user_input_mode); the Mac build reads "gamepad" as 1 (mouse).
 "MODE_READ": 0x102079764,
 # Witness functions: the library does not call them; field offsets are checked against their code (OFFSETS).
 "MGR_LINK": 0x1036E2518, "SESS_CREATE": 0x101ECD350, "HUD_SCHEME": 0x103920D58, "SCREEN_ACTIVE": 0x101F0BB14,
 "SCREENS_DRAW": 0x101F0D254, "PAGE_VIS": 0x10127DB68, "STREAM_READ": 0x1031F0EB8, "PKT_LOOP": 0x1031F0720,
 "WORLD_LOOKUP": 0x1000DD918, "PANEL_RESET": 0x101945A64, "PANEL_SELECT": 0x101936690,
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
# places in the options code; in MODE_READ, the call made for a value it does not recognise ("gamepad" among them),
# after which it settles on 1: the breakpoint of the mode read goes on that call.
SITES = {"INGAME_SITE": 0x101941D34, "LOGIN_SITE": 0x101F13E18, "SELECT_SITE": 0x101A13080, "OPT_PADS_SITE": 0x10127A930,
         "OPT_SEL_BUILD": 0x101277D20, "OPT_SEL_REFRESH": 0x101280F0C,
         "OPT_ACCEPT_SITE": 0x10128CFD0, "MODE_READ_ELSE": 0x1020798E4}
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
MGR_STUBS = [0x1036E26A0, 0x1036E26A4, 0x1036E26A8, 0x1036E26AC, 0x1036E26B0, 0x1036E26B4, 0x1036E26B8, 0x1036E26C4, 0x1036E26CC, 0x1036E26D4]
