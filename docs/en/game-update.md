# New game version

[← Contents](README.md) · [Русский](../ru/game-update.md)

Code that merely moves in a new build breaks nothing: the targets are searched for again on every launch. The project
needs an update when the functions themselves, the vtables or the object layouts have changed.

## How targets are found

`spec.py` describes the targets by their addresses in the reference build, the game build it was written for; its
version and build number are in the first line of the file.

1. `gen_sigs.py` reads the executable of that build, generates the signatures and writes them to `sigs_gen.h`.
2. When the library loads, `resolver.h` uses them to find the targets in the installed game.

| What | How it is found |
|---|---|
| A function with a unique start (method 0 in the generator output) | The signature is up to the first 32 instructions, with the address-dependent parts masked (`ADRP`, branches, literals); field offsets are not masked. In the reference build the whole signature is unique. At load the candidates are the places that match the first part of the signature (`nmin`): at least 8 instructions (the whole function if it is shorter) and one more than any other place in the reference build matches in a row. Of them, the one that matches the most instructions in a row is taken if it is the only one. So a function is still found when it changes beyond the first part, or when the game gains a function with the same start, and a place that only resembles it is not taken for it. |
| A function found through a call (method 1) | The target of the `BL`/`B` at a known position in another function that has a unique signature and calls the wanted one. The generator picks this function, the anchor, by itself and names it `ANCHOR_<address>`. The branch target is checked against the first part of a signature (`nmin`). |
| A function from a vtable (method 3) | The value of a slot of a found vtable; the slot target is checked against the first part of a signature (`nmin`). |
| A vtable | Pointers to the found functions in the given slots, in `__DATA_CONST` and `__DATA`. A slot number can be negative (`TOAST_VT` is found by a function three slots before its start). For `DROPDOWN_VT` all matching vtables are taken (up to 8); for the others there must be exactly one match. |
| The manager stubs | Ten consecutive pointers with the same distances between the targets and the same target code. |
| A call site (`SITES`) | The function that contains the call is found. The site is described by the instructions before the return address, the call included: 8 to 16 of them, masked as in a signature; for a `BL` to a known function the target is checked too. At load they are searched for from the start of the function up to twice its size in the reference build, and there must be one match. Without it, any return address inside the function is accepted; for `MODE_READ_ELSE` it is not, and the breakpoint is not set. |
| The `SET_MODE` listener list | From the code of `SET_MODE`: the second `ADRP`+`ADD` pair. |

> [!NOTE]
> For a `BL` instruction at a call site only the opcode is compared: its target is relative to the instruction itself
> and changes whenever the caller and the callee move apart.

The generator needs only Python 3. It takes function boundaries from `LC_FUNCTION_STARTS` of the executable, calls
from the branches in `__text`, and vtable slots from the data, taking the `LC_DYLD_CHAINED_FIXUPS` pointer format into
account.

## Field offsets

The library reads and writes fields of game objects: the configuration pointer in the settings object, the “build
finished” flag in the in-game state, the fields of the receive stream, and others. If an object layout changes in a
new build, an access at the old offset corrupts memory.

So the offsets in `OFFSETS` are not written in the code as numbers: each one is tied to a game instruction that accesses
the same field. The few layout numbers left in the code are listed in [constraints](library.md#constraints).

<p align="center">
  <img src="../img/offsets.en.svg" alt="How field offsets are determined">
</p>

*The path of an offset from `spec.py` to the check at library load.*

### Description in `spec.py`

Offsets are described in `OFFSETS`: name → (function from `FUNCS`, position of the instruction in it [, function whose
part to disable]).

Example: `"SETTINGS_CONFIG": ("SET_PREF", 0x44)`: at `+0x44` in `SET_PREF` there is `ldr x0, [x19, #0x4d0]`, which
reads the configuration pointer.

If a field is read by a function that the library does not call, the function is still added to `FUNCS` and found by
signature like the others. Such functions are called witnesses: `MGR_LINK`, `PAGE_VIS`, `STREAM_READ` and others
([reference](reference.md#targets)).

### Generator

- Decodes the instruction (`LDR`/`STR`, `LDP`/`STP`, `LDUR`/`STUR`, `ADD`), writes the value as `#define OFF_<name>`
  and the instruction itself into the `OFFCHK` table, together with the ones before it, masked like a signature: from 4
  to 8, as many as make the description unique in the function.
- If the value differs from the previous header, prints `offset X: was …, now …`.
- If the old position holds a different instruction, looks in the function for the same instruction with any offset,
  suggests its position and does not write the header.

### Check at load

`res_check_offsets` looks for each instruction at its old position, and if it is not there, in the function together
with the ones before it (the end of the function comes from `LC_FUNCTION_STARTS`); this description must be found
once. So an instruction is found when code is added before it; an instruction with fewer than three others before it in
the function counts only in its old position. The field offset is part of the instruction word, so a
change of the object layout changes it. If the instruction is not found, or the witness function itself is not found,
the log gets `search: offset …`, and the function given as the third element (by default the witness itself) is
treated as not found, which disables its part.

> [!IMPORTANT]
> The generator does not check what a field means. After a “was …, now …” message, confirm from the code of the
> witness function that the instruction accesses the same field, and run the [in-game check](#in-game-check).

## Update procedure

1. **Build and install the current version:** `./build.sh install`. Turn on “Keep Log” in the PoE2Pad menu, start the game, wait for
   the login screen and quit.

   The search can also be checked without the game. `native/tools/res_check.c` lays the executable out in memory as
   dyld does, runs `resolver.h` with the current `sigs_gen.h` on it and prints the search log lines (in English) and
   the addresses found:
   ```
   clang -O2 -I native -framework CoreFoundation native/tools/res_check.c -o /tmp/res_check
   /tmp/res_check "…/PathOfExileClient.app/Contents/MacOS/Path of Exile 2"
   ```
2. **Read the log** `~/Library/Logs/PoE2Pad/gamepad.log` ([log lines](library.md#log-lines)). If it contains the lines
   `search: core found, network found`, `input method in game settings: dropdown vtables N`, `hooks installed (N)` and
   `mode read: breakpoint set on N threads`, and no `search: offset …` lines, go to the [in-game check](#in-game-check).
3. **Enter the addresses of the new build into `spec.py`.**
   - The generator needs `FUNCS`, `SITES`, `MGR_VT` and `MGR_STUBS`.
   - It only copies the `VTABLES` bases into the header so that the log can show that a vtable has moved: they are worth
     updating, but they do not affect the search (the `DROPDOWN_VT` base does not appear in the log).
   - The addresses of found targets are in the log, in the `search: … — address …` and `search: MGR_STUBS — …` lines.
     A target with neither such a line nor an error line has not moved.
   - Locate the targets that were not found in a disassembler, using the hints in the
     [reference](reference.md#targets) and the comments on the hooks in `gamepad.m`.
   - Update the version and the build number in the first line of `spec.py`. The version is in the game log
     `Client.txt`, in the `User agent` line (`…/tags/1.0.0cc`); the build number of the Steam version is `buildid` in
     `steamapps/appmanifest_2694490.acf`.
4. **Generate the header:**
   ```
   python3 native/tools/gen_sigs.py \
     "…/PathOfExileClient.app/Contents/MacOS/Path of Exile 2" \
     native/tools/spec.py native/sigs_gen.h
   ```
   The generator prints the search method of every target, warns about non-unique signatures and reports changed
   offsets.
   - If a target cannot be resolved (`CANNOT BE RESOLVED`, `call site without a unique function`,
     `call site not unique in its function`), it exits with `targets not resolved, header not written` and does not
     write the header.
   - A function with a non-unique signature and no suitable caller must be added to `VTABLES`: its address is then
     taken from a vtable slot.
5. **If the generator exits with** `offsets not determined, header not written`, enter the suggested position into
   `OFFSETS`; if there is no suggestion, find the instruction in a disassembler.
6. **Rebuild, install, check the log** and run the [in-game check](#in-game-check). Commit `spec.py` and `sigs_gen.h`.

## In-game check

1. Login screen and character selection: navigation with the stick and the D-pad, confirmation; the log contains
   `mode read: "gamepad" read as the controller`.
2. Entering the world on the controller: the cursor is hidden (with the default cursor setting), the UI is built with
   the controller scheme right away, and there is no “Input method set to …” message; the log contains
   `entering the world on the controller: session notified`.
3. Walking, skills, dodge roll, the “Secondary Skill Set” (LT) with the “Overlay Map” action on it.
4. Moving to another area, and skills after that.
5. Game options:
   - the “Controller” item comes after WASD and has exactly this label;
   - selecting “Controller”, WASD and “Click to Move”;
   - “Save” and “Cancel”, leaving the options without repeated questions about saving;
   - the controller settings on the “Input” tab;
   - the input mode message.
6. Changing the mode with the inventory and a menu open: the switch is postponed until they are closed, and the game
   does not crash.
7. A chat message that links an item.
8. The inventory after several area changes, with two controllers connected; switching the controller (L3 + R3);
   local co-op, if a second controller is available.
9. Build plans, if there are any (files in `Preferences/BuildPlanner`): the plan list in the skills window shows them
   and the selection in a gem panel does not jump; `Client.txt` has one `Successfully loaded build` line per plan.

## Targets found, but support does not work

A signature checks only the start of a function (at load its first part is enough), and an offset check
covers a single instruction. If the rest of a function has changed in a new build, or when and from where the game calls
it, the library still finds every target and installs the hooks, but they do not behave as described.

**Symptom:** the log has no search errors, yet the [in-game check](#in-game-check) fails.

What to do:

- find the last log lines about mode and UI scheme switches and compare them with the expected sequence
  ([mode switching](input-mode.md#mode-switching), [world UI](input-mode.md#world-ui),
  [entering the world](input-mode.md#entering-the-world-and-changing-areas));
- after a crash, take the addresses marked `(game)` from the lines after `CRASH` (they are unslid) and look them up in
  a disassembler;
- compare the affected game function with its description in the comment on its hook in `gamepad.m`.
