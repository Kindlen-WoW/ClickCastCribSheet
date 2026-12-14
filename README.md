# Click Cast Crib Sheet

**See what every click and key will do, before you press it.**

Click casting and key bindings are set up in the Options page. This addon for WoW Forever gives you:
1. **One click to the setup.** The gear menu opens the game's Click Casting and Key Bindings windows.
2. **The result, live.** The panel shows every click cast and key binding. It changes in real time with the
   keys you hold and where your mouse points (unit frame or world). Spells on cooldown show the time left.

Use it for a while and your hands learn the map on their own. It never casts anything, so it is safe in combat.

## What it does
- Reads your click casts from the game (Game Menu > Options > Click Casting).
- Shows each one: icon, name, and the keys + mouse button for it.
- Hold Shift, Ctrl or Alt: the list changes as you press.
  - **Bright, gold:** fires now with the keys you hold.
  - **Half faded:** still possible. Hold more keys to reach it.
  - **Almost hidden:** ruled out by the keys you hold.
- At the bottom: your modifier keys and a mouse picture.
  - Each mouse button shows what it casts with the keys you hold now.
  - Each key shows how many more casts you get if you also press it.
- Updates by itself when you change your click casts.
- Options window: put the keys and mouse at the bottom, top, left or right, or hide them (list only).
  Make the window smaller or bigger.
  Pick which of your characters see the panel. Show or hide the minimap button.
- A round C³S button on the minimap. Left-click: show or hide. Right-click: options. Drag to move.

## Mouse and keys picture
- The mouse is a gaming mouse: Left, Right, the wheel, and two thumb buttons (Button 4 and 5).
- The modifier keys are laid out like the bottom left of your keyboard: Shift on top, then Ctrl, the Windows
  key and Alt. On a Mac: fn, Control, Option and Command. Keys the game cannot use are greyed.
- Options > _Left-handed mode_ mirrors the mouse: the thumb buttons go on the right.
  _Swap buttons_ (under it, on by default): for players who swapped the mouse buttons in Windows or macOS.
  The game's Left click then shows under your index finger, on the right.

## Help tour
A short tour outlines each part of the panel in gold and explains it, with Back and Next.
It shows once on a first install. Run it any time: gear menu > _Help Tour_, or `/ccc tour`.

## Grid view
View menu > _Click Casts: Grid - Full_. Rows are the mouse buttons (Left, Middle, Right, Button 4, Button 5) and the wheel (up, down).
Columns are no key, Shift, Ctrl and Alt. Each cell has two halves: the click cast on top, the mouse
keybind under it. An empty half shows a dash. The column for the keys you hold lights up. Casts with two or more keys and Button 6 and up
stay in a list under the grid.

_Click Casts: Grid - Cast only_ (view menu) leaves out key bindings and the game's own mouse actions.
Each cell is then one part high, and rows with no click cast are left out.

## Cooldowns
A spell on cooldown shows a grey icon and the time left in red, such as _(12s)_. This shows in the list, the
grid, the mouse picture and the tooltip. The global cooldown is left out. A spell with a charge left is ready.

## Where the pointer is
The Click Cast tab shows what a click really does where your mouse points:
- **Over a unit frame:** click casts light up. Mouse keybinds turn grey (they do not fire there).
- **In the world:** mouse keybinds and the game's defaults (_Select / Rotate Camera_, _Interact / Mouse Look_) light up.
  Click casts turn grey.
- **Over the panel:** both show, so the panel holds still while you read it.

## Tooltip over unit frames
Turn on _Show a tooltip over unit frames_ in Options. Point at a party, raid, target or other unit frame:
a small mouse picture next to the pointer shows what each button casts there, for the modifiers you hold.
Clicks pass through it. It only looks under the mouse while the option is on.
_Tooltip size_ sets its size, apart from the panel's _Window size_.
_Button names only_ swaps the mouse picture for short lines such as _Left: Flash Heal_.
Tested with the default Blizzard unit frames and HealBot Continued. With HealBot Continued, turn off
HealBot's own tooltip to use this one (or keep theirs).
With _Only when a button casts something_ (on by default), it hides when the keys you hold only give
Target and Open Menu: hold a modifier and it appears with your casts.

## Dual spec
- A click cast for a spell you do not know right now shows greyed, marked _not in this spec_.
  It never lights up, and the mouse picture shows it in grey.
- If the game swaps the whole click cast list when you change spec, the addon remembers each spec's list.
  The other spec's casts show greyed under _Other spec_. Log in to each spec once to fill it in.
- "Not in this spec" means "not known right now": an untrained spell looks the same.
- Key bindings to a spell you do not know show greyed the same way.
- A spell you know but cannot use now (wrong form or stance) shows greyed, marked _not usable now_.
- Key bindings made by other addons are shown as they are bound, even for a spell your
  current spec does not have. The addon cannot always see which spell such a binding casts, so it may not grey it.
  The game keeps the binding, but the spell does not cast.
  Tip: put the spell on an action bar and bind that button instead. The button then follows your spec
  (each spec puts its own spell on that button).

## Mouse keybinds
Key bindings on a mouse button or the wheel (for example Shift + Button 4 = a macro) are listed in a
_Mouse keybinds_ section on both tabs. They are drawn on the mouse pictures as well. On the Click Cast tab they
are marked _(key)_. Plain left and right click (camera) are left out.

## Keybinding tab
- **Spells, macros and items:** every key that casts one. This includes keys bound straight to a spell or macro,
  and action bar keys whose button holds a spell, macro or item.
- **Changed from the Blizzard default:** standard keys that are not the default (moved, added or cleared).
- Hold Shift, Ctrl or Alt: matching keys light up, the same as click casts.
- The default list is built into the addon. If a row is wrong, right-click it: it then counts as the default.
  `/ccc keydefaults reset` undoes those fixes.
- A keyboard picture shows what each key does with the modifiers you hold. Keys you press light up blue.
  Bound keys that are not on the picture (numpad, arrows, mouse wheel) are listed under it.
- _Hide keys shown on visible action bars_ (Options) lists only keys you cannot see on screen.
- The gear menu's _Edit Key Bindings_ opens the game's Key Bindings. Closing it takes you back to the game.

## Live input
- Keys and mouse buttons you press light up blue, and go dark when you let go.
- Clicking the wheel turns it blue. Turning it (camera or minimap zoom) shows a blue arrow up or down on the wheel.
- Toggle keys say what they will do now, for example _Show Enemy Nameplates Off_ while they are shown.
  This works for sheathe, nameplates, sound, music and FPS: the toggles the game can report.
  Autorun and walk/run keep their plain names (the game cannot tell an addon if they are on).

## While you cast
The spell you are casting lights up blue: its row, its mouse button and its key. Other rows fade.
When the cast ends, the panel goes back to normal. Instant spells flash for a moment.

## Header
The header works like Blizzard's damage meter:
- **View menu** (left, with the down arrow): _Click Casts: List_, _Click Casts: Grid - Full_, _Click Casts: Grid - Cast only_ or _Key Bindings_.
  The header shows the view you are on.
- **Place button**: a menu puts the keys and mouse (or the keyboard) at the _Bottom_, _Top_, _Left_ or _Right_.
  _Keys and mouse only_ hides the list; _List only_ hides the keys and mouse. Its arrow points to where they are,
  a small mouse means "only", a crossed-out eye means list only. Each view keeps its own choice.
- **Gear menu**: _Options_, _Edit Click Casting_, _Edit Key Bindings_, _Help Tour_, _Lock Panel_ and _Hide Panel_.
- **- / +**: shrink the panel to the header, and back.
- **x**: close.
- With dual spec, the header also shows the spec you are in (its name, or _Spec 1_ / _Spec 2_).

## Commands
| Command | What it does |
|---|---|
| `/ccc` | Show or hide the panel (for this character) |
| `/ccc list`, `/ccc grid`, `/ccc gridcast`, `/ccc keys` | Switch view (`/ccc clicks` = the click cast view you used last) |
| `/ccc keydefaults reset` | Undo every "this is the default" fix |
| `/ccc minimap` | Show or hide the minimap button |
| `/ccc options` | Open the options window (same as gear menu > _Options_) |
| `/ccc lock` | Lock or unlock the panel (drag to move) |
| `/ccc scale <0.5-2>` | Make the panel bigger or smaller |
| `/ccc reset` | Move the panel back to the middle |
| `/ccc refresh` | Read your click casts again |
| `/ccc dump` | Print every click cast in chat |
| `/ccc why <spell>` | Print why a spell is greyed or not (for bug reports) |
| `/ccc edit` | Open the game's Click Casting window (same as gear menu > _Edit Click Casting_) |

## Install
Unzip `dist/ClickCastCribSheet-<version>.zip` into `World of Warcraft/<game version folder>/Interface/AddOns/`.

## Tests (wowless)
The tests run in [wowless](https://github.com/wowless/wowless), a fake WoW client with no screen.
It loads the real Blizzard interface code, then this addon and a test addon, inside Docker.

### One-time setup
You need Docker and git.

1. Clone wowless next to this repo, so the two folders sit side by side:
   ```
   cd ..
   git clone https://github.com/wowless/wowless.git
   cd wowless
   git submodule update --init --depth 1
   ```
2. Build the Docker image (named `wowless`):
   ```
   docker build -t wowless -f .devcontainer/Dockerfile .
   ```
3. Configure the build inside the image:
   ```
   docker run --rm -u "$(id -u)" -v "$PWD:/workspaces/wowless" -w /workspaces/wowless wowless \
     cmake --preset default
   ```

If wowless is somewhere else, set `WOWLESS_DIR=/path/to/wowless`.

### Run the tests
From this repo:
```
tools/wowless.sh
```
- The first run downloads the WoW Anniversary interface code and builds wowless. This takes a while.
- The script runs both addons, then checks the log.
- It must end with `RESULT: PASS`.
- The full log is in `tools/wowless-wow_anniversary.log`.

WoW Forever is not a wowless product you can download, so the tests use WoW Anniversary.
Its interface code is close, and the tests fake the click casting API.

### What the tests do
- The test addon is `tests/ClickCastCribSheet_Tests/`. Do not copy it into the real game.
- It fakes `C_ClickBindings`, `GetStringFromModifiers`, key bindings, and held keys.
- It checks the lists, the highlights, the options, and saved data upgrades.
- wowless draws nothing, so how the panel looks must still be checked in the game.

## License
MIT. See `LICENSE`.
