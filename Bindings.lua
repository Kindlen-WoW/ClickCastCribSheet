-- Click Cast Crib Sheet: read the game's click casting profile and match it to held modifier keys.
local _, ns = ...

-- Modifier keys, in display order.
ns.MODS = { "SHIFT", "CTRL", "ALT", "META" }
ns.MOD_LABEL = { SHIFT = "Shift", CTRL = "Ctrl", ALT = "Alt", META = "Cmd" }

-- Mouse buttons, in display and sort order.
ns.BUTTONS = { "LeftButton", "RightButton", "MiddleButton", "Button4", "Button5" }
ns.BUTTON_LABEL = {
    LeftButton = "Left", RightButton = "Right", MiddleButton = "Middle",
    Button4 = "Button 4", Button5 = "Button 5",
}
local BUTTON_ORDER = {}
for i, b in ipairs(ns.BUTTONS) do BUTTON_ORDER[b] = i end

-- Bits used only when the game has no GetStringFromModifiers (a guess; the string is preferred).
local FALLBACK_BITS = { SHIFT = 0x1, CTRL = 0x2, ALT = 0x4, META = 0x8 }

-- These are looked up at call time so the tests can replace them.
function ns.IsDown(mod)
    if mod == "SHIFT" then return IsShiftKeyDown() and true or false end
    if mod == "CTRL" then return IsControlKeyDown() and true or false end
    if mod == "ALT" then return IsAltKeyDown() and true or false end
    if mod == "META" then return IsMetaKeyDown and IsMetaKeyDown() and true or false end
    return false
end

-- Canonical key for a set of modifiers, e.g. "SHIFT-CTRL-". "" means no modifiers.
function ns.ModKey(set)
    local parts = {}
    for _, m in ipairs(ns.MODS) do
        if set[m] then parts[#parts + 1] = m .. "-" end
    end
    return table.concat(parts)
end

function ns.ModCount(set)
    local n = 0
    for _, m in ipairs(ns.MODS) do if set[m] then n = n + 1 end end
    return n
end

-- The game's modifier number -> { SHIFT = true, ... }
function ns.ParseModifiers(mods)
    local set = {}
    mods = tonumber(mods) or 0
    if mods == 0 then return set end
    local str = GetStringFromModifiers and GetStringFromModifiers(mods)
    if type(str) == "string" and str ~= "" then
        str = str:upper()
        if str:find("SHIFT", 1, true) then set.SHIFT = true end
        if str:find("CTRL", 1, true) then set.CTRL = true end
        if str:find("ALT", 1, true) then set.ALT = true end
        if str:find("META", 1, true) or str:find("CMD", 1, true) then set.META = true end
    else
        for m, bit in pairs(FALLBACK_BITS) do
            if math.floor(mods / bit) % 2 == 1 then set[m] = true end
        end
    end
    return set
end

-- "Shift + Ctrl + Right"
function ns.ComboText(set, button)
    local parts = {}
    for _, m in ipairs(ns.MODS) do
        if set[m] then parts[#parts + 1] = ns.MOD_LABEL[m] end
    end
    parts[#parts + 1] = ns.BUTTON_LABEL[button] or tostring(button)
    return table.concat(parts, " + ")
end

---------------------------------------------------------------------------
-- What a binding does: name and icon
---------------------------------------------------------------------------
local TYPE = (Enum and Enum.ClickBindingType) or { None = 0, Spell = 1, Macro = 2, Interaction = 3, PetAction = 4 }
local INTERACTION = (Enum and Enum.ClickBindingInteraction) or { Target = 1, OpenContextMenu = 2 }
ns.TYPE = TYPE

local QUESTION = 134400 -- Interface\Icons\INV_Misc_QuestionMark

local function SpellNameIcon(id)
    local name, icon
    if C_Spell and C_Spell.GetSpellName then
        name = C_Spell.GetSpellName(id)
        icon = C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(id)
    elseif GetSpellInfo then
        local n, _, i = GetSpellInfo(id)
        name, icon = n, i
    end
    return name or ("Spell #" .. tostring(id)), icon or QUESTION
end

function ns.DescribeBinding(info)
    local t, id = info.type, info.actionID
    if t == TYPE.Spell then
        return SpellNameIcon(id)
    elseif t == TYPE.Macro then
        local name, icon = GetMacroInfo and GetMacroInfo(id)
        return (name and ("Macro: " .. name)) or ("Macro #" .. tostring(id)), icon or QUESTION
    elseif t == TYPE.Interaction then
        if id == INTERACTION.Target then
            return "Target unit", "Interface\\Icons\\Ability_Hunter_SniperShot"
        elseif id == INTERACTION.OpenContextMenu then
            return "Open unit menu", "Interface\\Icons\\INV_Misc_Note_01"
        end
        return "Interaction #" .. tostring(id), QUESTION
    elseif t == TYPE.PetAction then
        local name, icon, isToken = GetPetActionInfo and GetPetActionInfo(id)
        if name and isToken and _G[name] then name = _G[name] end
        return (name and ("Pet: " .. name)) or ("Pet action #" .. tostring(id)), icon or QUESTION
    end
    return "Unknown", QUESTION
end

---------------------------------------------------------------------------
-- Reading the profile
---------------------------------------------------------------------------
ns.bindings = {}

local function SortBindings(a, b)
    if a.modCount ~= b.modCount then return a.modCount < b.modCount end
    if a.modKey ~= b.modKey then
        -- Same count: order by the first modifier in MODS order.
        for _, m in ipairs(ns.MODS) do
            if (a.mods[m] or false) ~= (b.mods[m] or false) then return a.mods[m] == true end
        end
    end
    local oa, ob = BUTTON_ORDER[a.button] or 99, BUTTON_ORDER[b.button] or 99
    if oa ~= ob then return oa < ob end
    return tostring(a.button) < tostring(b.button)
end

-- Does the player have this spell right now? (false for the other spec's spells, and untrained ones)
-- The spellbook decides (checked in game, 0.7.15): IsSpellKnown said no to Ghost Wolf, which was in the
-- spellbook and castable; the other spec's Riptide is not in the spellbook. IsSpellKnown is the fallback.
function ns.SpellKnown(id)
    if C_SpellBook and C_SpellBook.IsSpellInSpellBook then
        local ok, inBook = pcall(C_SpellBook.IsSpellInSpellBook, id)
        if ok and type(inBook) == "boolean" then return inBook end
    end
    if C_SpellBook and C_SpellBook.IsSpellKnown then
        local ok, known = pcall(C_SpellBook.IsSpellKnown, id)
        if ok then return known and true or false end
    end
    return true -- the game cannot tell us: assume yes
end

-- One list row from a click binding info { type, actionID, button, modifiers }.
function ns.MakeClickRow(info)
    local mods = ns.ParseModifiers(info.modifiers)
    local name, icon = ns.DescribeBinding(info)
    return {
        info = info,
        button = info.button,
        mods = mods,
        modKey = ns.ModKey(mods),
        modCount = ns.ModCount(mods),
        name = name,
        icon = icon,
        comboText = ns.ComboText(mods, info.button),
        unknown = info.type == TYPE.Spell and not ns.SpellKnown(info.actionID) or nil,
    }
end

function ns.ReadProfile()
    if not (C_ClickBindings and C_ClickBindings.GetProfileInfo) then return {} end
    local ok, infos = pcall(C_ClickBindings.GetProfileInfo)
    if not ok or type(infos) ~= "table" then return {} end
    local list = {}
    for _, info in ipairs(infos) do
        if info.type ~= TYPE.None and info.button then list[#list + 1] = ns.MakeClickRow(info) end
    end
    table.sort(list, SortBindings)
    return list
end
ns.SortBindings = SortBindings

---------------------------------------------------------------------------
-- Dual spec: remember each spec's click casts, so the other spec's list can be shown (greyed) if the game
-- swaps whole lists when you change spec. Saved in db.chars[me].specProfiles[specGroup].
---------------------------------------------------------------------------
function ns.ActiveSpecGroup()
    local f = C_SpecializationInfo and C_SpecializationInfo.GetActiveSpecGroup
    local ok, g = pcall(f or error)
    return ok and tonumber(g) or nil
end

-- Dual spec for the header: group (1 or 2), number of groups, and the spec's name and icon when the game
-- has one (classic talent trees may have no named specialization: then name is nil).
function ns.SpecInfo()
    local group = ns.ActiveSpecGroup()
    local okN, n = pcall(GetNumSpecGroups or error)
    n = okN and tonumber(n) or 1
    local name, icon
    local S = C_SpecializationInfo
    local okI, index = pcall(S and S.GetSpecialization or GetSpecialization or error, false, false, group)
    if okI and type(index) == "number" and index > 0 then
        local okS, _, specName, _, specIcon = pcall(S and S.GetSpecializationInfo or GetSpecializationInfo or error, index)
        if okS and type(specName) == "string" and specName ~= "" then name, icon = specName, specIcon end
    end
    return group, n, name, icon
end

local function InfoKey(i)
    return table.concat({ tostring(i.type), tostring(i.actionID), tostring(i.button), tostring(i.modifiers) }, ":")
end

function ns:RememberSpecProfile()
    local group = ns.ActiveSpecGroup()
    local me = self.db and self.charKey and self.db.chars[self.charKey]
    if not group or not me then return end
    if self.specSettleUntil and GetTime() < self.specSettleUntil then return end -- spec just changed
    me.specProfiles = me.specProfiles or {}
    local saved = {}
    for _, b in ipairs(self.bindings) do
        local i = b.info
        saved[#saved + 1] = { type = i.type, actionID = i.actionID, button = i.button, modifiers = i.modifiers }
    end
    me.specProfiles[group] = saved
end

-- Click casts saved for the other spec(s) that are not in the current list. Shown greyed.
function ns:OtherSpecRows()
    local group = ns.ActiveSpecGroup()
    local me = self.db and self.charKey and self.db.chars[self.charKey]
    if not group or not me or not me.specProfiles then return {} end
    local have = {}
    for _, b in ipairs(self.bindings) do have[InfoKey(b.info)] = true end
    local rows = {}
    for g, saved in pairs(me.specProfiles) do
        if g ~= group then
            for _, info in ipairs(saved) do
                local k = InfoKey(info)
                if not have[k] then
                    have[k] = true
                    local row = ns.MakeClickRow(info)
                    row.unknown, row.otherSpec = true, true
                    rows[#rows + 1] = row
                end
            end
        end
    end
    table.sort(rows, SortBindings)
    return rows
end

function ns:RefreshBindings()
    self.bindings = ns.ReadProfile()
    self:RememberSpecProfile()
    self.otherSpecRows = self:OtherSpecRows()
    self:CheckSpellStates()
    self.usesMeta = false
    for _, b in ipairs(self.bindings) do
        if b.mods.META then self.usesMeta = true end
    end
    self:UpdateHeld(true)
end

-- Read the profile again whenever the game's Click Casting window changes it.
function ns:InitBindingHooks()
    if not C_ClickBindings then return end
    for _, fn in ipairs({ "SetProfileByInfo", "ResetCurrentProfile" }) do
        if C_ClickBindings[fn] then
            hooksecurefunc(C_ClickBindings, fn, function() ns:RefreshBindings() end)
        end
    end
end

---------------------------------------------------------------------------
-- Matching against held keys
---------------------------------------------------------------------------
-- READY: fires now. NEXT: hold more keys to reach it. OUT: the held keys rule it out.
ns.READY, ns.NEXT, ns.OUT, ns.CASTING = "ready", "next", "out", "casting"
ns.UNKNOWN = "unknown" -- a spell you do not know now (other spec)

function ns.Classify(required, held)
    for _, m in ipairs(ns.MODS) do
        if held[m] and not required[m] then return ns.OUT end
    end
    if ns.ModKey(required) == ns.ModKey(held) then return ns.READY end
    return ns.NEXT
end

function ns.HeldSet()
    local held = {}
    for _, m in ipairs(ns.MODS) do
        if ns.IsDown(m) then held[m] = true end
    end
    return held
end

-- Binding that fires for this button with exactly these held keys, or nil.
function ns:ReadyFor(button, held)
    local key = ns.ModKey(held)
    for _, b in ipairs(self.bindings) do
        if b.button == button and b.modKey == key then return b end
    end
end

-- How many bindings become READY if this one extra key is pressed too.
function ns:CountWithExtra(mod, held)
    local want = {}
    for m in pairs(held) do want[m] = true end
    want[mod] = true
    local key, n = ns.ModKey(want), 0
    for _, b in ipairs(self.bindings) do
        if b.modKey == key and not b.unknown then n = n + 1 end
    end
    return n
end

function ns:UpdateHeld(force)
    local held = ns.HeldSet()
    local key = ns.ModKey(held)
    if not force and key == self.heldKey then return end
    self.held, self.heldKey = held, key
    if self.UpdatePanel then self:UpdatePanel() end
    if self.hoverWatcher and self.hoverWatcher:IsShown() then self:CheckHover() end
end
