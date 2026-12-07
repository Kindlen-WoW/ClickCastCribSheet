# Changelog

## [0.7.8]

A smaller tooltip over unit frames, for those who like less.

### New

- _Button names only_ option: the tooltip shows lines like _Left: Flash Heal_
- Tested with the default Blizzard unit frames and HealBot Continued

### Changes

- The mouse pop-up is now called the tooltip in options

## [0.7.7]

The first public beta.

### Changes

- The author is now Kindlen

## [0.7.6]

Dual spec support, and a narrower Keybinding tab.

### New

- Click casts for spells you do not know now show greyed: _not in this spec_
- Each spec's click casts are remembered and shown greyed under _Other spec_
- _Pop-up size_ option: the mouse pop-up has its own size

### Changes

- The Keybinding tab mouse is now under the keyboard, not beside it

## [0.7.5]

A gear menu like Blizzard's damage meter.

### Changes

- A gear button next to the close button opens a Blizzard-style menu
  - _Options_, _Edit Click Casting_, _Edit Key Bindings_, _Lock Panel_, _Hide Panel_
- The bottom _Options_ and _Edit_ buttons are gone, so the panel is shorter

## [0.7.4]

The middle mouse button shows everything on the Click Cast tab.

### Fixes

- The middle button shows its name, click cast and keybind together

## [0.7.3]

The mouse pop-up works over health and mana bars, and can skip plain clicks.

### New

- _Only when a button casts something_ option for the mouse pop-up (on by default)
  - The pop-up hides when held keys only give Target and Open Menu

### Fixes

- The mouse pop-up shows over unit frame health and mana bars
- The mouse pop-up no longer errors when a button has nothing on it

## [0.7.2]

A mouse pop-up over unit frames.

### New

- _Show a mouse pop-up over unit frames_ option (off by default)
  - Point at a party, raid or target frame: a small mouse shows what each button casts
  - It follows the pointer, changes with held modifiers, and lets clicks pass through

## [0.7.1]

Pressed keys release, mouse clicks show, and some toggles say On or Off.

### New

- Toggle keys say what they will do now, such as _Show Enemy Nameplates Off_
  - Sheathe, nameplates, sound, music and FPS
- Mouse buttons you press light up blue on the mouse pictures
- Mouse wheel camera zoom flashes the middle button

### Fixes

- Keys on the keyboard picture go dark again when you let go

## [0.7.0]

Mouse keybinds on both tabs, and Options no longer leaves the Escape menu open.

### New

- A _Mouse keybinds_ section lists every key binding on a mouse button or wheel
  - It is on both tabs, so mouse macros and spells are easy to find
- The Click Cast tab mouse shows mouse keybinds too, marked _(key)_
  - When a button has both, it shows the click cast and the key
- The Keybinding tab has a mouse picture next to the keyboard
- Mouse wheel keybinds are listed under the mouse

### Fixes

- Closing the options after the _Options_ button no longer opens the Escape menu

## [0.6.0]

A keyboard picture, cast highlights, and no more Escape menu after Edit.

### New

- A keyboard picture on the Keybinding tab shows what each key does
  - Held modifiers change what the keys show
  - Keys you press light up blue
  - Bound keys not on the picture are listed below it
- Put the keyboard at the bottom, top, left or right, or hide it
- _Hide keys shown on visible action bars_ option
- The spell you are casting lights up blue in the list, mouse and keyboard
  - It goes back to normal when the cast ends
- Options are split into sections with divider lines

### Fixes

- Closing Click Casting or Key Bindings after _Edit_ no longer opens the Escape menu

## [0.5.0]

A new Keybinding tab, a window size setting, and a list-only view.

### New

- Two tabs at the top: _Click Cast Crib Sheet_ and _Keybinding Crib Sheet_
- The Keybinding tab lists keys that cast spells, macros or items
- It also lists standard keys changed from the Blizzard default
- Right-click a key row to mark it as the default
- Held modifier keys light up matching keys on the Keybinding tab too
- _Edit_ on the Keybinding tab opens the game's Key Bindings
- _Window size_ in options makes the panel smaller or bigger
- _Hidden_ in options shows the click cast list without keys and mouse
- Long lists scroll with the mouse wheel
- `/ccc clicks`, `/ccc keys` and `/ccc keydefaults reset`

### Changes

- _Options_ and _Edit_ moved to a bar at the bottom

## [0.4.0]

A new C³S logo and a minimap button.

### New

- A round C³S button on the minimap edge
  - Left-click shows or hides the panel, right-click opens options
  - Drag it to move it round the minimap
- _Show the minimap button_ checkbox in options, and `/ccc minimap`
- The C³S logo in the addon list

## [0.3.0]

An options window, and the panel can be set per character.

### New

- An _Options_ window: `/ccc options`, the _Options_ button, or Esc > Options > AddOns
- Put the keys and mouse at the bottom, top, left or right
- Show or hide the panel for each of your characters
- Choose if new characters see the panel
- _Lock the panel_ checkbox

### Changes

- Closing the panel hides it for this character only

## [0.2.0]

A quick way to change your click casts.

### New

- An _Edit_ button opens the game's Click Casting window
- `/ccc edit` does the same

## [0.1.0]

The first build: a cheat sheet for your click casts.

### New

- A panel lists every click cast with its keys and mouse button
- Held modifier keys light up matching casts and fade the rest
- A mouse picture shows what each button casts right now
- Modifier keys show how many casts each extra key unlocks
- `/ccc` commands to show, lock, scale, move and print
