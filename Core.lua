-- Click Cast Crib Sheet: core setup, saved data, events, slash commands.
local ADDON, ns = ...
ClickCastCribSheet = ns -- public handle (used by the test addon)

local GetMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
ns.version = (GetMeta and GetMeta(ADDON, "Version")) or "dev"

function ns:Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff66ccffClick Cast Crib Sheet:|r " .. tostring(msg))
end

---------------------------------------------------------------------------
-- Saved data
---------------------------------------------------------------------------
local DEFAULTS = {
    locked = false,  -- panel cannot be dragged
    scale = 1.0,
    point = nil,     -- { point, relPoint, x, y }
    dimAlpha = 0.15, -- rows that the held modifiers rule out
    nextAlpha = 0.55, -- rows that need more modifiers
    footerSide = "BOTTOM", -- where the keys and mouse go: BOTTOM, TOP, LEFT, RIGHT
    newCharShown = true,   -- panel open for characters not seen before
    tab = "clicks",        -- open tab: "clicks" or "keys"
    keyboardSide = "BOTTOM",   -- Keybinding tab: where the keyboard goes (BOTTOM, TOP, LEFT, RIGHT, NONE)
    hideVisibleBars = false,   -- Keybinding tab: leave out keys whose action bar is on screen
    hoverPopup = false,        -- mouse pop-up next to the pointer over unit frames
    hoverSkipDefaults = true,  -- ...but not when the held keys only give Target / Open Menu
    hoverTextOnly = false,     -- tooltip shows "Left: Flash Heal" lines instead of the mouse picture
    hoverScale = 1.0,          -- size of the mouse pop-up (own setting, apart from the panel)
    clickLayout = "list",      -- Click Cast tab: "list" (one row per cast) or "grid" (buttons x Shift/Ctrl/Alt)
    gridClickOnly = false,     -- grid view: click casts only (the "Grid - Cast only" view) (no key bindings or game defaults, one-part cells)
    collapsed = false,         -- panel minimized to its header ("-" button)
    leftHanded = false,        -- mouse picture mirrored: thumb buttons on the right
    swapButtons = true,        -- left-handed: the game's Left click is under the index finger (buttons swapped in Windows)
}
ns.DEFAULTS = DEFAULTS
ns.DB_VERSION = 2

-- "Name-Realm" for the logged-in character.
function ns.CharKey()
    local name = UnitName("player") or "Unknown"
    local realm = (GetRealmName and GetRealmName()) or ""
    realm = realm:gsub("%s", "")
    return realm ~= "" and (name .. "-" .. realm) or name
end

-- Fill missing fields and upgrade old data.
-- Never drop or rename a saved field without a migration here.
--   v1 -> v2: one account-wide "shown" became a per-character setting in "chars".
--             The v1 value is kept for every character that logs in (newCharShown).
function ns:InitDB()
    local fresh = ClickCastCribSheetDB == nil
    ClickCastCribSheetDB = ClickCastCribSheetDB or {}
    local db = ClickCastCribSheetDB
    -- Help tour: shown once on a first install only. Players who had the addon before 0.7.13 skip it.
    if db.tourSeen == nil then db.tourSeen = not fresh end
    if (db.dbVersion or 1) < 2 and db.shown ~= nil then
        db.newCharShown = db.shown and true or false
        db.shown = nil
    end
    for k, v in pairs(DEFAULTS) do
        if db[k] == nil then db[k] = v end
    end
    db.chars = db.chars or {}
    db.myDefaults = db.myDefaults or {} -- player fixes to Defaults.lua: command -> { keys }
    db.minimap = db.minimap or {}
    if db.minimap.hide == nil then db.minimap.hide = false end
    if db.minimap.angle == nil then db.minimap.angle = 225 end
    db.dbVersion = ns.DB_VERSION
    self.db = db

    -- Remember this character, so the options can list it.
    self.charKey = ns.CharKey()
    local me = db.chars[self.charKey]
    if not me then
        me = { shown = db.newCharShown }
        db.chars[self.charKey] = me
    end
    local _, class = UnitClass("player")
    me.class = class or me.class
    me.lastSeen = time()
    return db
end

-- Panel open for this character?
function ns:ShownForMe()
    local me = self.db.chars[self.charKey]
    return me and me.shown
end

function ns:SetShownForMe(show)
    self.db.chars[self.charKey].shown = show and true or false
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, ...)
    if ns[event] then ns[event](ns, ...) end
end)

-- Some events may not exist in every client. Skip those quietly.
function ns:RegisterEvent(event)
    pcall(events.RegisterEvent, events, event)
end

-- Events for one unit only: the game does not send other players' casts at all (cheaper in raids).
function ns:RegisterUnitEvent(event, unit)
    if not (events.RegisterUnitEvent and pcall(events.RegisterUnitEvent, events, event, unit)) then
        self:RegisterEvent(event)
    end
end

events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("ADDON_LOADED")
-- The game's Click Casting window loads on demand: hook it when it loads (see Panel.lua).
function ns:ADDON_LOADED(name)
    if name == "Blizzard_ClickBindingUI" and self.HookClickBindingFrame then self:HookClickBindingFrame() end
end
function ns:PLAYER_LOGIN()
    self:InitDB()
    self:InitBindingHooks()
    self:CreatePanel()
    self:InitInputHooks()
    self:CreateHoverPopup()
    self:CreateMinimapButton()
    self:BuildOptions()
    self:HookClickBindingFrame() -- if the game loaded it already
    for _, e in ipairs({ "MODIFIER_STATE_CHANGED", "SPELLS_CHANGED", "UPDATE_MACROS",
        "PLAYER_SPECIALIZATION_CHANGED", "ACTIVE_TALENT_GROUP_CHANGED", "CLICKBINDINGS_SET_HIGHLIGHTS_SHOWN",
        "UPDATE_BINDINGS", "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR",
        "PLAYER_ENTERING_WORLD", "SPELL_UPDATE_COOLDOWN", "SPELL_UPDATE_CHARGES", "PLAYER_REGEN_ENABLED",
        "SPELL_UPDATE_USABLE", "UPDATE_SHAPESHIFT_FORM" }) do
        self:RegisterEvent(e)
    end
    for _, e in ipairs(self.CAST_EVENTS) do self:RegisterUnitEvent(e, "player") end
    self:RefreshBindings()
    self:Print("v" .. self.version .. " loaded. Type /ccc for help.")
    self:MaybeFirstTour()
end

function ns:MODIFIER_STATE_CHANGED(key, down)
    if self.debug then self:Print("debug: modifier " .. tostring(key) .. " " .. tostring(down)) end
    self:UpdateHeld()
end
function ns:SPELLS_CHANGED()
    self:RefreshBindings()
    self:KeybindsChanged()
end
function ns:UPDATE_BINDINGS() self:KeybindsChanged() end
ns.ACTIONBAR_SLOT_CHANGED = ns.UPDATE_BINDINGS
ns.ACTIONBAR_PAGE_CHANGED = ns.UPDATE_BINDINGS
ns.UPDATE_BONUS_ACTIONBAR = ns.UPDATE_BINDINGS
ns.UPDATE_MACROS = ns.SPELLS_CHANGED
-- After a spec change the game may update the click casts a moment later. Do not save a spec's list
-- until things settle, then read again.
local SPEC_SETTLE = 1.5
function ns:ACTIVE_TALENT_GROUP_CHANGED()
    self.specSettleUntil = GetTime() + SPEC_SETTLE
    self:SPELLS_CHANGED()
    if C_Timer and C_Timer.After then
        C_Timer.After(SPEC_SETTLE + 0.1, function() ns:SPELLS_CHANGED() end)
    end
end
ns.PLAYER_SPECIALIZATION_CHANGED = ns.ACTIVE_TALENT_GROUP_CHANGED
ns.CLICKBINDINGS_SET_HIGHLIGHTS_SHOWN = ns.SPELLS_CHANGED
ns.PLAYER_ENTERING_WORLD = ns.SPELLS_CHANGED

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------
local HELP = {
    "/ccc - show or hide the panel (for this character)",
    "/ccc options - open the options window",
    "/ccc list | grid | gridcast | keys - switch view",
    "/ccc keydefaults reset - undo every \"this is the default\" fix",
    "/ccc minimap - show or hide the minimap button",
    "/ccc lock - lock or unlock the panel",
    "/ccc scale <0.5-2> - make the panel bigger or smaller",
    "/ccc reset - move the panel back to the middle",
    "/ccc refresh - read your click casts again",
    "/ccc dump - print every click cast in chat",
    "/ccc edit - open the game's Click Casting window",
    "/ccc tour - a short tour of the panel",
    "/ccc why <spell> - show why a spell is greyed or not (for bug reports)",
}

function ns:Slash(msg)
    local cmd, arg = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
    if cmd == "" or cmd == "show" or cmd == "toggle" then
        self:TogglePanel()
    elseif cmd == "options" or cmd == "config" then
        self:OpenOptions()
    elseif cmd == "clicks" or cmd == "keys" then
        if not self.panel:IsShown() then self:TogglePanel(true) end
        self:SelectTab(cmd)
    elseif cmd == "list" or cmd == "grid" or cmd == "gridcast" then
        if not self.panel:IsShown() then self:TogglePanel(true) end
        self:SelectView(cmd)
    elseif cmd == "keydefaults" and arg == "reset" then
        for k in pairs(self.db.myDefaults) do self.db.myDefaults[k] = nil end
        self:RefreshKeybinds()
        self:Print("Default key fixes cleared.")
    elseif cmd == "minimap" then
        self:SetMinimapButtonShown(self.db.minimap.hide)
    elseif cmd == "lock" then
        self.db.locked = not self.db.locked
        if self.RefreshOptions then self:RefreshOptions() end
        self:Print(self.db.locked and "Panel locked." or "Panel unlocked. Drag it to move it.")
    elseif cmd == "scale" then
        local n = tonumber(arg)
        if not n or n < 0.5 or n > 2 then return self:Print("Use a number from 0.5 to 2. Now: " .. self.db.scale) end
        self:SetScale(n)
    elseif cmd == "reset" then
        self.db.point = nil
        self:SetScale(1)
        self:ApplyPanelSettings()
        self:Print("Panel moved back to the middle.")
    elseif cmd == "tour" or cmd == "help" then
        self:StartTour()
    elseif cmd == "debug" then
        self.debug = not self.debug
        self:Print("Debug messages " .. (self.debug and "on. /ccc debug again to stop." or "off."))
    elseif cmd == "why" then
        self:ExplainSpell(arg)
    elseif cmd == "refresh" then
        self:RefreshBindings()
        self:Print(#self.bindings .. " click casts found.")
    elseif cmd == "edit" or cmd == "setup" then
        self:OpenClickCastSetup()
    elseif cmd == "dump" and self.db.tab == "keys" then
        self:RefreshKeybinds()
        for _, b in ipairs(self.keyItems) do
            if b.header then self:Print("|cffffd100" .. b.name .. "|r")
            elseif not b.note then self:Print(b.comboText .. " = " .. b.name) end
        end
    elseif cmd == "dump" then
        if #self.bindings == 0 then return self:Print("No click casts found. Set some in Game Menu > Click Casting.") end
        for _, b in ipairs(self.bindings) do self:Print(b.comboText .. " = " .. b.name) end
    else
        for _, line in ipairs(HELP) do self:Print(line) end
    end
end

SLASH_CLICKCASTCRIBSHEET1 = "/ccc"
SLASH_CLICKCASTCRIBSHEET2 = "/clickcast"
SlashCmdList.CLICKCASTCRIBSHEET = function(msg) ns:Slash(msg) end
