-- Click Cast Crib Sheet: the Keybinding tab. Reads key bindings and finds the ones worth learning:
--   1. keys that cast a spell, macro or item (bound straight to it, or an action bar key whose slot holds one)
--   2. standard Blizzard bindings whose keys differ from the default (Defaults.lua + db.myDefaults)
local _, ns = ...

local QUESTION = 134400
-- Action bar API: C_ActionBar first, old globals second. Looked up at call time (the tests replace them).
local function AB(name)
    return (C_ActionBar and C_ActionBar[name]) or _G[name]
end

-- Every key the scan tries, with every Alt/Ctrl/Shift prefix (WoW writes them in this order).
local PREFIXES = { "", "ALT-", "CTRL-", "SHIFT-", "ALT-CTRL-", "ALT-SHIFT-", "CTRL-SHIFT-", "ALT-CTRL-SHIFT-" }
local BASE_KEYS = {}
do
    for c in ("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"):gmatch(".") do BASE_KEYS[#BASE_KEYS + 1] = c end
    for i = 1, 12 do BASE_KEYS[#BASE_KEYS + 1] = "F" .. i end
    for i = 0, 9 do BASE_KEYS[#BASE_KEYS + 1] = "NUMPAD" .. i end
    for _, k in ipairs({ "-", "=", "[", "]", "\\", ";", "'", ",", ".", "/", "`",
        "TAB", "SPACE", "ENTER", "BACKSPACE", "ESCAPE", "INSERT", "DELETE", "HOME", "END", "PAGEUP", "PAGEDOWN",
        "UP", "DOWN", "LEFT", "RIGHT", "NUMLOCK", "PRINTSCREEN",
        "NUMPADPLUS", "NUMPADMINUS", "NUMPADMULTIPLY", "NUMPADDIVIDE", "NUMPADDECIMAL",
        "MOUSEWHEELUP", "MOUSEWHEELDOWN" }) do
        BASE_KEYS[#BASE_KEYS + 1] = k
    end
    for i = 1, 15 do BASE_KEYS[#BASE_KEYS + 1] = "BUTTON" .. i end
end

-- Mouse keys: buttons and the wheel.
function ns.IsMouseKey(base)
    return base:find("^BUTTON%d+$") ~= nil or base:find("^MOUSEWHEEL") ~= nil
end

-- Plain left and right click always move the camera; they are not worth a row.
local PLAIN_MOUSE = { BUTTON1 = "CAMERAORSELECTORMOVE", BUTTON2 = "TURNORACTION" }

-- Mouse binding key -> the mouse picture's button name.
ns.MOUSE_PART = { BUTTON1 = "LeftButton", BUTTON2 = "RightButton", BUTTON3 = "MiddleButton",
    BUTTON4 = "Button4", BUTTON5 = "Button5" }

ns.BASE_KEYS = BASE_KEYS

-- Action bar binding commands -> button frame name and the slot number if the frame has none.
local ACTION_BARS = {
    { cmd = "ACTIONBUTTON", frame = "ActionButton", base = 0, bar = "Main bar" },
    { cmd = "MULTIACTIONBAR1BUTTON", frame = "MultiBarBottomLeftButton", base = 60, bar = "Bottom left bar" },
    { cmd = "MULTIACTIONBAR2BUTTON", frame = "MultiBarBottomRightButton", base = 48, bar = "Bottom right bar" },
    { cmd = "MULTIACTIONBAR3BUTTON", frame = "MultiBarRightButton", base = 24, bar = "Right bar" },
    { cmd = "MULTIACTIONBAR4BUTTON", frame = "MultiBarLeftButton", base = 36, bar = "Right bar 2" },
}

local KEY_LABEL = {
    MOUSEWHEELUP = "Wheel Up", MOUSEWHEELDOWN = "Wheel Down",
    BUTTON1 = "Left", BUTTON2 = "Right", BUTTON3 = "Middle", BUTTON4 = "Button 4", BUTTON5 = "Button 5",
    NUMPADPLUS = "Num +", NUMPADMINUS = "Num -", NUMPADMULTIPLY = "Num *", NUMPADDIVIDE = "Num /",
    NUMPADDECIMAL = "Num .", BUTTON6 = "Button 6", BUTTON7 = "Button 7", BUTTON8 = "Button 8", SPACE = "Space", ENTER = "Enter", ESCAPE = "Esc", BACKSPACE = "Backspace",
    TAB = "Tab", INSERT = "Insert", DELETE = "Delete", HOME = "Home", END = "End",
    PAGEUP = "Page Up", PAGEDOWN = "Page Down", UP = "Up", DOWN = "Down", LEFT = "Left Arrow",
    RIGHT = "Right Arrow", NUMLOCK = "Num Lock", PRINTSCREEN = "Print Screen",
}

-- "ALT-CTRL-X" -> { ALT = true, CTRL = true }, "X". "CTRL--" -> { CTRL = true }, "-".
function ns.ParseKey(key)
    local mods, rest = {}, key
    local found = true
    while found do
        found = false
        for _, m in ipairs(ns.MODS) do
            for _, prefix in ipairs({ m, "L" .. m, "R" .. m }) do
                if #rest > #prefix + 1 and rest:sub(1, #prefix + 1) == prefix .. "-" then
                    mods[m] = true
                    rest = rest:sub(#prefix + 2)
                    found = true
                end
            end
        end
    end
    return mods, rest
end

-- "SHIFT-NUMPAD1" -> "Shift + Num 1"
function ns.KeyText(key)
    local mods, base = ns.ParseKey(key)
    local label = KEY_LABEL[base] or base:gsub("^NUMPAD(%d)$", "Num %1")
    local parts = {}
    for _, m in ipairs(ns.MODS) do
        if mods[m] then parts[#parts + 1] = ns.MOD_LABEL[m] end
    end
    parts[#parts + 1] = label
    return table.concat(parts, " + ")
end

local function KeysText(keys)
    if #keys == 0 then return "|cff808080not bound|r" end
    local t = {}
    for i, k in ipairs(keys) do t[i] = ns.KeyText(k) end
    return table.concat(t, ", ")
end

-- Same keys, any order?
local function SameKeys(a, b)
    if #a ~= #b then return false end
    local set = {}
    for _, k in ipairs(a) do set[k] = true end
    for _, k in ipairs(b) do if not set[k] then return false end end
    return true
end
ns.SameKeys = SameKeys

function ns:DefaultKeys(command)
    local mine = self.db and self.db.myDefaults and self.db.myDefaults[command]
    return mine or ns.DEFAULT_BINDINGS[command] or {}
end

local function BindingName(command)
    return _G["BINDING_NAME_" .. command] or command
end

local function SpellIcon(name)
    local icon = C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(name)
    if not icon and GetSpellTexture then icon = GetSpellTexture(name) end
    return icon or QUESTION
end

local function ItemIcon(name)
    local get = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    local icon = get and select(10, get(name))
    return icon or QUESTION
end

-- What an action bar slot holds: name, icon, or nil if empty.
local function ActionContents(slot)
    local HasAction, GetActionText, GetActionTexture = AB("HasAction"), AB("GetActionText"), AB("GetActionTexture")
    if HasAction and not HasAction(slot) then return nil end
    local kind, id = _G.GetActionInfo(slot)
    if not kind then return nil end
    local name
    if kind == "spell" then
        name = (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)) or (GetSpellInfo and GetSpellInfo(id))
    elseif kind == "macro" then
        name = (GetActionText and GetActionText(slot)) or (GetMacroInfo and GetMacroInfo(id))
        name = name and ("Macro: " .. name)
    elseif kind == "item" then
        name = (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)) or (GetItemInfo and GetItemInfo(id))
    else
        return nil -- companions, equipment sets and so on: not spells, macros or items
    end
    local icon = GetActionTexture and GetActionTexture(slot)
    return name or (kind .. " #" .. tostring(id)), icon or QUESTION
end

local function SlotFor(bar, n)
    local f = _G[bar.frame .. n]
    local slot = f and (f.action or (f.GetAttribute and tonumber(f:GetAttribute("action"))))
    return slot or (bar.base + n), f
end

-- "MULTIACTIONBAR1BUTTON3" -> its bar entry and 3, or nil.
local function BarCommand(command)
    for _, bar in ipairs(ACTION_BARS) do
        local n = tonumber(command:match("^" .. bar.cmd .. "(%d+)$"))
        if n then return bar, n end
    end
end

-- Is this action bar button on screen right now?
local function OnScreen(frame)
    return frame ~= nil and frame.IsVisible ~= nil and frame:IsVisible() and true or false
end
ns.OnScreen = OnScreen

-- What a binding command does: name and icon (icon may be nil).
function ns.DescribeCommand(command)
    if type(command) ~= "string" or command == "" then return nil end
    local kind, what = command:match("^(%u+) (.+)$")
    if kind == "SPELL" then return what, SpellIcon(what) end
    if kind == "MACRO" then
        local idx = GetMacroIndexByName and GetMacroIndexByName(what)
        local icon = idx and idx > 0 and select(2, GetMacroInfo(idx))
        return "Macro: " .. what, icon or QUESTION
    end
    if kind == "ITEM" then return what, ItemIcon(what) end
    if kind == "CLICK" then return what end
    local bar, n = BarCommand(command)
    if bar and _G.GetActionInfo then
        local name, icon = ActionContents(SlotFor(bar, n))
        if name then return name, icon end
    end
    return BindingName(command)
end

-- The spell (name or id) or macro (name) a binding command casts, for the "can cast now" check.
local function CommandSpell(command)
    local kind, what = (command or ""):match("^(%u+) (.+)$")
    if kind == "SPELL" then return what end
    if kind == "MACRO" then return nil, what end
    local bar, n = BarCommand(command or "")
    if bar and _G.GetActionInfo then
        local kindA, id = _G.GetActionInfo(SlotFor(bar, n))
        if kindA == "spell" then return id end
        if kindA == "macro" then return nil, id end
    end
end

local function KeyRow(key, name, icon, where, command)
    local mods = ns.ParseKey(key)
    local spell, macro = CommandSpell(command)
    return {
        name = name, icon = icon, key = key, keys = { key }, command = command,
        mods = mods, modKey = ns.ModKey(mods), modCount = ns.ModCount(mods),
        comboText = ns.KeyText(key), where = where, spell = spell, macro = macro,
    }
end

local function SortRows(a, b)
    if a.modCount ~= b.modCount then return a.modCount < b.modCount end
    if a.modKey ~= b.modKey then return a.modKey < b.modKey end
    return a.comboText < b.comboText
end

-- Build the Keybinding tab list: header rows and binding rows.
function ns:ReadKeybinds()
    local casts, skip, mouse = {}, {}, {}

    -- Every mouse binding: buttons and wheel, with any modifiers.
    if GetBindingAction then
        for _, prefix in ipairs(PREFIXES) do
            for _, base in ipairs(BASE_KEYS) do
                if ns.IsMouseKey(base) then
                    local key = prefix .. base
                    local action = GetBindingAction(key)
                    if type(action) == "string" and action ~= "" and not (prefix == "" and PLAIN_MOUSE[base] == action) then
                        local name, icon = ns.DescribeCommand(action)
                        local row = KeyRow(key, name, icon, "Mouse keybind", action)
                        row.mouse = true
                        row.part = ns.MOUSE_PART[base] -- nil for the wheel and buttons 6+
                        mouse[#mouse + 1] = row
                    end
                end
            end
        end
    end
    table.sort(mouse, SortRows)

    -- Keys bound straight to a spell, macro or item.
    if GetBindingAction then
        for _, prefix in ipairs(PREFIXES) do
            for _, base in ipairs(BASE_KEYS) do
                local key = prefix .. base
                local action = not ns.IsMouseKey(base) and GetBindingAction(key)
                if type(action) == "string" and action ~= "" then
                    local kind = action:match("^(%u+) ")
                    local where = (kind == "SPELL" and "Key bound to a spell") or (kind == "MACRO" and "Key bound to a macro")
                        or (kind == "ITEM" and "Key bound to an item")
                    if where then
                        local name, icon = ns.DescribeCommand(action)
                        casts[#casts + 1] = KeyRow(key, name, icon, where, action)
                    end
                end
            end
        end
    end

    -- Action bar keys whose button holds a spell, macro or item.
    local hideVisible = self.db and self.db.hideVisibleBars
    if _G.GetActionInfo then
        for _, bar in ipairs(ACTION_BARS) do
            for n = 1, 12 do
                local command = bar.cmd .. n
                local keys = { GetBindingKey(command) }
                local slot, frame = SlotFor(bar, n)
                if hideVisible and OnScreen(frame) then
                    skip[command] = true -- you can see this key on screen
                elseif #keys > 0 then
                    local name, icon = ActionContents(slot)
                    if name then
                        skip[command] = true
                        for _, key in ipairs(keys) do
                            if not ns.IsMouseKey(select(2, ns.ParseKey(key))) then -- mouse keys are in the mouse list
                                casts[#casts + 1] = KeyRow(key, name, icon, bar.bar .. ", button " .. n, command)
                            end
                        end
                    end
                end
            end
        end
    end
    table.sort(casts, SortRows)

    -- Standard bindings that differ from the default.
    local changed = {}
    if GetNumBindings then
        for i = 1, GetNumBindings() do
            local command, _, k1, k2, k3, k4 = GetBinding(i)
            if type(command) == "string" and command ~= "" and not command:find("^HEADER_")
                and not command:find("^[A-Z]+ ") and not skip[command] then
                local keys = {}
                for _, k in ipairs({ k1, k2, k3, k4 }) do
                    if type(k) == "string" and k ~= "" then keys[#keys + 1] = k end
                end
                local def = self:DefaultKeys(command)
                if not SameKeys(keys, def) then
                    local row = keys[1] and KeyRow(keys[1], BindingName(command), nil, nil, command)
                        or { name = BindingName(command), command = command, mods = {}, modKey = "", modCount = 0, unbound = true }
                    row.keys = keys
                    row.comboText = KeysText(keys)
                    row.defaults = def
                    row.changed = true
                    row.where = "Default: " .. (#def > 0 and KeysText(def) or "none")
                    changed[#changed + 1] = row
                end
            end
        end
    end
    table.sort(changed, function(a, b) return a.name < b.name end)

    local items = {}
    items[#items + 1] = { header = true, name = "Mouse keybinds" }
    if #mouse == 0 then items[#items + 1] = { note = true, name = "No mouse keybinds." } end
    for _, r in ipairs(mouse) do items[#items + 1] = r end
    items[#items + 1] = { header = true, name = "Spells, macros and items" }
    if #casts == 0 then items[#items + 1] = { note = true, name = "No keys cast spells, macros or items." } end
    for _, r in ipairs(casts) do items[#items + 1] = r end
    if hideVisible then
        items[#items + 1] = { note = true, name = "Keys on visible action bars are hidden (see Options)." }
    end
    items[#items + 1] = { header = true, name = "Changed from the Blizzard default" }
    if #changed == 0 then items[#items + 1] = { note = true, name = "All standard keys are the default." } end
    for _, r in ipairs(changed) do items[#items + 1] = r end
    return items, #casts, #changed, #mouse, mouse
end

function ns:RefreshKeybinds()
    local items, _, _, _, mouse = self:ReadKeybinds()
    self.keyItems, self.mouseRows = items, mouse
    self.keysDirty = false
    self:CheckSpellStates()
    if self.UpdatePanel then self:UpdatePanel() end
end

-- Bindings and action bars change in bursts (at login, many slots at once). Read once, a moment later.
function ns:KeybindsChanged()
    self.keysDirty = true
    if self.keyTimerPending or not (C_Timer and C_Timer.After) then return end
    self.keyTimerPending = true
    C_Timer.After(0.3, function()
        ns.keyTimerPending = false
        -- In combat key bindings cannot change; only action bar contents do (procs, forms). Wait for
        -- combat to end (PLAYER_REGEN_ENABLED) so a full key scan never runs mid-fight.
        if InCombatLockdown() then return end
        if ns.keysDirty and ns.panel and ns.panel:IsShown() then ns:RefreshKeybinds() end
    end)
end

function ns:PLAYER_REGEN_ENABLED()
    if self.keysDirty then self:KeybindsChanged() end
end

-- "This is the default": save the current keys as the default for this command, so the row goes away.
function ns:MarkAsDefault(command)
    local keys = { GetBindingKey(command) }
    self.db.myDefaults[command] = keys
    self:Print(BindingName(command) .. " now counts as default. /ccc keydefaults reset undoes all such fixes.")
    self:RefreshKeybinds()
end

-- Open the game's Key Bindings settings.
function ns:OpenKeybindSetup()
    if InCombatLockdown() then return self:Print("You cannot change key bindings in combat.") end
    self:CloseEditWindows()
    if Settings and Settings.OpenToCategory and Settings.KEYBINDINGS_CATEGORY_ID then
        Settings.OpenToCategory(Settings.KEYBINDINGS_CATEGORY_ID)
        self:BeginEditSession("keys")
        return true
    end
    if KeyBindingFrame_LoadUI then KeyBindingFrame_LoadUI() end
    if KeyBindingFrame then
        ShowUIPanel(KeyBindingFrame)
        self:BeginEditSession("keys")
        return true
    end
    self:Print("Could not find the Key Bindings window. Use Game Menu > Options > Keybindings.")
end
