# Click Cast Crib Sheet

**See what every click and key will do, before you press it.**

Click casting and key bindings are powerful. They are set up in the Options page, and once you set them up, you have to remember them. Was Shift + Right click Riptide or Chain Heal? Does Ctrl + Button 4 do anything in the world?

Click Cast Crib Sheet fixes both problems:

1. **One click to the setup.** Open the game's Click Casting and Key Bindings windows straight from the panel.
2. **See the result live.** The panel shows every click cast and key binding you have. It changes in real time as you move the mouse and hold keys:
   - Hold **Shift**, **Ctrl** or **Alt** and the casts that will fire light up gold.
   - Point at a **unit frame** and your click casts light up.
   - Point at the **world** and your mouse keybinds and camera controls light up.
   - Spells on **cooldown** show the time left, so you do not waste the click.

Change a binding, and the panel shows the new map at once. Use it for a while and your hands learn the map on their own.

Built for **WoW Forever**. It never casts anything, so it is safe in combat.

## Features

### Fast access to the setup windows
- The panel's gear menu opens **Edit Click Casting** and **Edit Key Bindings**. `/ccc edit` opens Click Casting too.
- Close the window and you are back in the game, not in the Game Menu.
- The panel updates by itself when you change your bindings.

### Real-time view: what fires right now
- Every click cast from the game's own Click Casting window: icon, name, and keys.
- Hold **Shift**, **Ctrl** or **Alt**:
  - **Gold:** fires now with the keys you hold.
  - **Faded:** hold more keys to reach it.
  - **Almost hidden:** the keys you hold rule it out.
- It knows where your mouse is:
  - **Over a unit frame:** click casts light up.
  - **In the world:** mouse keybinds and game defaults (select, camera, interact) light up.
- Keys and mouse buttons you press light up. The spell you cast lights up blue.

### Two ways to see your click casts
- **List:** one row per cast, with a mouse picture that shows what each button does right now.
- **Grid:** mouse buttons and the wheel down the side, None / Shift / Ctrl / Alt across. Each cell shows the click cast on top and the key binding under it, so empty slots are easy to spot. Or pick _Grid - Cast only_ for a short grid with one row per button.

### Key bindings too
- Every key that casts a **spell, macro or item**, from direct bindings and action bar keys.
- Keys you **changed from the Blizzard default**.
- A **keyboard picture** shows what each key does with the modifiers you hold.
- Key bindings on mouse buttons and the wheel show in every view.

### Tooltip at the pointer (optional)
- Point at a party, raid or target frame: a small tooltip shows what each mouse button casts there.
- Clicks pass straight through it.
- **Tested with the default Blizzard unit frames and HealBot Continued.**
  With HealBot Continued, turn off HealBot's own tooltip to use this one.

### Cooldowns
- A spell on cooldown shows a grey icon and the time left, such as *(12s)*.

### Dual spec
- Click casts and key bindings for spells you do not know right now show greyed, marked *not in this spec*.
- Spells you cannot use in your current form or stance show greyed, marked *not usable now*.

### Fits your screen
- A gaming mouse picture, and modifier keys laid out like your Windows or Mac keyboard.
- **Left-handed mode**, with or without swapped mouse buttons.
- A header like Blizzard's damage meter: pick the view from a menu, and minimize the panel to its header with one click.
- A header menu puts the keys and mouse at the bottom, top, left or right. Or show only them, or only the list.
- Separate size settings for the panel and the tooltip.
- Show the panel only on the characters you choose.
- A short help tour explains each part on first install. Run it again with `/ccc tour`.

## Commands

| Command | What it does |
|---|---|
| `/ccc` | Show or hide the panel |
| `/ccc options` | Settings |
| `/ccc edit` | Open the game's Click Casting window |
| `/ccc list`, `/ccc grid`, `/ccc gridcast`, `/ccc keys` | Switch view |
| `/ccc minimap` | Show or hide the minimap button |
| `/ccc dump` | Print the current list in chat |
| `/ccc tour` | Show the help tour |

## Good to know

- The game does not tell addons its default key bindings, so the addon has a built-in list. If a key shows as *changed* but is really the default, right-click its row.
- The addon never casts anything. It only shows. It is safe in combat.
- Key bindings made by other addons are shown as they are bound, even for a spell your current spec does not have. The game keeps such a binding, but the spell does not cast. Tip: put the spell on an action bar and bind that button instead. The button then follows your spec.

## Feedback

Found a bug, or a default key that is wrong? Leave a comment. I read them all.
