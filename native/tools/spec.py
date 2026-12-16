# What the library needs to find in the game (addresses are for build 27404403, image base 0x100000000).
FUNCS = {
 "MGR_SINGLETON": 0x1036E2EC4, "ALLOC": 0x10331BEAC, "GET_MODE": 0x1027C6158, "SET_MODE": 0x1027C607C,
 "SETTINGS": 0x102067108, "SAVE_PREV": 0x10207B0DC, "SET_PREF": 0x10207AF80, "SETTING_FN": 0x101BBE1FC,
 "TO_PAD_FN": 0x10081467C, "TO_KB_FN": 0x100814840, "PAD_AUTO": 0x100814628, "PADS": 0x1020971DC, "PAD_OF": 0x10209798C,
 "PAD_ASSIGN": 0x1020975C8, "PLAYER_SET_MODE": 0x101C6FBB8, "INGAME_UPDATE": 0x1019414E0,
 "SET_UI_SCHEME": 0x10193F314, "PLANNER_GET": 0x101B9E8B0, "PLANNER_TICK": 0x101BA0504,
 "INGAME_UPDATE_REST": 0x1019415B0, "SESS0": 0x101EFB7AC, "SESS1": 0x101EFB7C4, "SESS2": 0x101EFB7DC,
 "SESS3": 0x101EFB7E4, "SESS4": 0x101EFB7EC, "SLOT20": 0x10083D338, "SLOT25": 0x100844134,
 "PKT_HANDLE": 0x1031F0D70, "PKT_CLASS": 0x1026CD8C4, "SCREENS": 0x10007DE34,
 "ADD_ITEM": 0x10398538C, "SET_SEL": 0x1039867B8, "CFG_GET": 0x102066BFC, "CFG_SET": 0x102064820,
 "TOAST_LISTEN": 0x101A16688, "TOAST_THUNK": 0x101A167B4, "MODE_TOAST": 0x101A16350,
 "PAGE_UPDATE": 0x1012823FC, "PAGE_LISTEN": 0x1012833C0, "ROW_HIDE": 0x101262B1C, "SET_VISIBLE": 0x10394CCCC,
 "LABEL_TEXT": 0x102A1B468,
 # Witness functions: the library does not call them; field offsets are checked against their code (OFFSETS).
 "MGR_LINK": 0x1036E2F60, "SESS_CREATE": 0x101ECE940, "HUD_SCHEME": 0x103921788, "SCREEN_ACTIVE": 0x101F0D104,
 "SCREENS_DRAW": 0x101F0E844, "PAGE_VIS": 0x1012801A0, "STREAM_READ": 0x1031F1A80, "PKT_LOOP": 0x1031F12E8,
 "WORLD_LOOKUP": 0x1000E5DA4, "PANEL_RESET": 0x1019475CC, "PANEL_SELECT": 0x1019381F8,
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
SITES = {"INGAME_SITE": 0x10194389C, "LOGIN_SITE": 0x101F153FC, "SELECT_SITE": 0x101A14B88, "OPT_PADS_SITE": 0x10127CF68,
         "OPT_SEL_BUILD": 0x10127A358, "OPT_SEL_REFRESH": 0x101283544,
         "OPT_ACCEPT_SITE": 0x10128F608}
# Vtables: name -> (base, {slot: function name}).
VTABLES = {
 "HANDLER_VT": (0x104972A08, {0: "SETTING_FN", 10: "TO_PAD_FN", 11: "TO_KB_FN", 13: "PAD_AUTO"}),
 "SESS_LISTENER_VT": (0x104C5E398, {0: "SESS0", 1: "SESS1", 2: "SESS2", 3: "SESS3", 4: "SESS4"}),
 "INGAME_VT": (0x104C00048, {2: "INGAME_UPDATE"}),
 "PKT_HANDLER_VT": (0x104CA6A50, {2: "PKT_HANDLE", 3: "PKT_CLASS"}),
 "PLAYER_VT": (0x104972F68, {20: "SLOT20", 25: "SLOT25"}),
 "DROPDOWN_VT": (0x104D58108, {174: "ADD_ITEM", 196: "SET_SEL"}),
 "TOAST_VT": (0x104C03B48, {-3: "TOAST_LISTEN", 0: "TOAST_THUNK"}),
 "OPT_PAGE_VT": (0x104B14428, {45: "PAGE_UPDATE", 169: "PAGE_LISTEN"}),
}
# Controller manager stubs (slots 3..12 of MGR_VT).
MGR_VT = 0x104D47970
MGR_STUBS = [0x1036E30E8, 0x1036E30EC, 0x1036E30F0, 0x1036E30F4, 0x1036E30F8, 0x1036E30FC, 0x1036E3100, 0x1036E310C, 0x1036E3114, 0x1036E311C]
