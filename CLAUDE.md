# Click Cast Crib Sheet

A World of Warcraft addon. It reads the game's click casting profile and shows it in a panel. Held modifier keys
light up the casts that fire now, fade the ones that need more keys, and nearly hide the ones ruled out. At the
bottom: modifier key caps and a mouse picture that shows what each button casts right now. Slash command: `/ccc`.

## Target game: WoW Forever

The user plays **WoW Forever 1.60.x** (interface `16001`, the only one in the TOC; wowless product `wowf`): classic
content on the **retail addon API**. Check API facts against `../wowless/data/products/wowf/*.yaml`.

Click casting API used (all in wowf data):
- `C_ClickBindings.GetProfileInfo()` -> list of `{ type, actionID, button, modifiers }`.
- `Enum.ClickBindingType`: None 0, Spell 1, Macro 2, Interaction 3, PetAction 4.
- `Enum.ClickBindingInteraction`: Target 1, OpenContextMenu 2.
- `GetStringFromModifiers(modifiers)` turns the modifier number into text. The addon parses that text for
  SHIFT / CTRL / ALT / META and does not rely on bit values (the fallback bits in `Bindings.lua` are a guess).
- No event fires when the profile changes, so `SetProfileByInfo` and `ResetCurrentProfile` are hooked.

Key bindings: `GetBindingAction(key)` over every key + Alt/Ctrl/Shift prefix finds `SPELL x` / `MACRO x` /
`ITEM x` bindings (they are not in `GetBinding(i)`). Default keys come from `Defaults.lua`, a best guess for
WoW Forever; players fix wrong entries by right-clicking a row (`db.myDefaults`). Fix the table when the user
reports a wrong default.

Input (`Input.lua`): key-up events do not reach a listener that passes keys on, so released keys are found by
polling `IsKeyDown`; mouse buttons by `IsMouseButtonDown`. The poller is a child of the panel (runs only while
shown) and polls 20 times a second. Toggle labels only for states the game reports (sheath, CVars, FPS frame).
The user decided: no tracking of autorun or walk/run by guessing (no API) — they keep their plain names.
The wheel is only seen through `CameraZoomIn/Out` hooks.

Mouse keybinds: `ReadKeybinds()` also collects every binding on `BUTTON1-15` / `MOUSEWHEEL*` into `ns.mouseRows`
(row.part = mouse picture button). Both tabs list them; the Click Cast tab merges them into its mouse picture.

Dual spec (`Bindings.lua`): rows for spells `C_SpellBook.IsSpellKnown` says no to get `unknown = true` (grey,
never READY). Each spec's raw click infos are saved in `db.chars[me].specProfiles[GetActiveSpecGroup()]`; rows
saved for other specs and missing now are `ns.otherSpecRows` ("Other spec" section). Saving pauses for 1.5 s after
a spec change (`specSettleUntil`) so a late profile update is not saved under the wrong spec.
Checked in game (0.7.6): WoW Forever keeps both specs' click casts in one list; the other spec's spells come
back as not known, so they show as "not in this spec". The "Other spec" memory is a fallback only.

Cast highlight (`Casting.lua`): the game sends `UNIT_SPELLCAST_*` for hidden spells too (seen in 0.7.10: the
panel blinked until a real cast). Only spells on our lists may start the cast state (`IsListedCast`), and the
poller clears it when `UnitCastingInfo`/`UnitChannelInfo` say nothing is cast. Rule: any state an event turns on
must have a second way back that checks the game, not only the "off" event. `/ccc debug` prints casts and modifiers.

Edit sessions (`Panel.lua`, also used by the Options button): Blizzard's Settings window calls `ToggleGameMenu()` when it closes. After our Edit
button opens a window, a `GameMenuFrame` OnShow hook hides that menu once.

The key-press listener uses `SetPropagateKeyboardInput(true)`, set once at login. If the game does not confirm
propagation, the listener stays off: a keyboard frame that does not pass keys on would stop the player moving.

Unchecked in the real client (ask the user to test): the exact `GetStringFromModifiers` text, macro `actionID`
being a macro index, pet action names.

## Where to find what

| Path | Contents |
|---|---|
| `ClickCastCribSheet.toc` | Load order, version, `SavedVariables: ClickCastCribSheetDB` |
| `Core.lua` | Namespace `ns`, saved data (`InitDB`), events, slash commands |
| `Bindings.lua` | Read the profile, parse modifiers, names/icons, READY / NEXT / OUT matching |
| `Defaults.lua` | Blizzard default key bindings, written by hand (the game has no API for them) |
| `Keybinds.lua` | Keybinding tab: key scan for SPELL/MACRO/ITEM bindings, action bar contents, changed-from-default |
| `Keyboard.lua` | Keyboard picture (Keybinding tab), key-press listener that passes keys on |
| `Input.lua` | Polls pressed keys / mouse buttons, wheel zoom flash, toggle On/Off labels (`ns.TOGGLES`) |
| `Hover.lua` | Mouse pop-up next to the pointer over unit frames (`db.hoverPopup`, `GetMouseFoci`) |
| `Casting.lua` | `UNIT_SPELLCAST_*` for the player: lights up the row, mouse button and key being cast |
| `Panel.lua` | The panel: header (view menu `ns.VIEWS` = db.tab + db.clickLayout, side button, gear, minimize `db.collapsed`), scrolling rows, modifier key caps, mouse picture, layout by `footerSide` |
| `Minimap.lua` | Round C³S minimap button (`db.minimap.hide`, `db.minimap.angle`) |
| `media/` | In-game textures (`icon.tga`, `minimap.tga`) by `tools/make_logo.py`; `media/mouse/*.tga` (white masks, tinted; full-frame, flipped for `db.leftHanded`) by `tools/make_mouse.py`, whose printed boxes go in Panel.lua `MOUSE_BOXES`. Shipped in the zip |
| `docs/images/` | **Public** screenshots for the README and CurseForge (raw GitHub URLs). `screenshots/` is private, not in git |
| `art/` | CurseForge logo (`logo.png` 400x400, `logo-1024.png`). Not shipped |
| `Cooldown.lua` | Spells on cooldown: `ns:CooldownTag(b)` = red "(12s)"; GCD left out; secret values read in pcall. `CheckSpellStates`: greys rows not known (`off="spec"`) or not usable now (`off="now"`) |
| `Grid.lua` | Click Cast tab grid view (`db.clickLayout = "grid"`): buttons x None/Shift/Ctrl/Alt; the rest is listed under it |
| `Tour.lua` | Help tour: gold outline + note box per step (`ns.TOUR_STEPS`), `db.tourSeen` (first install only) |
| `Options.lua` | Options page: lock, keys+mouse side, per-character show/hide |
| `tests/ClickCastCribSheet_Tests/` | Test addon for wowless (never install it in the game) |
| `tools/` | `package.sh` (build the zip), `wowless.sh` (run tests), `make_logo.py` (logo + textures), `install-local.ps1` (run on the user's Windows PC: build here over ssh, copy, replace the AddOns folder) |

## Rules

- **Saved data must survive every update.** Never drop, rename or reinterpret a saved field without a migration
  in `ns:InitDB()`, and a test that runs it on an old-shaped table.
- Saved data is account-wide. Per-character settings live in `db.chars["Name-Realm"]` (`ns.charKey`).
- **Only one global:** `ClickCastCribSheet` (the test handle) plus the SavedVariables, the panel frame name,
  `ClickCastCribSheetKeyTooltip` (a GameTooltip needs a name) and slash command globals. Everything else is `local` or on `ns`.
- The panel is plain (not secure) frames. It never casts anything. Keep it that way so it works in combat.
- Player-facing text: plain and short.
- Every player-visible change gets a line in `changelog/CHANGELOG.md` under the current version heading (see below).

## Tests

```
tools/wowless.sh                  # WoW Anniversary data (the only product fetched locally)
```
Must end with `RESULT: PASS`. The tests fake `C_ClickBindings`, `GetStringFromModifiers` and held keys
(`ns.IsDown`). New behaviour gets a test in `tests/ClickCastCribSheet_Tests/Tests.lua`. wowless does no layout:
anything about how the panel looks must also be tried in the game client by the user.

## Changelog

`changelog/CHANGELOG.md` is the master (edit only this one), newest first. `tools/changelog.py` (run by
`tools/package.sh`) writes `changelog/<version>.md` per release (to paste into CurseForge) and `changelog/latest.md`
(uploaded by the release workflow via `.pkgmeta`). Each version: `## [X.Y.Z]`, a one-line summary, then `### New`, `### Changes`,
`### Fixes` (leave out empty ones). One line per entry, about ten words, what changed and not how, for players.

## Version numbers

**Every change raises `## Version:` in the TOC**, however small. Raise it once per batch of work handed to the
user, then rebuild the zip.
- `0.0.1` (patch): fixes, tweaks, text.
  **From 0.7.0 on, the user wants small requests ("nits") released as patch versions: 0.7.1, 0.7.2, ...**
- `0.1.0` (minor): a new feature. Patch goes back to 0.
- `1.0.0` (major): breaks compatibility (saved data) or a major revamp. Ask first.

The changelog heading matches the TOC version.

**Dev builds (from the release after 0.8.1 on):** while working, the version is the last published version plus
a letter, raised once per batch handed to the user: `0.8.1a`, `0.8.1b`, ... Changelog lines go under the matching
`## [0.8.1b]` heading. To publish: change the TOC to the next real number (`0.8.2`), merge the letter entries
into one `## [0.8.2]` entry, rebuild; the user tests that build, then says "push + tag". Only real numbers get tags.

## Install on the user's PC (for testing)

When the user asks for the install command, tell them all of this:
1. The script `install-local.ps1` is in the `ccc` folder in their Windows user folder.
2. Open a **local** terminal in VS Code: `Ctrl+Shift+P` -> `Terminal: Create New Integrated Terminal (Local)`.
   A normal new terminal runs on this Linux machine over Remote-SSH, where there is no PowerShell.
3. In the `ccc` folder, run: `powershell -ExecutionPolicy Bypass -File install-local.ps1`
4. Type `/reload` in the game (restart the game if the `.toc` changed).

## Releases

1. Check `## Version:` in the TOC matches the changelog heading.
2. Run the tests.
3. `tools/package.sh` builds `dist/ClickCastCribSheet-<version>.zip` (the TOC, `*.lua`, `media/`, README, LICENSE).
4. Push a tag `vX.Y.Z`: `.github/workflows/release.yml` runs the BigWigs packager (`.pkgmeta`) and uploads to
   CurseForge project 1859662 (`## X-Curse-Project-ID`, repo secret `CF_API_KEY`). Hand upload still works.

Never push, tag or publish without the user's yes.
