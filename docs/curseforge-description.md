# Click Cast Crib Sheet

**Stop guessing which click heals and which one dispels. Hold a key and see.**

Click casting is fast, until you forget whether Shift + Right was Riptide or Chain Heal. Click Cast Crib Sheet shows your click casts and key bindings, and lights up the ones the keys you hold will fire. Use it for a while and your hands learn the map on their own.

Built for **WoW Forever**.

## Features

### Click Cast Crib Sheet
- Lists every click cast from the game's own **Click Casting** window: icon, name, and keys.
- Hold **Shift**, **Ctrl** or **Alt**:
  - **Gold:** fires now with the keys you hold.
  - **Faded:** hold more keys to reach it.
  - **Almost hidden:** the keys you hold rule it out.
- A **mouse picture** shows what each button casts right now.
- Each modifier key shows how many more casts it unlocks, such as "+3 casts".
- Shows what a click really does where you point:
  - **Over a unit frame:** click casts light up.
  - **In the world:** mouse keybinds and game defaults (select, camera, interact) light up.

### Keybinding Crib Sheet
- Every key that casts a **spell, macro or item**: keys bound straight to them, and action bar keys.
- Standard keys you **changed from the Blizzard default**.
- A **keyboard picture** and a **mouse picture** show what each key and button does with the keys you hold.
- Option: hide keys you can already see on your action bars.

### Mouse keybinds
- Key bindings on mouse buttons and the wheel (for example Shift + Button 4 = a macro) are listed on both tabs and drawn on the mouse.

### Tooltip over unit frames (optional)
- Point at a party, raid or target frame: a tooltip next to the pointer shows what each mouse button casts there.
- Show it as a small mouse picture, or as short lines such as *Left: Flash Heal*.
- **Tested with the default Blizzard unit frames and HealBot Continued.**
  With HealBot Continued, turn off HealBot's own tooltip to use this one.
- Clicks pass straight through it.
- It can stay hidden until you hold a modifier that has real casts.

### Grid view (optional)
- See click casts as a grid: mouse buttons and wheel down the side, None / Shift / Ctrl / Alt across.
- The column for the keys you hold lights up.
- Turn it on in Options.

### Cooldowns
- A spell on cooldown shows a grey icon and the time left, so you do not try it.

### While you cast
- The spell you are casting lights up blue in the list, on the mouse and on the keyboard.
- Keys and mouse buttons you press light up too.

### Dual spec
- Click casts for spells you do not know right now show greyed, marked *not in this spec*.

### Help tour
- A short tour points at each part of the panel and explains it.
- It shows once on a first install. Run it any time from the gear menu, or with `/ccc tour`.

### Fits your screen
- Put the keys and mouse at the bottom, top, left or right, or hide them for a list-only view.
- Separate size settings for the panel and the tooltip.
- Show the panel only on the characters you choose.
- A minimap button, and a gear menu like Blizzard's damage meter.

## Commands

| Command | What it does |
|---|---|
| `/ccc` | Show or hide the panel |
| `/ccc options` | Settings |
| `/ccc clicks`, `/ccc keys` | Switch tab |
| `/ccc edit` | Open the game's Click Casting window |
| `/ccc minimap` | Show or hide the minimap button |
| `/ccc dump` | Print the current tab's list in chat |
| `/ccc tour` | Show the help tour |

## Good to know

- The game does not tell addons its default key bindings, so the addon has a built-in list. If a key shows as *changed* but is really the default, right-click its row.
- The addon never casts anything. It only shows. It is safe in combat.

## Feedback

Found a bug, or a default key that is wrong? Leave a comment. I read them all.
