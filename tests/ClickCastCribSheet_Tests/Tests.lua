-- Click Cast Crib Sheet tests. Runs inside wowless right after the addon starts.
-- Each test prints "CCC-TEST PASS <name>" or "CCC-TEST FAIL <name>: <why>".
local ns = ClickCastCribSheet

local function Out(msg) DEFAULT_CHAT_FRAME:AddMessage("CCC-TEST " .. msg) end

local function eq(actual, expected, what)
    if actual ~= expected then
        error(string.format("%s: expected [%s], got [%s]", what or "value", tostring(expected), tostring(actual)), 2)
    end
end
local function ok(cond, what) if not cond then error(what or "expected true", 2) end end

---------------------------------------------------------------------------
-- Fake world: click binding profile, spell names, held keys
---------------------------------------------------------------------------
-- Fake modifier bits. The addon must not depend on them: it reads GetStringFromModifiers.
local BIT = { SHIFT = 16, CTRL = 32, ALT = 64, META = 128 }
local SPELLS = { [2061] = "Flash Heal", [139] = "Renew", [17] = "Power Word: Shield", [527] = "Purify", [2006] = "Resurrection" }
local fake = { held = {}, profile = {} }
local saved = {}

local function SaveGlobal(name, value) saved[name] = { v = _G[name] }; _G[name] = value end

local function Mods(...)
    local n = 0
    for _, m in ipairs({ ... }) do n = n + BIT[m] end
    return n
end

local function InstallFakes()
    SaveGlobal("C_ClickBindings", {
        GetProfileInfo = function() return fake.profile end,
        SetProfileByInfo = function(v) fake.profile = v end,
        ResetCurrentProfile = function() fake.profile = {} end,
    })
    SaveGlobal("GetStringFromModifiers", function(n)
        local s = ""
        for _, m in ipairs({ "ALT", "CTRL", "SHIFT", "META" }) do
            if math.floor(n / BIT[m]) % 2 == 1 then s = s .. m .. "-" end
        end
        return s
    end)
    SaveGlobal("C_Spell", {
        GetSpellName = function(id) return SPELLS[id] end,
        GetSpellTexture = function() return 136243 end,
    })
    SaveGlobal("GetMacroInfo", function(i) if i == 3 then return "Dispel All", 134400 end end)
    -- Key bindings: key -> command
    fake.binds = {}
    SaveGlobal("GetBindingAction", function(key) return fake.binds[key] or "" end)
    SaveGlobal("GetBindingKey", function(cmd)
        local keys = {}
        for k, c in pairs(fake.binds) do if c == cmd then keys[#keys + 1] = k end end
        table.sort(keys)
        return unpack(keys)
    end)
    fake.commands = { "MOVEFORWARD", "JUMP", "TOGGLEQUESTLOG", "TOGGLESPELLBOOK", "ACTIONBUTTON1", "ACTIONBUTTON2" }
    SaveGlobal("GetNumBindings", function() return #fake.commands end)
    SaveGlobal("GetBinding", function(i)
        local cmd = fake.commands[i]
        return cmd, "BINDING_HEADER_TEST", GetBindingKey(cmd)
    end)
    fake.actions = {}
    SaveGlobal("GetActionInfo", function(slot) local a = fake.actions[slot]; if a then return a[1], a[2] end end)
    SaveGlobal("C_ActionBar", {
        HasAction = function(slot) return fake.actions[slot] ~= nil end,
        GetActionTexture = function() return 136243 end,
        GetActionText = function() return nil end,
    })
    fake.opened = {}
    SaveGlobal("Settings", setmetatable({
        KEYBINDINGS_CATEGORY_ID = 99,
        OpenToCategory = function(id) fake.opened[#fake.opened + 1] = id end,
    }, { __index = Settings }))
    fake.unknown, fake.specGroup = {}, 1
    -- Fakes fall back to the real tables, so the game's own code keeps working.
    SaveGlobal("C_SpellBook", setmetatable({ IsSpellKnown = function(id) return not fake.unknown[id] end,
        IsSpellInSpellBook = function(id) return not fake.unknown[id] end },
        { __index = C_SpellBook }))
    fake.numSpecGroups = 1
    SaveGlobal("GetNumSpecGroups", function() return fake.numSpecGroups end)
    SaveGlobal("C_SpecializationInfo", setmetatable({ GetActiveSpecGroup = function() return fake.specGroup end,
        GetSpecialization = function() return fake.specIndex end,
        GetSpecializationInfo = function(i) if i == 3 then return 264, "Restoration", "", 136052 end end },
        { __index = C_SpecializationInfo }))
    saved.IsDown = ns.IsDown
    ns.IsDown = function(m) return fake.held[m] == true end
    -- The real poller runs between tests; the pointer place comes from fake.mouseContext.
    saved.MouseContext = ns.MouseContext
    ns.MouseContext = function() return fake.mouseContext end
    ns:InitBindingHooks()
end

local function RemoveFakes()
    for name, s in pairs(saved) do
        if name == "IsDown" or name == "MouseContext" then ns[name] = s else _G[name] = s.v end
    end
end

local SPELL, MACRO, INTERACTION = 1, 2, 3
local function SetProfile()
    fake.profile = {
        { type = SPELL, actionID = 139, button = "RightButton", modifiers = 0 },
        { type = SPELL, actionID = 2061, button = "LeftButton", modifiers = Mods("SHIFT") },
        { type = INTERACTION, actionID = 1, button = "LeftButton", modifiers = 0 },
        { type = SPELL, actionID = 17, button = "RightButton", modifiers = Mods("SHIFT") },
        { type = SPELL, actionID = 527, button = "MiddleButton", modifiers = Mods("SHIFT", "CTRL") },
        { type = MACRO, actionID = 3, button = "Button4", modifiers = Mods("CTRL") },
        { type = SPELL, actionID = 2006, button = "Button7", modifiers = 0 },
        { type = 0, actionID = 0, button = "Button5", modifiers = 0 }, -- empty slot: skipped
    }
end

-- A stand-in for Blizzard's menu description: records buttons so a test can "click" them.
local function GearMenu()
    local root = { items = {} }
    function root:CreateButton(text, fn) self.items[#self.items + 1] = { text = text, fn = fn } end
    function root:CreateDivider() self.items[#self.items + 1] = { divider = true } end
    function root:Click(text)
        for _, it in ipairs(self.items) do if it.text == text then return it.fn() end end
        error("no menu item " .. text, 2)
    end
    ns:FillGearMenu(root)
    return root
end

local function Hold(...)
    fake.held = {}
    for _, m in ipairs({ ... }) do fake.held[m] = true end
    ns:UpdateHeld()
end

---------------------------------------------------------------------------
-- Tests
---------------------------------------------------------------------------
local tests = {}
local function test(name, fn) tests[#tests + 1] = { name = name, fn = fn } end

test("parse modifiers from the game string", function()
    local s = ns.ParseModifiers(Mods("SHIFT", "CTRL"))
    ok(s.SHIFT and s.CTRL and not s.ALT, "shift+ctrl")
    eq(ns.ModKey(s), "SHIFT-CTRL-", "key")
    eq(ns.ModKey(ns.ParseModifiers(0)), "", "none")
end)

test("combo text", function()
    eq(ns.ComboText({ SHIFT = true, ALT = true }, "RightButton"), "Shift + Alt + Right")
    eq(ns.ComboText({}, "Button4"), "Button 4")
end)

test("classify", function()
    eq(ns.Classify({}, {}), ns.READY, "plain, nothing held")
    eq(ns.Classify({ SHIFT = true }, {}), ns.NEXT, "shift, nothing held")
    eq(ns.Classify({ SHIFT = true }, { SHIFT = true }), ns.READY, "shift held")
    eq(ns.Classify({ SHIFT = true, CTRL = true }, { SHIFT = true }), ns.NEXT, "shift+ctrl, shift held")
    eq(ns.Classify({}, { SHIFT = true }), ns.OUT, "plain, shift held")
    eq(ns.Classify({ CTRL = true }, { SHIFT = true }), ns.OUT, "ctrl, shift held")
end)

test("read profile: names, order, skips empty", function()
    SetProfile()
    ns:RefreshBindings()
    eq(#ns.bindings, 7, "count")
    eq(ns.bindings[1].name, "Target unit", "first")
    eq(ns.bindings[1].comboText, "Left", "first combo")
    eq(ns.bindings[2].name, "Renew", "second")
    eq(ns.bindings[4].name, "Flash Heal", "shift left")
    eq(ns.bindings[6].name, "Macro: Dispel All", "ctrl macro")
    eq(ns.bindings[7].comboText, "Shift + Ctrl + Middle", "last combo")
end)

test("held keys pick the mouse buttons", function()
    SetProfile()
    ns:RefreshBindings()
    Hold()
    eq(ns:ReadyFor("RightButton", ns.held).name, "Renew", "plain right")
    eq(ns:CountWithExtra("SHIFT", ns.held), 2, "shift adds 2")
    Hold("SHIFT")
    eq(ns:ReadyFor("LeftButton", ns.held).name, "Flash Heal", "shift left")
    eq(ns:ReadyFor("MiddleButton", ns.held), nil, "shift middle")
    eq(ns:CountWithExtra("CTRL", ns.held), 1, "ctrl adds 1")
    Hold("SHIFT", "CTRL")
    eq(ns:ReadyFor("MiddleButton", ns.held).name, "Purify", "shift ctrl middle")
    Hold()
end)

test("panel rows fade by held keys", function()
    SetProfile()
    ns:TogglePanel(true)
    ns:RefreshBindings()
    Hold("SHIFT")
    local p = ns.panel
    local states = {}
    for _, r in ipairs(p.rows) do
        if r:IsShown() then states[r.binding.name] = r.state end
    end
    eq(states["Flash Heal"], ns.READY, "flash heal")
    eq(states["Purify"], ns.NEXT, "purify")
    eq(states["Renew"], ns.OUT, "renew")
    eq(p.parts.LeftButton.binding.name, "Flash Heal", "mouse left")
    ok(p.keys.SHIFT.count:GetText() == "held", "shift key shows held")
    Hold()
    ok(p.other:GetText():find("Resurrection", 1, true), "button 7 listed below mouse")
end)

test("changing the profile refreshes the list", function()
    SetProfile()
    ns:RefreshBindings()
    C_ClickBindings.SetProfileByInfo({ { type = SPELL, actionID = 139, button = "LeftButton", modifiers = 0 } })
    eq(#ns.bindings, 1, "after set")
    C_ClickBindings.ResetCurrentProfile()
    eq(#ns.bindings, 0, "after reset")
    ok(ns.panel.empty:IsShown(), "empty text shown")
end)

test("gear menu: Edit Click Casting opens the Click Casting window", function()
    local opened = 0
    local oldToggle, oldCombat = ClickBindingFrame_Toggle, InCombatLockdown
    ClickBindingFrame_Toggle = function() opened = opened + 1 end
    InCombatLockdown = function() return false end
    ok(ns.panel.gear, "gear button")
    GearMenu():Click("Edit Click Casting")
    eq(opened, 1, "opened by menu")
    ns:Slash("edit")
    eq(opened, 2, "opened by /ccc edit")
    InCombatLockdown = function() return true end
    GearMenu():Click("Edit Click Casting")
    eq(opened, 2, "not in combat")
    ClickBindingFrame_Toggle, InCombatLockdown = oldToggle, oldCombat
end)

test("slash commands run", function()
    SetProfile()
    ns:RefreshBindings()
    for _, cmd in ipairs({ "help", "dump", "refresh", "scale 1.2", "scale 9", "lock", "lock", "reset" }) do
        ns:Slash(cmd)
    end
    eq(ns.db.scale, 1.0, "reset scale")
    ns:Slash("")
    ok(not ns.panel:IsShown(), "toggled off")
    ns:Slash("")
    ok(ns.panel:IsShown(), "toggled on")
end)

test("saved data fills defaults and keeps old values", function()
    local old = ClickCastCribSheetDB
    ClickCastCribSheetDB = { dbVersion = 2, scale = 1.5, locked = true, chars = {} }
    local db = ns:InitDB()
    eq(db.scale, 1.5, "scale kept")
    eq(db.locked, true, "locked kept")
    eq(db.footerSide, "BOTTOM", "side default")
    eq(db.chars[ns.charKey].shown, true, "new character shown")
    ClickCastCribSheetDB = old
    ns:InitDB()
end)

test("v1 data: hidden panel stays hidden after the upgrade", function()
    local old = ClickCastCribSheetDB
    ClickCastCribSheetDB = { dbVersion = 1, shown = false, scale = 1.2 }
    local db = ns:InitDB()
    eq(db.dbVersion, 2, "version")
    eq(db.shown, nil, "old field gone")
    eq(db.newCharShown, false, "becomes default for characters")
    eq(db.chars[ns.charKey].shown, false, "this character hidden")
    eq(db.scale, 1.2, "scale kept")
    ClickCastCribSheetDB = old
    ns:InitDB()
end)

test("per-character visibility", function()
    local db = ns.db
    db.chars["Altguy-OtherRealm"] = { shown = false, class = "MAGE" }
    ns:TogglePanel(false)
    eq(db.chars[ns.charKey].shown, false, "close saves for me")
    ok(not ns.panel:IsShown(), "hidden")
    ns:SetCharShown(ns.charKey, true)
    ok(ns.panel:IsShown(), "options checkbox shows it")
    ns:SetCharShown("Altguy-OtherRealm", true)
    eq(db.chars["Altguy-OtherRealm"].shown, true, "alt set")
    ok(ns.panel:IsShown(), "alt change does not touch me")
    local keys = ns:KnownCharacters()
    eq(keys[1], ns.charKey, "me first")
    ns:ForgetCharacter("Altguy-OtherRealm")
    eq(db.chars["Altguy-OtherRealm"], nil, "forgotten")
    ns:ForgetCharacter(ns.charKey)
    ok(db.chars[ns.charKey], "cannot forget me")
end)

test("a left-drag anywhere but a button moves the panel", function()
    local p = ns.panel
    local moved = 0
    local old = p:GetScript("OnDragStart")
    p:SetScript("OnDragStart", function() moved = moved + 1 end)
    for name, f in pairs({ row = p.rows[1], cell = p.grid.cells[1][1], spec = p.spec,
                           mouse = p.mouse and p.mouse.parts.LeftButton }) do
        local drag = f:GetScript("OnDragStart")
        ok(drag, name .. " passes the drag on")
        if drag then drag(f) end
    end
    ok(moved >= 3, "panel drag started: " .. moved)
    ok(not p.gear:GetScript("OnDragStart"), "gear keeps its click")
    ok(not p.close:GetScript("OnDragStart"), "close keeps its click")
    p:SetScript("OnDragStart", old)
end)

test("keys and mouse move to each side", function()
    SetProfile()
    ns:RefreshBindings()
    local p = ns.panel
    for _, side in ipairs(ns.FOOTER_SIDES) do
        ns:SetFooterSide(side)
        eq(ns.db.footerSide, side, "saved " .. side)
        local w = p:GetWidth()
        if side == "LEFT" or side == "RIGHT" then ok(w > 400, side .. " is wide: " .. w)
        else ok(w < 400, side .. " is narrow: " .. w) end
        ok(ns.optionsPanel.sideButtons[side]:GetChecked(), side .. " box checked")
    end
    local function Label(cb) return (cb.Text or cb.text):GetText() end
    eq(Label(ns.optionsPanel.sideButtons.ONLY), "Keys and mouse only", "options words match the menu")
    eq(Label(ns.optionsPanel.sideButtons.NONE), "List only", "options list only")
    eq(Label(ns.optionsPanel.keyboardButtons.ONLY), "Keyboard and mouse only", "keyboard only words")
    ns:SetFooterSide("NOWHERE")
    eq(ns.db.footerSide, "NONE", "bad side ignored")
    ns:SetFooterSide("BOTTOM")
end)

test("minimap button hides and moves", function()
    local b = ns.minimapButton
    ok(b, "button made")
    eq(ns.db.minimap.hide, false, "shown by default")
    ns:SetMinimapButtonShown(false)
    ok(not b:IsShown(), "hidden")
    ok(not ns.optionsPanel.minimapCheck:GetChecked(), "options box off")
    ns:Slash("minimap")
    ok(b:IsShown(), "slash shows it again")
    ns.db.minimap.angle = 90
    ns:PlaceMinimapButton()
    local _, _, _, x, y = b:GetPoint()
    ok(math.abs(x) < 0.01 and y > 0, "angle 90 is at the top")
end)

test("help tour: first install only", function()
    local old = ClickCastCribSheetDB
    ClickCastCribSheetDB = nil
    eq(ns:InitDB().tourSeen, false, "new install sees the tour")
    ClickCastCribSheetDB = { dbVersion = 2, chars = {} }
    eq(ns:InitDB().tourSeen, true, "old players skip it")
    ClickCastCribSheetDB = old
    ns:InitDB()
end)

test("v2 data gets minimap defaults", function()
    local old = ClickCastCribSheetDB
    ClickCastCribSheetDB = { dbVersion = 2, chars = {} }
    local db = ns:InitDB()
    eq(db.minimap.hide, false, "hide")
    eq(db.minimap.angle, 225, "angle")
    ClickCastCribSheetDB = old
    ns:InitDB()
end)

local function SetKeys()
    fake.binds = {
        ["SHIFT-F"] = "SPELL Flash Heal", ["CTRL-3"] = "MACRO Dispel All",
        ["1"] = "ACTIONBUTTON1", ["2"] = "ACTIONBUTTON2",
        W = "MOVEFORWARD", UP = "MOVEFORWARD", J = "TOGGLEQUESTLOG", P = "TOGGLESPELLBOOK",
    }
    fake.actions = {}
    local f = _G.ActionButton1
    fake.actions[(f and f.action) or 1] = { "spell", 139 }
end

local function FindRow(items, test)
    for i, r in ipairs(items) do if test(r) then return r, i end end
end

test("parse key strings", function()
    local m, base = ns.ParseKey("CTRL--")
    ok(m.CTRL and base == "-", "ctrl minus")
    m, base = ns.ParseKey("ALT-CTRL-SHIFT-X")
    ok(m.ALT and m.CTRL and m.SHIFT and base == "X", "three mods")
    eq(ns.KeyText("SHIFT-NUMPAD1"), "Shift + Num 1")
    eq(ns.KeyText("MOUSEWHEELUP"), "Wheel Up")
end)

test("keybinding tab finds spells, macros and changed keys", function()
    SetKeys()
    local items, casts, changed = ns:ReadKeybinds()
    eq(items[1].header, true, "mouse header")
    eq(items[2].note, true, "no mouse keybinds")
    eq(items[3].header, true, "spells header")
    eq(casts, 3, "casts")
    eq(items[4].name, "Renew", "action bar key 1 shows the spell")
    eq(items[4].comboText, "1", "key text")
    eq(items[5].name, "Macro: Dispel All", "ctrl macro")
    eq(items[6].name, "Flash Heal", "shift spell")
    eq(items[7].header, true, "changed header")
    eq(changed, 2, "changed count")
    local quest = FindRow(items, function(r) return r.command == "TOGGLEQUESTLOG" end)
    ok(quest and quest.changed, "quest log moved to J")
    eq(quest.comboText, "J", "quest key")
    local jump = FindRow(items, function(r) return r.command == "JUMP" end)
    ok(jump and jump.unbound, "jump not bound")
    ok(not FindRow(items, function(r) return r.command == "MOVEFORWARD" end), "default W/UP not listed")
    ok(not FindRow(items, function(r) return r.changed and r.command == "ACTIONBUTTON1" end), "action key shown as spell only")
end)

test("this is the default: fix and reset", function()
    SetKeys()
    ns.db.tab = "keys"
    ns:MarkAsDefault("TOGGLEQUESTLOG")
    ok(not FindRow(ns.keyItems, function(r) return r.command == "TOGGLEQUESTLOG" end), "hidden after fix")
    ns:Slash("keydefaults reset")
    ok(FindRow(ns.keyItems, function(r) return r.command == "TOGGLEQUESTLOG" end), "back after reset")
    ns.db.tab = "clicks"
end)

test("tabs switch the list, the box and the Edit button", function()
    SetKeys()
    SetProfile()
    ns:TogglePanel(true)
    ns:RefreshBindings()
    local p = ns.panel
    ns:SelectTab("keys")
    eq(ns.db.tab, "keys", "saved")
    ok(not p.footer:IsShown(), "no mouse box on keys tab")
    eq(p.rows[1].binding.header, true, "keys list shown")
    Hold("SHIFT")
    local _, i = FindRow(ns.keyItems, function(r) return r.name == "Flash Heal" end)
    eq(p.rows[i].state, ns.READY, "shift key row lit")
    Hold()
    fake.opened = {}
    GearMenu():Click("Edit Key Bindings")
    eq(fake.opened[1], 99, "menu opens key bindings")
    ns:SelectTab("clicks")
    ok(p.footer:IsShown(), "box back on click tab")
    ns:SelectTab("nope")
    eq(ns.db.tab, "clicks", "bad tab ignored")
end)

test("header: view menu, side button, minimize", function()
    SetProfile()
    SetKeys()
    ns:RefreshBindings()
    ns:TogglePanel(true)
    ns.db.footerSide, ns.db.keyboardSide = "BOTTOM", "BOTTOM"
    local p = ns.panel
    ns:SelectView("grid")
    eq(ns.db.tab, "clicks", "grid is the click tab")
    eq(ns.db.clickLayout, "grid", "grid saved")
    eq(p.view.text:GetText(), "Click Casts: Grid - Full", "header names the view")
    eq(ns.db.gridClickOnly, false, "full grid")
    ns:SelectView("gridcast")
    eq(ns:CurrentView(), "gridcast", "cast only grid")
    eq(ns.db.clickLayout, "grid", "cast only is a grid")
    eq(ns.db.gridClickOnly, true, "cast only saved")
    eq(p.view.text:GetText(), "Click Casts: Grid - Cast only", "header names cast only")
    ns:SelectView("grid")
    eq(p.close:GetWidth(), p.collapse:GetWidth(), "close as big as minimize")
    ok(p.headerBar:IsShown(), "bar under the header")
    ok(p.close:GetScript("OnEnter"), "close has a tooltip")
    ok(p.grid:IsShown(), "grid shown")
    ns:SelectView("keys")
    eq(ns.db.tab, "keys", "keys view")
    eq(ns.db.clickLayout, "grid", "grid kept for later")
    eq(p.view.text:GetText(), "Key Bindings", "header keys")
    ns:SelectView("list")
    eq(ns:CurrentView(), "list", "list view")
    ns:SelectView("nope")
    eq(ns:CurrentView(), "list", "bad view ignored")
    -- The view menu lists all four, with the current one picked.
    local picked = {}
    local root = { CreateRadio = function(_, text, isOn, set) picked[#picked + 1] = { text, isOn(), set } end }
    ns:FillViewMenu(root)
    eq(#picked, 4, "four views")
    eq(picked[1][2], true, "list picked")
    picked[2][3]()
    eq(ns:CurrentView(), "grid", "menu picks grid")
    picked[3][3]()
    eq(ns:CurrentView(), "gridcast", "menu picks cast only grid")
    ns:SelectView("list")
    eq(ns.db.gridClickOnly, true, "list keeps the grid choice for later")
    ns.db.gridClickOnly = false
    -- Header side menu: five places, the current one picked; the icon follows.
    local places = {}
    local menu = { CreateRadio = function(_, text, isOn, set) places[#places + 1] = { text, isOn(), set } end }
    ns:FillSideMenu(menu)
    eq(#places, 6, "six places")
    eq(places[1][1], "Bottom", "bottom first")
    eq(places[1][2], true, "bottom picked")
    eq(places[5][1], "Keys and mouse only", "keys and mouse only")
    eq(places[6][1], "List only", "list only last")
    places[3][3]() -- Left
    eq(ns.db.footerSide, "LEFT", "menu moves the box left")
    ok(p.side.chevron:IsShown(), "chevron while shown")
    local wide = p:GetWidth()
    places[5][3]() -- keys and mouse only
    eq(ns.db.footerSide, "ONLY", "only saved")
    eq(p.view.text:GetText(), "Click Casts", "title without the list")
    ok(not p.list:IsShown() and p.footer:IsShown(), "no list, box shown")
    ok(not p.divider:IsShown(), "no divider")
    ok(p.side.mouseIcon:IsShown() and not p.side.chevron:IsShown(), "mouse icon")
    ok(p:GetWidth() < wide, "narrower without the list")
    ns:SetCollapsed(true)
    ns:SetCollapsed(false)
    ok(not p.list:IsShown(), "still no list after minimize")
    places[6][3]() -- list only
    ok(p.list:IsShown(), "list back")
    eq(ns.db.footerSide, "NONE", "menu hides")
    ok(p.view.text:GetText():find("^Click Casts: "), "view title back: " .. p.view.text:GetText())
    ok(not p.side.chevron:IsShown(), "no chevron while hidden")
    ok(p.side.eye:IsShown() or p.side.minus:IsShown(), "hidden icon")
    ns:SelectView("keys")
    places = {}
    ns:FillSideMenu(menu)
    eq(places[5][1], "Keyboard and mouse only", "keys view names the keyboard")
    places[2][3]() -- Top
    eq(ns.db.keyboardSide, "TOP", "keys view moves the keyboard")
    eq(ns.db.footerSide, "NONE", "mouse box left alone")
    ns.db.footerSide, ns.db.keyboardSide = "BOTTOM", "BOTTOM"
    ns:SelectView("list")
    -- Minimize: header only, then back.
    local full = p:GetHeight()
    ns:SetCollapsed(true)
    ok(not p.list:IsShown() and not p.footer:IsShown(), "body hidden")
    ok(p:GetHeight() < 60, "header only: " .. p:GetHeight())
    ok(p.view:IsShown() and p.close:IsShown(), "header stays")
    ok(not p.poller:IsShown(), "no polling while minimized")
    ok(not p.headerBar:IsShown(), "no header bar while minimized")
    ns:SetCollapsed(false)
    ok(p.list:IsShown() and p.footer:IsShown(), "body back")
    eq(p:GetHeight(), full, "full height back")
end)

test("header shows the active spec with dual spec", function()
    ns:TogglePanel(true)
    local p = ns.panel
    fake.numSpecGroups, fake.specGroup, fake.specIndex = 1, 1, nil
    ns:UpdatePanel()
    ok(not p.spec:IsShown(), "one spec: nothing shown")
    fake.numSpecGroups, fake.specGroup = 2, 2
    ns:UpdatePanel()
    ok(p.spec:IsShown(), "dual spec shown")
    ok(p.spec.text:GetText():find("Spec 2", 1, true), "no spec name: Spec 2")
    fake.specIndex = 3
    ns:UpdatePanel()
    ok(p.spec.text:GetText():find("Restoration", 1, true), "spec name shown")
    fake.numSpecGroups, fake.specGroup, fake.specIndex = 1, 1, nil
    ns:UpdatePanel()
end)

test("gaming mouse: left-handed mode and swap buttons", function()
    SetProfile()
    ns:RefreshBindings()
    ns:TogglePanel(true)
    ns.db.footerSide = "BOTTOM"
    ns:SelectView("list")
    local parts = ns.panel.parts
    local function X(b) return select(4, parts[b]:GetPoint(1)) end
    ns:SetLeftHanded(false)
    ok(X("LeftButton") < X("RightButton"), "right-handed: Left on the left")
    ok(X("Button4") < X("MiddleButton"), "thumb buttons on the left")
    ok(parts.Button4.onLeft and parts.LeftButton.onLeft, "labels on the left")
    ns:SetLeftHanded(true)
    eq(ns.db.leftHanded, true, "saved")
    ok(X("Button4") > X("MiddleButton"), "left-handed: thumb buttons on the right")
    ns:SetSwapButtons(true)
    ok(X("LeftButton") > X("RightButton"), "swapped: Left click under the index finger (right)")
    ns:SetSwapButtons(false)
    ok(X("LeftButton") < X("RightButton"), "not swapped: Left stays on the left")
    ns:SetSwapButtons(true)
    ns:SetLeftHanded(false)
    ok(X("Button4") < X("MiddleButton"), "back to right-handed")
end)

test("modifier keys follow the Windows or Mac keyboard", function()
    SetProfile()
    ns:RefreshBindings()
    ns:TogglePanel(true)
    ns.db.footerSide = "BOTTOM"
    ns:SelectView("list")
    local p = ns.panel
    ns.forceMac = false
    ns:UpdatePanel()
    ok(p.keyWin:IsShown() and not p.keyFn:IsShown(), "Windows key shown")
    ok(not p.keys.META:IsShown(), "no Cmd on Windows")
    local _, _, _, sx, sy = p.keys.SHIFT:GetPoint(1)
    local _, _, _, cx, cy = p.keys.CTRL:GetPoint(1)
    ok(sy > cy, "Shift above Ctrl")
    eq(sx, cx, "Shift starts over Ctrl")
    local wx = select(4, p.keyWin:GetPoint(1))
    local ax = select(4, p.keys.ALT:GetPoint(1))
    ok(cx < wx and wx < ax, "Ctrl, Windows, Alt")
    ns.forceMac = true
    ns:UpdatePanel()
    ok(p.keyFn:IsShown() and not p.keyWin:IsShown(), "fn on Mac")
    ok(p.keys.META:IsShown(), "Cmd on Mac")
    eq(p.keys.ALT.label:GetText(), "Opt", "Alt is Option on Mac")
    local mx = select(4, p.keys.META:GetPoint(1))
    ax = select(4, p.keys.ALT:GetPoint(1))
    ok(select(4, p.keyFn:GetPoint(1)) < select(4, p.keys.CTRL:GetPoint(1)) and ax < mx, "fn, Ctrl, Opt, Cmd")
    ns.forceMac = nil
    ns:UpdatePanel()
end)

test("hidden keys and mouse, and window size", function()
    SetProfile()
    ns:RefreshBindings()
    ns:SetFooterSide("NONE")
    ok(not ns.panel.footer:IsShown(), "box hidden")
    ok(ns.panel:GetHeight() < 300, "short panel")
    ns:SetFooterSide("BOTTOM")
    ok(ns.panel.footer:IsShown(), "box back")
    eq(ns:SetScale(0.73), 0.73, "scale")
    eq(ns:SetScale(5), 2, "max")
    eq(ns:SetScale(0.1), 0.5, "min")
    ns.optionsPanel.sizePlus:GetScript("OnClick")()
    eq(ns.db.scale, 0.55, "plus button")
    eq(ns.optionsPanel.sizeText:GetText(), "55%", "size text")
    ns:SetScale(1)
end)

test("long lists scroll", function()
    local long = {}
    for i = 1, 40 do
        long[i] = { type = SPELL, actionID = 139, button = "Button" .. (i + 5), modifiers = 0 }
    end
    fake.profile = long
    ns:RefreshBindings()
    local p = ns.panel
    eq(p.offset, 0, "start")
    ns:ScrollList(100)
    local n = #ns:ClickItems()
    eq(p.offset, n - 24, "clamped to the end")
    ok(p.scrollHint:GetText():find("of " .. n, 1, true), "hint")
    ns:ScrollList(-100)
    eq(p.offset, 0, "back to top")
    SetProfile()
    ns:RefreshBindings()
    if #ns:ClickItems() <= 24 then eq(p.scrollHint:GetText(), "", "no hint for short list") end
end)

test("keyboard shows what each key does with held modifiers", function()
    SetKeys()
    ns:TogglePanel(true)
    ns:SetKeyboardSide("BOTTOM")
    ns:SelectTab("keys")
    local kb = ns.panel.keyboard
    ok(kb:IsVisible(), "keyboard shown on keys tab")
    ok(not ns.panel.footer:IsShown(), "mouse box hidden")
    local function Cap(key)
        for _, c in ipairs(kb.caps) do if c.key == key then return c end end
    end
    Hold()
    eq(Cap("J").action, "TOGGLEQUESTLOG", "J plain")
    eq(Cap("F").action, nil, "F plain unbound")
    Hold("SHIFT")
    eq(Cap("F").action, "SPELL Flash Heal", "shift F")
    eq(Cap("F").actionName, "Flash Heal", "shift F name")
    Hold()
    fake.binds["NUMPAD1"] = "SPELL Renew"
    ns:UpdateKeyboard({})
    ok(kb.other:GetText():find("Num 1: Renew", 1, true), "numpad listed under the keyboard")
    for _, side in ipairs(ns.FOOTER_SIDES) do ns:SetKeyboardSide(side) end
    ok(not kb:IsVisible(), "keyboard hidden with NONE")
    ns:SetKeyboardSide("BOTTOM")
    ok(ns.panel:GetWidth() > 480, "panel as wide as the keyboard")
    ok(ns.panel:GetWidth() < 540, "mouse under the keyboard, not beside it: " .. ns.panel:GetWidth())
    ns:SelectTab("clicks")
    ok(not kb:IsVisible(), "no keyboard on click tab")
end)

test("mouse keybinds: listed first and drawn on the mouse", function()
    SetKeys()
    fake.binds["SHIFT-BUTTON4"] = "MACRO Dispel All"
    fake.binds["BUTTON5"] = "SPELL Renew"
    fake.binds["BUTTON1"] = "CAMERAORSELECTORMOVE" -- plain left click: not listed
    fake.binds["CTRL-MOUSEWHEELUP"] = "SPELL Flash Heal"
    fake.binds["3"] = nil
    fake.binds["2"] = nil
    fake.binds["SHIFT-BUTTON3"] = "ACTIONBUTTON2"
    fake.actions[2] = { "spell", 17 }
    local items, _, _, nMouse = ns:ReadKeybinds()
    eq(items[1].name, "Mouse keybinds", "mouse header first")
    eq(nMouse, 4, "mouse count")
    eq(items[2].comboText, "Button 5", "plain button 5 first")
    eq(items[2].name, "Renew", "button 5 spell")
    ok(FindRow(items, function(r) return r.mouse and r.name == "Macro: Dispel All" and r.comboText == "Shift + Button 4" end),
        "shift button 4 macro")
    ok(FindRow(items, function(r) return r.mouse and r.name == "Power Word: Shield" end), "action bar key on mouse")
    ok(not FindRow(items, function(r) return not r.mouse and r.name == "Power Word: Shield" end), "not twice")
    ok(not FindRow(items, function(r) return r.command == "CAMERAORSELECTORMOVE" end), "plain left click skipped")

    ns:TogglePanel(true)
    ns:SetKeyboardSide("BOTTOM")
    ns:SelectTab("keys")
    local m = ns.panel.keymouse
    ok(m:IsVisible(), "mouse next to keyboard")
    Hold()
    eq(m.parts.Button5.binding.name, "Renew", "button 5 drawn")
    eq(m.parts.Button4.binding, nil, "button 4 empty without shift")
    Hold("SHIFT")
    eq(m.parts.Button4.binding.name, "Macro: Dispel All", "shift button 4 drawn")
    eq(m.parts.MiddleButton.binding.name, "Power Word: Shield", "shift middle drawn")
    Hold("CTRL")
    ok(m.wheel:GetText():find("Wheel Up: Flash Heal", 1, true), "wheel text")
    Hold()
    ns:SelectTab("clicks")
end)

test("Click Cast tab also shows mouse keybinds", function()
    SetProfile()
    SetKeys()
    fake.binds["SHIFT-BUTTON4"] = "MACRO Dispel All"
    fake.binds["BUTTON5"] = "SPELL Purify"
    fake.binds["SHIFT-MOUSEWHEELDOWN"] = "SPELL Renew"
    ns.db.footerSide = "BOTTOM"
    ns:SelectTab("clicks")
    ns:RefreshBindings()
    ns:RefreshKeybinds()
    local items = ns:ClickItems()
    eq(items[1].name, "Click casts", "click header")
    local _, iHead = FindRow(items, function(r) return r.header and r.name == "Mouse keybinds" end)
    ok(iHead and iHead > 2, "mouse header after click casts")
    ok(FindRow(items, function(r) return r.mouse and r.name == "Macro: Dispel All" end), "shift button 4 macro listed")
    local p = ns.panel
    Hold()
    eq(p.parts.Button5.binding.name, "Purify", "key-only button drawn")
    ok(p.parts.Button5.label:GetText():find("(key)", 1, true), "marked as key")
    Hold("SHIFT")
    eq(p.parts.LeftButton.binding.name, "Flash Heal", "click cast wins the button")
    eq(p.parts.Button4.binding.name, "Macro: Dispel All", "shift button 4 macro drawn")
    ok(p.other:GetText():find("Wheel Down: Renew", 1, true), "wheel listed")
    Hold()
end)

test("grid view: buttons by Shift / Ctrl / Alt", function()
    SetProfile()
    SetKeys()
    fake.binds["SHIFT-BUTTON4"] = "MACRO Dispel All"
    fake.binds["SHIFT-MOUSEWHEELDOWN"] = "SPELL Renew"
    fake.binds["SHIFT-BUTTON1"] = "SPELL Purify"
    ns:TogglePanel(true)
    ns.db.footerSide = "BOTTOM"
    ns:SelectTab("clicks")
    ns:RefreshBindings()
    ns:RefreshKeybinds()
    local p = ns.panel
    ns:SelectView("grid")
    eq(ns.db.clickLayout, "grid", "grid on")
    ok(p.grid:IsShown(), "grid shown")
    -- rows: Left, Middle, Right, Button 4, Button 5; columns: None, Shift, Ctrl, Alt
    local cells = p.grid.cells
    eq(cells[1][2].binding.name, "Flash Heal", "Left + Shift")
    eq(cells[3][2].binding.name, ns:ReadyFor("RightButton", { SHIFT = true }).name, "Right + Shift")
    eq(cells[4][3].binding.info.type, ns.TYPE.Macro, "Button 4 + Ctrl macro")
    ok(cells[4][2].key:GetText():find("Dispel All", 1, true), "key half")
    ok(cells[4][2].name:GetText():find("-", 1, true), "no click cast: top half shows -")
    ok(cells[1][2].key:GetText():find("Purify", 1, true), "click cast + key: key half")
    eq(cells[5][1].key:GetText(), "|cff505050-|r", "no key: bottom half shows -")
    ok(cells[1][1].key:GetText():find("Select / Rotate Camera", 1, true), "left: game default")
    ok(cells[3][1].key:GetText():find("Interact / Mouse Look", 1, true), "right: game default")
    -- Turning the camera with Shift held: no Shift key binding, so the plain one lights up.
    fake.mouseContext, ns.mouseContext = "world", "world"
    ns.mouseDown.RightButton = true
    Hold("SHIFT")
    ok(cells[3][1].bottom.pressed, "mouse look lit while the right button is held")
    ns.mouseDown.RightButton = nil
    ns:UpdatePanel()
    ok(not cells[3][1].bottom.pressed, "goes dark on release")
    fake.mouseContext, ns.mouseContext = nil, nil
    Hold()
    -- Hover a cell with both: two tooltips, the key one under the other.
    cells[1][2]:GetScript("OnEnter")(cells[1][2])
    ok(GameTooltip:IsShown(), "click cast tooltip")
    ok(ns.keyTooltip and ns.keyTooltip:IsShown(), "key tooltip")
    cells[1][2]:GetScript("OnLeave")(cells[1][2])
    ok(not ns.keyTooltip:IsShown(), "both hide")
    eq(cells[5][1].binding, nil, "empty cell")
    -- Two-key casts, Button 7 and the wheel stay in the list under the grid.
    local items = ns:GridLeftovers()
    ok(FindRow(items, function(r) return r.button == "MiddleButton" end), "shift+ctrl middle listed")
    ok(FindRow(items, function(r) return r.button == "Button7" end), "button 7 listed")
    ok(not FindRow(items, function(r) return r.mouse and r.name:find("Renew", 1, true) end), "wheel keybind in the grid")
    ok(cells[7][2].key:GetText():find("Renew", 1, true), "Shift + Wheel Down cell")
    eq(p.grid.labels[6]:GetText(), "Wheel Up", "wheel up row above wheel down")
    eq(p.grid.labels[7]:GetText(), "Wheel Down", "wheel down row last")
    ok(not FindRow(items, function(r) return r.button == "LeftButton" and r.modKey == "SHIFT-" end), "grid casts not repeated")
    ok(p.rows[1]:IsShown() and p.rows[1].binding.header, "list under the grid")
    -- Held keys light the matching column.
    Hold("SHIFT")
    ok(cells[1][2]:GetAlpha() > 0.99, "shift column lit")
    ok(cells[1][1]:GetAlpha() < 0.5, "no-key column dimmed")
    Hold()
    ok(cells[3][1]:GetAlpha() > 0.99, "no-key column lit")
    ns:SetClickLayout("list")
    ok(not p.grid:IsShown(), "list view hides the grid")
    eq(p.rows[1].binding.name, "Click casts", "list back")
end)

test("spells on cooldown show the time left", function()
    SetProfile()
    SetKeys()
    ns:TogglePanel(true)
    ns.db.footerSide = "BOTTOM"
    ns:SelectTab("clicks")
    ns:RefreshBindings()
    ns:RefreshKeybinds()
    ns.CooldownOverride = function(b) if b.name == "Flash Heal" then return 12.3 end end
    local p = ns.panel
    Hold("SHIFT")
    local row
    for _, r in ipairs(p.rows) do if r:IsShown() and r.binding and r.binding.name == "Flash Heal" then row = r end end
    ok(row, "flash heal row")
    ok(row.name:GetText():find("(13s)", 1, true), "row shows time: " .. row.name:GetText())
    ok(p.parts.LeftButton.label:GetText():find("(13s)", 1, true), "mouse shows time")
    ns:SetClickLayout("grid")
    ok(p.grid.cells[1][2].name:GetText():find("(13s)", 1, true), "grid cell shows time")
    ns.CooldownOverride = nil
    ns:UpdatePanel()
    ok(not p.grid.cells[1][2].name:GetText():find("(", 1, true), "cooldown over")
    ns:SetClickLayout("list")
    Hold()
    eq(ns.CooldownTime(75), "2m", "minutes")
    eq(ns.CooldownTime(4000), "2h", "hours")
    -- The real reader never errors, even for unknown names.
    eq(ns:CooldownLeft({ name = "Not A Spell" }), nil, "no spell")
end)

test("grid: click casts only hides key bindings and empty rows", function()
    SetProfile()
    SetKeys()
    ns:TogglePanel(true)
    ns:SelectTab("clicks")
    ns:RefreshBindings()
    ns:RefreshKeybinds()
    ns:SelectView("grid")
    local p, g = ns.panel, ns.panel.grid
    local tall = g:GetHeight()
    ns:SelectView("gridcast")
    eq(ns.db.gridClickOnly, true, "saved")
    ok(g:GetHeight() < tall, "grid is shorter: " .. g:GetHeight() .. " < " .. tall)
    ok(not g.cells[1][1].bottom:IsShown(), "no key half")
    ok(g.cells[1][1]:IsShown(), "left row kept (has click casts)")
    eq(g.cells[1][1].keybind, nil, "no game default")
    eq(g.cells[1][2].binding.name, "Flash Heal", "click cast still there")
    ok(not g.cells[7][1]:IsShown() and not g.labels[7]:IsShown(), "wheel row with no click cast left out")
    for _, b in ipairs(ns:GridLeftovers()) do
        ok(b.name ~= "More mouse keybinds", "no leftover key bindings section")
    end
    ok(not ns.optionsPanel.gridClickOnlyCheck, "no grid check box in Options")
    ns:SelectView("grid")
    eq(ns.db.gridClickOnly, false, "full grid turns it off")
    ok(g.cells[1][1].bottom:IsShown() and g.cells[7][1]:IsShown(), "both parts and all rows back")
    eq(g:GetHeight(), tall, "full height again")
    ns:SetClickLayout("list")
end)

test("a cooldown shows during the global cooldown and keeps ticking", function()
    local saved = { C_Spell.GetSpellCooldown, C_Spell.GetSpellCooldownDuration, C_Spell.GetSpellCharges }
    local now = GetTime()
    C_Spell.GetSpellCharges = function() return nil end
    C_Spell.GetSpellCooldownDuration = nil
    C_Spell.GetSpellCooldown = function()
        return { startTime = now, duration = 6, isOnGCD = true, isActive = true, isEnabled = true, modRate = 1 }
    end
    local b = { info = { type = ns.TYPE.Spell, actionID = 61295 }, name = "Riptide" }
    local left = ns:CooldownLeft(b)
    ok(left and left > 5, "own cooldown shown while on the GCD: " .. tostring(left))
    C_Spell.GetSpellCooldown = function()
        return { startTime = now, duration = 1.5, isOnGCD = true, isActive = true, isEnabled = true, modRate = 1 }
    end
    eq(ns:CooldownLeft(b), nil, "global cooldown alone is not shown")
    -- The duration object (ignore the GCD) wins when the game has it.
    C_Spell.GetSpellCooldownDuration = function(_, ignoreGCD)
        ok(ignoreGCD, "asks without the GCD")
        return { HasSecretValues = function() return false end, GetRemainingDuration = function() return 4.2 end,
                 GetTotalDuration = function() return 6 end }
    end
    eq(ns:CooldownLeft(b), 4.2, "duration object")
    C_Spell.GetSpellCooldownDuration = function()
        return { HasSecretValues = function() return true end }
    end
    eq(ns:CooldownLeft(b), nil, "secret: nothing shown")
    C_Spell.GetSpellCooldown, C_Spell.GetSpellCooldownDuration, C_Spell.GetSpellCharges = saved[1], saved[2], saved[3]
    -- After a cooldown event the poller keeps redrawing for a while.
    ns.cdShown, ns.cdDirty, ns.cdWatchUntil = false, false, nil
    ok(not ns:CooldownTicking(), "idle")
    ns:SPELL_UPDATE_COOLDOWN()
    ns.cdDirty = false
    ok(ns:CooldownTicking(), "still watching after the event")
    ns.cdWatchUntil = nil
end)

test("spells you cannot cast now are greyed (other spec, wrong form)", function()
    SetProfile()
    SetKeys()
    fake.binds["BUTTON5"] = "SPELL Water Shield" -- another spec's spell, bound by an addon
    fake.binds["SHIFT-F"] = "SPELL Flash Heal"
    local usable = { [2061] = true, [17] = true, [527] = true, [2006] = true } -- 139 Renew: wrong form
    C_Spell.GetSpellInfo = function(name)
        for id, n in pairs(SPELLS) do if n == name then return { spellID = id, name = n } end end
    end
    C_Spell.IsSpellUsable = function(id) return usable[id] or false, false end
    ns:RefreshBindings()
    ns:RefreshKeybinds()
    local water = FindRow(ns.keyItems, function(r) return r.name == "Water Shield" end)
    ok(water and water.unknown and water.off == "spec", "unknown key spell greyed")
    local flash = FindRow(ns.keyItems, function(r) return r.name == "Flash Heal" end)
    ok(flash and not flash.unknown, "known key spell normal")
    local renew = FindRow(ns.bindings, function(b) return b.info.actionID == 139 end)
    ok(renew.unknown and renew.off == "now", "click cast not usable now")
    eq(ns.OffText(renew), "not usable now", "reason text")
    ns:TogglePanel(true)
    ns:SelectTab("clicks")
    Hold()
    local p = ns.panel
    local row
    for _, r in ipairs(p.rows) do if r:IsShown() and r.binding == water then row = r end end
    ok(row and row.name:GetText():find("not in this spec", 1, true), "row says why")
    ns:SetClickLayout("grid")
    ns.mouseContext = "world"
    ns:UpdatePanel()
    local cell = p.grid.cells[5][1] -- Button 5, no modifier
    ok(cell.key:GetText():find("Water Shield", 1, true) and cell.key:GetText():find("|cff808080", 1, true), "grid key half grey")
    -- A form change makes it usable: the poller sees the event and redraws.
    usable[139] = true
    ns:SPELL_UPDATE_USABLE()
    ok(ns.usableDirty, "event marks a check")
    ok(ns:CheckSpellStates(), "state changed")
    ok(not renew.unknown, "renew usable again")
    ns.mouseContext = nil
    ns:SetClickLayout("list")
    C_Spell.GetSpellInfo, C_Spell.IsSpellUsable = nil, nil
    ns:RefreshBindings()
    ns:RefreshKeybinds()
    ok(not FindRow(ns.bindings, function(b) return b.off == "now" end), "no usable check without the API")
    -- The spellbook decides: IsSpellKnown "no" but in the spellbook = castable (Ghost Wolf in game).
    local inBook = C_SpellBook.IsSpellInSpellBook
    C_SpellBook.IsSpellInSpellBook = function(id) return id ~= 139 end
    fake.unknown[2061] = true
    eq(ns.SpellKnown(2061), true, "in the spellbook counts as known")
    eq(ns.SpellKnown(139), false, "not in the spellbook: not known")
    fake.unknown[2061] = nil
    C_SpellBook.IsSpellInSpellBook = inBook
    ns:Slash("why water")
    ns:Slash("why nothing-like-this")
    ns:Slash("why")
end)

test("minimap zoom on Shift + wheel flashes the wheel key", function()
    if not (Minimap and Minimap.SetZoom and Minimap.GetZoom) then return end
    SetKeys()
    fake.binds["SHIFT-MOUSEWHEELUP"] = "MINIMAPZOOMIN"
    fake.binds["SHIFT-MOUSEWHEELDOWN"] = "MINIMAPZOOMOUT"
    ns:TogglePanel(true)
    Hold("SHIFT")
    ns.wheelUntil, ns.wheelDir = 0, nil
    Minimap:SetZoom(0)
    Minimap:SetZoom(1)
    eq(ns.wheelDir, "MOUSEWHEELUP", "zoom in = wheel up")
    ok(ns:WheelFlashing(), "flashing")
    ns:SelectView("list")
    ns:UpdatePanel()
    local m = ns.panel.mouse
    ok(m.MOUSEWHEELUP:IsShown() and not m.MOUSEWHEELDOWN:IsShown(), "blue up arrow on the wheel")
    ns:RefreshKeybinds()
    ok(ns.panel.other:GetText():find("|cff59b3ffWheel Up", 1, true), "wheel up line blue: " .. ns.panel.other:GetText())
    Minimap:SetZoom(0)
    eq(ns.wheelDir, "MOUSEWHEELDOWN", "zoom out = wheel down")
    ns:UpdatePanel()
    ok(m.MOUSEWHEELDOWN:IsShown() and not m.MOUSEWHEELUP:IsShown(), "blue down arrow")
    Hold()
    ns.wheelUntil, ns.wheelDir = 0, nil
    Minimap:SetZoom(1)
    eq(ns.wheelDir, nil, "no flash without the bound keys")
    Minimap:SetZoom(0)
end)

test("Click Casting opens the spell window on its Spellbook tab", function()
    local f = { tab = 1, talentTabID = 1, spellBookTabID = 2 }
    function f:GetTab() return self.tab end
    function f:SetTab(id) self.tab = id end
    eq(ns.UseSpellbookTab(f), true, "switched from Talents")
    eq(f.tab, 2, "on Spellbook")
    eq(ns.UseSpellbookTab(f), false, "already on Spellbook")
    eq(ns.UseSpellbookTab({}), false, "no tabs: left alone")
    function f:SetTab() error("blocked") end
    f.tab = 1
    eq(ns.UseSpellbookTab(f), false, "an error is caught")
end)

test("key scan waits for combat to end", function()
    local old, called = ns.KeybindsChanged, 0
    ns.KeybindsChanged = function() called = called + 1 end
    ns.keysDirty = false
    ns:PLAYER_REGEN_ENABLED()
    eq(called, 0, "nothing to do")
    ns.keysDirty = true
    ns:PLAYER_REGEN_ENABLED()
    eq(called, 1, "scan after combat")
    ns.KeybindsChanged = old
    ns.keysDirty = false
end)

test("pressed keys go dark when released", function()
    local down = {}
    local oldKey, oldMouse = IsKeyDown, IsMouseButtonDown
    IsKeyDown = function(k) return down[k] == true end
    IsMouseButtonDown = function(b) return down[b] == true end
    SetKeys()
    ns:TogglePanel(true)
    ns:SetKeyboardSide("BOTTOM")
    ns:SelectTab("keys")
    local kb = ns.panel.keyboard
    down.J = true
    kb.pressed.J = true
    ok(not ns:PollInput(), "still held: no change")
    down.J = nil
    ok(ns:PollInput(), "release seen")
    eq(kb.pressed.J, nil, "J released")
    down.MiddleButton = true
    ok(ns:PollInput(), "middle press seen")
    eq(ns.mouseDown.MiddleButton, true, "middle down")
    ns:UpdatePanel()
    down.MiddleButton = nil
    ns:PollInput()
    eq(ns.mouseDown.MiddleButton, nil, "middle up")
    ns.wheelUntil = GetTime() + 10
    ok(ns:WheelFlashing(), "wheel flash on")
    ns.wheelUntil = 0
    IsKeyDown, IsMouseButtonDown = oldKey, oldMouse
    ns:SelectTab("clicks")
end)

test("toggles say what they will do now, only when the game can tell", function()
    local oldCVar = C_CVar
    local cvars = { nameplateShowEnemies = true }
    C_CVar = { GetCVarBool = function(n) return cvars[n] == true end }
    ok(ns.ToggleLabel("NAMEPLATES", "Show Enemy Nameplates"):find("Off", 1, true), "shown: Off")
    cvars.nameplateShowEnemies = false
    ok(ns.ToggleLabel("NAMEPLATES", "Show Enemy Nameplates"):find("On", 1, true), "hidden: On")
    eq(ns.ToggleLabel("TOGGLEAUTORUN", "Toggle Autorun"), "Toggle Autorun", "autorun: plain name")
    eq(ns.ToggleLabel("TOGGLERUN", "Toggle Run/Walk"), "Toggle Run/Walk", "run/walk: plain name")
    eq(ns.ToggleLabel("JUMP", "Jump"), "Jump", "not a toggle")
    SetKeys()
    fake.binds["BUTTON3"] = "NAMEPLATES"
    ns:TogglePanel(true)
    ns:SelectTab("keys")
    Hold()
    ok(ns.panel.keymouse.parts.MiddleButton.label:GetText():find("On", 1, true), "mouse label shows On")
    cvars.nameplateShowEnemies = true
    ns:UpdatePanel()
    ok(ns.panel.keymouse.parts.MiddleButton.label:GetText():find("Off", 1, true), "mouse label shows Off")
    fake.binds["BUTTON3"] = nil
    C_CVar = oldCVar
    ns:SelectTab("clicks")
end)

test("hover pop-up over unit frames", function()
    SetProfile()
    ns:RefreshBindings()
    local unitFrame = CreateFrame("Button", nil, UIParent)
    unitFrame.unit = "player"
    local child = CreateFrame("Frame", nil, unitFrame)
    local plain = CreateFrame("Frame", nil, UIParent)
    eq(ns.UnitOfFrame(unitFrame), "player", "unit button")
    eq(ns.UnitOfFrame(child), "player", "child of a unit button")
    eq(ns.UnitOfFrame(plain), nil, "plain frame")
    eq(ns.UnitOfFrame(nil), nil, "nothing")
    -- A health bar deep inside a unit frame, like the game's own frames.
    local deep = unitFrame
    for i = 1, 5 do deep = CreateFrame(i == 5 and "StatusBar" or "Frame", nil, deep) end
    deep.unit = "player" -- bars carry a unit too, but they are not buttons
    eq(ns.UnitOfFrame(deep), "player", "health bar 5 layers down")
    ns.db.hoverSkipDefaults = false

    eq(ns.DEFAULTS.hoverPopup, false, "off by default")
    eq(ns.DEFAULTS.hoverSkipDefaults, true, "skip defaults on by default")
    ns:SetHoverPopup(false) -- saved data can survive between test runs
    ok(not ns.hoverWatcher:IsShown(), "watcher off")
    ns.optionsPanel.hoverCheck:SetChecked(true)
    ns.optionsPanel.hoverCheck:GetScript("OnClick")(ns.optionsPanel.hoverCheck)
    eq(ns.db.hoverPopup, true, "option on")
    ok(ns.hoverWatcher:IsShown(), "watcher on")

    local under = unitFrame
    local oldFoci = GetMouseFoci
    GetMouseFoci = function() return { under } end
    Hold("SHIFT")
    ns:CheckHover()
    ok(ns.hoverPopup:IsShown(), "pop-up over unit frame")
    eq(ns.hoverPopup.mouse.parts.LeftButton.binding.name, "Flash Heal", "shift left in pop-up")
    ok(not ns.hoverPopup.mouse.parts.LeftButton:IsMouseEnabled(), "clicks pass through")
    Hold()
    eq(ns.hoverPopup.mouse.parts.LeftButton.binding.name, "Target unit", "updates when shift let go")
    under = deep
    ns:CheckHover()
    ok(ns.hoverPopup:IsShown(), "shown over the health bar")
    -- Only Target / Open Menu with no modifiers: hidden when the option says so.
    ns:SetHoverSkipDefaults(true)
    fake.profile = {
        { type = INTERACTION, actionID = 1, button = "LeftButton", modifiers = 0 },
        { type = INTERACTION, actionID = 2, button = "RightButton", modifiers = 0 },
        { type = SPELL, actionID = 2061, button = "LeftButton", modifiers = Mods("SHIFT") },
    }
    ns:RefreshBindings()
    Hold()
    ns:CheckHover()
    ok(not ns.hoverPopup:IsShown(), "only defaults: hidden")
    Hold("SHIFT")
    ok(ns.hoverPopup:IsShown(), "shift has a cast: shown at once")
    Hold()
    ok(not ns.hoverPopup:IsShown(), "shift let go: hidden again")
    ns:SetHoverSkipDefaults(false)
    ns:CheckHover()
    ok(ns.hoverPopup:IsShown(), "option off: shown with defaults")
    SetProfile()
    ns:RefreshBindings()
    under = plain
    ns:CheckHover()
    ok(not ns.hoverPopup:IsShown(), "hidden off unit frames")
    under = unitFrame
    ns:SetHoverPopup(false)
    ok(not ns.hoverPopup:IsShown() and not ns.hoverWatcher:IsShown(), "option off hides all")
    GetMouseFoci = oldFoci
end)

test("pointer place: unit frame lights click casts, world lights keybinds", function()
    SetKeys()
    fake.binds["BUTTON3"] = "TOGGLEAUTORUN"
    fake.profile = {
        { type = SPELL, actionID = 527, button = "MiddleButton", modifiers = 0 },
        { type = SPELL, actionID = 139, button = "RightButton", modifiers = 0 },
    }
    ns.db.footerSide = "BOTTOM"
    ns:TogglePanel(true)
    ns:SelectTab("clicks")
    ns:RefreshBindings()
    ns:RefreshKeybinds()
    Hold()
    local p = ns.panel
    local oldFoci = GetMouseFoci
    local unitFrame = CreateFrame("Button", nil, UIParent)
    unitFrame.unit = "player"
    local world = _G.WorldFrame or CreateFrame("Frame")
    local under
    GetMouseFoci = function() return { under } end
    local function RowState(name)
        for _, r in ipairs(p.rows) do
            if r:IsShown() and r.binding and r.binding.name == name then return r.state end
        end
    end
    local function Label(button) return p.parts[button].label:GetText() end
    ns.MouseContext = saved.MouseContext -- the real one, on a faked GetMouseFoci
    local function Poll() local c = ns:PollInput(); ns:UpdatePanel(); return c end

    -- Over the world: the keybind and the game default are lit, click casts grey.
    under = world
    Poll()
    eq(ns.mouseContext, "world", "world")
    ok(Label("MiddleButton"):find("Toggle Autorun", 1, true), "middle: key: " .. Label("MiddleButton"))
    ok(Label("MiddleButton"):find("Click cast: Purify", 1, true), "middle: click cast as grey note: " .. Label("MiddleButton"))
    ok(Label("LeftButton"):find("Select / Rotate Camera", 1, true), "left: game default")
    ok(Label("RightButton"):find("Interact / Mouse Look", 1, true), "right: game default")
    eq(RowState("Purify"), ns.NEXT, "click cast row faded in the world")
    eq(RowState("Toggle Autorun"), ns.READY, "keybind row lit in the world")

    -- Over a unit frame: click casts lit, the keybind grey.
    under = unitFrame
    ok(Poll(), "change seen")
    eq(ns.mouseContext, "unit", "unit")
    ok(Label("MiddleButton"):find("Purify", 1, true), "middle: click cast")
    ok(Label("MiddleButton"):find("|cff808080Key: Toggle Autorun", 1, true), "key shown grey")
    ok(not Label("LeftButton"):find("Select", 1, true), "no world default over a frame")
    eq(RowState("Purify"), ns.READY, "click cast row lit")
    eq(RowState("Toggle Autorun"), ns.NEXT, "keybind row faded")

    -- Over the panel: both, as before.
    under = p
    Poll()
    eq(ns.mouseContext, nil, "panel")
    eq(RowState("Purify"), ns.READY, "both lit over the panel")
    eq(RowState("Toggle Autorun"), ns.READY, "both lit over the panel")

    -- Shift in the world with no Shift binding: the plain binding still fires.
    under = world
    Poll()
    Hold("SHIFT")
    ok(Label("MiddleButton"):find("Toggle Autorun", 1, true), "falls back to the plain key")

    Hold()
    GetMouseFoci = oldFoci
    ns.MouseContext = function() return fake.mouseContext end
    ns.mouseContext = nil
    fake.binds["BUTTON3"] = nil
    SetProfile()
    ns:RefreshBindings()
    ns:RefreshKeybinds()
end)

test("middle button shows click cast and key, with its name", function()
    SetKeys()
    fake.binds["BUTTON3"] = "TOGGLEAUTORUN"
    fake.profile = { { type = SPELL, actionID = 527, button = "MiddleButton", modifiers = 0 } }
    ns.db.footerSide = "BOTTOM"
    ns:TogglePanel(true)
    ns:SelectTab("clicks")
    ns:RefreshBindings()
    ns:RefreshKeybinds()
    Hold()
    local label = ns.panel.parts.MiddleButton.label:GetText()
    ok(label:find("Middle", 1, true), "Middle title: " .. label)
    ok(label:find("Purify", 1, true), "click cast")
    ok(label:find("Key: ", 1, true), "key line")
    ok(ns.panel.parts.MiddleButton.label:GetWidth() >= 200, "wide label")
    fake.binds["BUTTON3"] = nil
    SetProfile()
    ns:RefreshBindings()
end)

test("help tour steps through the panel", function()
    SetKeys()
    SetProfile()
    ns:RefreshBindings()
    ns:RefreshKeybinds()
    ns.db.footerSide = "BOTTOM"
    ns:TogglePanel(true)
    ns:SelectTab("keys")
    GearMenu():Click("Help Tour")
    local t = ns.tour
    ok(t:IsShown() and t.outline:IsShown(), "tour and outline shown")
    eq(ns.db.tab, "clicks", "tour uses the Click Cast tab")
    eq(ns.db.tourSeen, true, "marked as seen")
    eq(t.title:GetText(), "Welcome to Click Cast Crib Sheet", "step 1")
    ok(not t.back:IsEnabled(), "no Back on step 1")
    local titles = { t.title:GetText() }
    for _ = 1, 20 do
        if t.next:GetText() == "Done" then break end
        t.next:GetScript("OnClick")(t.next)
        titles[#titles + 1] = t.title:GetText()
    end
    local all = table.concat(titles, "|")
    ok(all:find("Click casts", 1, true), "click casts step: " .. all)
    ok(all:find("Modifier keys", 1, true), "keys step")
    ok(all:find("The mouse", 1, true), "mouse step")
    ok(all:find("Views", 1, true), "views step")
    ok(all:find("Header buttons", 1, true), "header step")
    eq(titles[#titles], "That's it", "last step")
    t.back:GetScript("OnClick")(t.back)
    ok(t.title:GetText() ~= "That's it", "Back works")
    t.next:GetScript("OnClick")(t.next)
    t.next:GetScript("OnClick")(t.next) -- Done
    ok(not t:IsShown() and not t.outline:IsShown(), "Done closes")

    -- List only: steps for the keys and mouse are skipped.
    ns.db.footerSide = "NONE"
    ns:ApplyPanelSettings()
    ns:StartTour()
    titles = { t.title:GetText() }
    for _ = 1, 20 do
        if t.next:GetText() == "Done" then break end
        t.next:GetScript("OnClick")(t.next)
        titles[#titles + 1] = t.title:GetText()
    end
    all = table.concat(titles, "|")
    ok(not all:find("Modifier keys", 1, true), "no keys step when hidden: " .. all)
    ok(not all:find("The mouse", 1, true), "no mouse step when hidden")
    ns:TogglePanel(false)
    ok(not t:IsShown(), "hiding the panel ends the tour")
    ns.db.footerSide = "BOTTOM"
    ns:TogglePanel(true)
    ns:ApplyPanelSettings()
end)

test("gear menu items", function()
    local m = GearMenu()
    local texts = {}
    for _, it in ipairs(m.items) do texts[#texts + 1] = it.text or "---" end
    eq(table.concat(texts, ","), "Options,Edit Click Casting,Edit Key Bindings,Help Tour,---,"
        .. (ns.db.locked and "Unlock Panel" or "Lock Panel") .. ",Hide Panel", "items")
    local was = ns.db.locked
    m:Click(was and "Unlock Panel" or "Lock Panel")
    eq(ns.db.locked, not was, "lock toggled")
    ns.db.locked = was
    ns:TogglePanel(true)
    GearMenu():Click("Hide Panel")
    ok(not ns.panel:IsShown(), "hidden from menu")
    ns:TogglePanel(true)
end)

test("spells not in this spec show greyed", function()
    SetProfile()
    fake.unknown = { [17] = true } -- Power Word: Shield (shift + right) is in the other spec
    ns.db.footerSide = "BOTTOM"
    ns:TogglePanel(true)
    ns:SelectTab("clicks")
    ns:RefreshBindings()
    local p = ns.panel
    local shield = FindRow(ns.bindings, function(r) return r.name == "Power Word: Shield" end)
    ok(shield.unknown, "marked unknown")
    Hold("SHIFT")
    local state, text
    for _, r in ipairs(p.rows) do
        if r:IsShown() and r.binding == shield then state, text = r.state, r.name:GetText() end
    end
    eq(state, ns.UNKNOWN, "grey row, not ready")
    ok(text:find("not in this spec", 1, true), "row says why")
    ok(p.parts.RightButton.label:GetText():find("not in this spec", 1, true), "mouse says why")
    eq(ns:CountWithExtra("SHIFT", {}), 1, "unknown not counted on the Shift key")
    Hold()
    fake.unknown = {}
    ns:RefreshBindings()
end)

test("other spec's click casts are remembered and shown greyed", function()
    local me = ns.db.chars[ns.charKey]
    me.specProfiles = nil
    fake.specGroup = 1
    ns.specSettleUntil = nil
    SetProfile() -- spec 1: the full list
    ns:RefreshBindings()
    eq(#me.specProfiles[1], 7, "spec 1 saved")
    eq(#ns.otherSpecRows, 0, "nothing from other specs yet")
    fake.specGroup = 2
    fake.profile = { { type = SPELL, actionID = 139, button = "RightButton", modifiers = 0 } } -- spec 2: just Renew
    ns.specSettleUntil = GetTime() + 10 -- spec just changed: do not save yet
    ns:RefreshBindings()
    eq(me.specProfiles[2], nil, "not saved while settling")
    ns.specSettleUntil = nil
    ns:RefreshBindings()
    eq(#me.specProfiles[2], 1, "spec 2 saved")
    eq(#ns.otherSpecRows, 6, "spec 1 rows not in spec 2")
    ok(ns.otherSpecRows[1].otherSpec and ns.otherSpecRows[1].unknown, "greyed")
    local items = ns:ClickItems()
    ok(FindRow(items, function(r) return r.header and r.name == "Other spec" end), "other spec header")
    ok(not FindRow(ns.otherSpecRows, function(r) return r.name == "Renew" end), "shared cast not repeated")
    eq(ns:ReadyFor("LeftButton", { SHIFT = true }), nil, "other spec rows never fire")
    fake.specGroup = 1
    SetProfile()
    ns:RefreshBindings()
    me.specProfiles = nil
    ns:RefreshBindings()
end)

test("tooltip: button names only", function()
    SetProfile()
    ns:RefreshBindings()
    ns:SetHoverPopup(true)
    ns:SetHoverSkipDefaults(false)
    local frame = CreateFrame("Button", nil, UIParent)
    frame.unit = "player"
    local oldFoci = GetMouseFoci
    GetMouseFoci = function() return { frame } end
    ns.optionsPanel.hoverTextOnlyCheck:SetChecked(true)
    ns.optionsPanel.hoverTextOnlyCheck:GetScript("OnClick")(ns.optionsPanel.hoverTextOnlyCheck)
    eq(ns.db.hoverTextOnly, true, "option on")
    Hold("SHIFT")
    ns:CheckHover()
    local p = ns.hoverPopup
    ok(p:IsShown(), "tooltip shown")
    ok(not p.mouse:IsShown(), "no mouse picture")
    ok(not p.mouse.parts.LeftButton.label:IsShown(), "no mouse labels")
    local text = p.lines:GetText()
    ok(text:find("Left:|r Flash Heal", 1, true), "left line: " .. text)
    ok(text:find("Right:|r Power Word: Shield", 1, true), "right line")
    ok(not text:find("Middle", 1, true), "empty buttons left out")
    ns:SetHoverTextOnly(false)
    ok(p.mouse:IsShown() and not p.lines:IsShown(), "mouse picture back")
    Hold()
    GetMouseFoci = oldFoci
    ns:SetHoverPopup(false)
    ns:SetHoverSkipDefaults(true)
end)

test("pop-up has its own size", function()
    ns:SetScale(1)
    eq(ns:SetHoverScale(0.7), 0.7, "pop-up size")
    eq(ns.hoverPopup:GetScale(), 0.7, "applied")
    eq(ns.db.scale, 1, "panel size unchanged")
    ns.optionsPanel.hoverPlus:GetScript("OnClick")()
    eq(ns.db.hoverScale, 0.75, "plus button")
    eq(ns.optionsPanel.hoverSizeText:GetText(), "75%", "text")
    eq(ns:SetHoverScale(9), 2, "max")
    ns:SetHoverScale(1)
end)

test("Options button: closing settings skips the Escape menu", function()
    local menu = _G.GameMenuFrame
    ns.editSession = nil
    ns:OpenOptions()
    ok(ns.editSession and ns.editSession.kind == "options", "session started")
    menu:Show()
    ok(not menu:IsShown(), "Escape menu closed again")
    menu:Hide()
end)

test("hide keys on visible action bars", function()
    SetKeys()
    -- Our own stand-in for action button 1 (the real one needs action bar APIs the fakes replace).
    local real = _G.ActionButton1
    local f = CreateFrame("Button", nil, UIParent)
    f.action = (real and real.action) or 1
    _G.ActionButton1 = f
    f:Show()
    ns:SetHideVisibleBars(true)
    ok(ns.optionsPanel.hideBarsCheck:GetChecked(), "box checked")
    local items = ns:ReadKeybinds()
    ok(not FindRow(items, function(r) return r.name == "Renew" end), "visible bar key hidden")
    ok(FindRow(items, function(r) return r.name == "Flash Heal" end), "direct spell key kept")
    f:Hide()
    items = ns:ReadKeybinds()
    ok(FindRow(items, function(r) return r.name == "Renew" end), "hidden bar key listed")
    ns:SetHideVisibleBars(false)
    _G.ActionButton1 = real
end)

test("after Edit, closing settings does not leave the Escape menu open", function()
    local settings = _G.SettingsPanel or CreateFrame("Frame", "SettingsPanel", UIParent)
    local menu = _G.GameMenuFrame or CreateFrame("Frame", "GameMenuFrame", UIParent)
    settings:Hide(); menu:Hide()
    ns:OpenKeybindSetup()
    ok(ns.editSession, "session started")
    settings:Show()
    settings:Hide()
    menu:Show() -- what Blizzard does on close
    ok(not menu:IsShown(), "Escape menu closed again")
    eq(ns.editSession, nil, "session over")
    menu:Show() -- the player presses Escape later
    ok(menu:IsShown(), "later Escape menu stays")
    menu:Hide()
end)

test("Edit from the gear menu works while Options is open", function()
    local settings = _G.SettingsPanel or CreateFrame("Frame", "SettingsPanel", UIParent)
    local menu = _G.GameMenuFrame or CreateFrame("Frame", "GameMenuFrame", UIParent)
    menu:Hide()
    settings:Show() -- our Options page is open
    fake.opened = {}
    local seenShown
    local oldOpen = Settings.OpenToCategory
    Settings.OpenToCategory = function(id) seenShown = settings:IsShown(); oldOpen(id) end
    GearMenu():Click("Edit Key Bindings")
    Settings.OpenToCategory = oldOpen
    eq(fake.opened[1], 99, "key bindings asked for")
    eq(seenShown, false, "settings closed first, so the game does not ignore it")
    ok(not menu:IsShown(), "no Escape menu")

    settings:Show()
    local opened, settingsWhenOpened = 0, nil
    local oldToggle = ClickBindingFrame_Toggle
    ClickBindingFrame_Toggle = function() opened = opened + 1; settingsWhenOpened = settings:IsShown() end
    GearMenu():Click("Edit Click Casting")
    ClickBindingFrame_Toggle = oldToggle
    eq(opened, 1, "click casting opened")
    eq(settingsWhenOpened, false, "settings closed first")
    settings:Hide(); menu:Hide()
    ns.editSession = nil
end)

test("Edit Key Bindings works while Click Casting is open", function()
    local settings = _G.SettingsPanel or CreateFrame("Frame", "SettingsPanel", UIParent)
    local clicks = _G.ClickBindingFrame or CreateFrame("Frame", "ClickBindingFrame", UIParent)
    local menu = _G.GameMenuFrame or CreateFrame("Frame", "GameMenuFrame", UIParent)
    settings:Hide(); menu:Hide()
    ns:BeginEditSession("clicks")
    clicks:Show() -- Click Casting is open from our Edit item
    local oldOpen = Settings.OpenToCategory
    Settings.OpenToCategory = function(id) settings:Show() end
    GearMenu():Click("Edit Key Bindings")
    Settings.OpenToCategory = oldOpen
    ok(not clicks:IsShown(), "click casting closed")
    ok(settings:IsShown(), "key bindings stay open")
    eq(ns.editSession and ns.editSession.kind, "keys", "new session")
    ok(not menu:IsShown(), "no Escape menu")
    settings:Hide(); menu:Hide()
    ns.editSession = nil
end)

test("spells not on any list do not dim the panel", function()
    SetProfile()
    ns:RefreshBindings()
    ns.casting = nil
    ns:UNIT_SPELLCAST_SUCCEEDED("player", "guid", 999999) -- a hidden server spell
    eq(ns.casting, nil, "ignored")
    ns:UNIT_SPELLCAST_START("player", "guid", 999998)
    eq(ns.casting, nil, "cast-time spell not listed: ignored too")
    ns:UNIT_SPELLCAST_START("player", "guid", 2061) -- Flash Heal is a click cast
    ok(ns.casting and ns.casting.spellID == 2061, "listed spell lights up")
    ns:UNIT_SPELLCAST_STOP("player")
    eq(ns.casting, nil, "cleared")
end)

test("a stuck cast clears when the game says nothing is cast", function()
    SetProfile()
    ns:RefreshBindings()
    local oldC, oldCh = UnitCastingInfo, UnitChannelInfo
    local castingNow = true
    UnitCastingInfo = function() if castingNow then return "Flash Heal" end end
    UnitChannelInfo = function() return nil end
    ns:UNIT_SPELLCAST_START("player", "guid", 2061)
    ns:PollInput()
    ok(ns.casting, "still casting while the game says so")
    castingNow = false -- the STOP event never came
    ok(ns:PollInput(), "poll reports a change")
    eq(ns.casting, nil, "stuck cast cleared")
    UnitCastingInfo, UnitChannelInfo = oldC, oldCh
end)

test("the spell being cast lights up, then goes back", function()
    SetProfile()
    ns.db.footerSide = "BOTTOM"
    ns:SelectTab("clicks")
    ns:RefreshBindings()
    local p = ns.panel
    local function RowState(name)
        for _, r in ipairs(p.rows) do
            if r:IsShown() and r.binding and r.binding.name == name then return r.state end
        end
    end
    Hold("SHIFT")
    ns:UNIT_SPELLCAST_START("player", "guid", 2061)
    eq(RowState("Flash Heal"), ns.CASTING, "flash heal lit while casting")
    eq(RowState("Power Word: Shield"), ns.OUT, "others dim while casting")
    eq(p.parts.LeftButton.binding.name, "Flash Heal", "mouse shows the cast button")
    ns:UNIT_SPELLCAST_SUCCEEDED("player", "guid", 2061)
    eq(RowState("Flash Heal"), ns.CASTING, "still lit until STOP")
    ns:UNIT_SPELLCAST_START("target", "g2", 139)
    eq(RowState("Flash Heal"), ns.CASTING, "other units ignored")
    ns:UNIT_SPELLCAST_STOP("player", "guid", 2061)
    eq(RowState("Flash Heal"), ns.READY, "back to ready")
    eq(RowState("Power Word: Shield"), ns.READY, "shield ready again")
    Hold()
    ns:UNIT_SPELLCAST_SUCCEEDED("player", "g3", 139)
    eq(RowState("Renew"), ns.CASTING, "instant flash")
    ns:UNIT_SPELLCAST_STOP("player", "g3", 139)
    eq(RowState("Renew"), ns.CASTING, "flash not cut by STOP")
    ns:ClearCasting()
    eq(RowState("Renew"), ns.READY, "flash over")
end)

test("options page builds and refreshes", function()
    ns:RefreshOptions()
    ok(ns.optionsPanel.charRows[1]:IsShown(), "my row")
    ns:Slash("options")
end)

---------------------------------------------------------------------------
-- Runner
---------------------------------------------------------------------------
local function RunAll()
    InstallFakes()
    local pass, fail = 0, 0
    for _, t in ipairs(tests) do
        ns.db.clickLayout = "list" -- a failed test must not leave the grid on for the next ones
        ns.db.collapsed = false
        ns.db.leftHanded, ns.forceMac = false, nil
        local good, err = pcall(t.fn)
        if good then pass = pass + 1; Out("PASS " .. t.name)
        else fail = fail + 1; Out("FAIL " .. t.name .. ": " .. tostring(err)) end
    end
    RemoveFakes()
    Out(string.format("DONE %d passed, %d failed", pass, fail))
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function()
    local good, err = pcall(RunAll)
    if not good then Out("FAIL runner crashed: " .. tostring(err)) end
end)
