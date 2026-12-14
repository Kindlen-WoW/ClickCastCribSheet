# Changelog

## [0.8.2]

A short click-cast-only grid, easier dragging, and more reliable cooldown times.

### New

- View menu: Grid - Cast only, one row per mouse button

### Changes

- View menu: Grid - Full and Grid - Cast only replace the grid option
- Drag the panel from any place that is not a button
- Options: Left-handed mode no longer touches the Window size buttons
- Options place choices use the same words as the header menu
- Grid lists Wheel Up above Wheel Down, like the mouse text
- Title says "Click Casts" when the list is hidden

### Fixes

- Cooldown time shows right after a cast, not only after the global cooldown
- Cooldown time keeps counting down without a new spell event
- Unit frame tooltip shows the cooldown while the spell flashes blue
- Mouse button names line up right after you change Swap buttons
- "Key:" line under a mouse button is grey, not blue

## [0.8.1]

A new look: a header like the damage meter, a gaming mouse, and keys laid out like your keyboard.

### New

- Header view menu: Click Casts List, Click Casts Grid, Key Bindings
- Minimize button: shrink the panel to its header, and back
- Header menu puts the keys and mouse at the bottom, top, left or right
- "Keys and mouse only" hides the list; "List only" hides the picture
- With dual spec, the header shows which spec you are in
- The mouse picture is now a gaming mouse
- Modifier keys are laid out like your keyboard: Windows or Mac
- Options: Left-handed mode, with Swap buttons under it
- Wheel: blue when clicked, a blue up or down arrow when turned
- Minimap zoom on Shift + wheel lights up the wheel
- Spells not in your spellbook show greyed, for key bindings too
- Spells not usable now (wrong form or stance) show greyed
- `/ccc list` and `/ccc grid` switch the view
- `/ccc why <spell>` shows why a spell is greyed or not

### Changes

- The two tabs are replaced by the view menu
- More space around the grid
- Keys and mouse sit in the middle on left and right layouts
- More room between the Button 4 and Button 5 labels
- Wheel lines under the mouse: centered, one line each
- New addon list and CurseForge description

### Fixes

- Spells in your spellbook are no longer greyed by mistake

## [0.7.14]

A grid view for click casts, and cooldowns shown.

### New

- Grid view: mouse buttons and wheel down the side, None / Shift / Ctrl / Alt across
- Each grid cell: click cast on top, key binding below
- Grid: Left and Right show the game's camera and mouse look, and light up while held
- Turn it on in Options: "Show click casts as a grid"
- Casts with two or more keys stay in a list under the grid
- Grid cells show a click cast tooltip and a key tooltip, stacked
- Spells on cooldown show a grey icon and the time left

### Changes

- Lighter in raids: only your own casts are heard
- Key scans wait until combat ends

### Fixes

- Edit Click Casting no longer opens Talents instead

## [0.7.13]

A short help tour of the panel.

### New

- A help tour points at each part of the panel and explains it
- It shows once on a first install
- Run it any time from the gear menu, or with `/ccc tour`

## [0.7.12]

The Click Cast tab shows what your mouse really does where it points.

### New

- Over a unit frame: click casts light up, mouse keybinds turn grey
- In the world: mouse keybinds and game defaults light up, click casts turn grey
- Over the panel itself, both show, so it holds still while you read

## [0.7.11]

The panel no longer blinks with no keys pressed.

### Fixes

- Hidden game spells no longer make the panel blink
- A cast stuck after login no longer dims the panel

## [0.7.10]

Options, Click Casting and Key Bindings now replace each other.

### Fixes

- _Edit Key Bindings_ now opens while Click Casting is open

## [0.7.9]

Edit buttons work while Options is open.

### Fixes

- _Edit Click Casting_ and _Edit Key Bindings_ now open while Options is open

## [0.7.8]

The first public release: learn your click casts and key bindings.

Tested with the default Blizzard unit frames and HealBot Continued.

### New

- _Click Cast Crib Sheet_ tab lists every click cast with its keys
  - Held Shift, Ctrl or Alt light up the casts they fire and fade the rest
  - A mouse picture shows what each button casts right now
- _Keybinding Crib Sheet_ tab lists keys that cast spells, macros or items
  - Also lists standard keys changed from the Blizzard default
  - A keyboard and mouse picture show what each key does
- Mouse keybinds (buttons and wheel) are listed on both tabs
- Optional tooltip over unit frames shows what each button casts there
  - As a mouse picture, or as short lines such as _Left: Flash Heal_
- The spell you are casting lights up blue
- Spells not in your current spec show greyed
- Options for layout, sizes, and which characters see the panel
- Gear menu, minimap button, and `/ccc` commands
