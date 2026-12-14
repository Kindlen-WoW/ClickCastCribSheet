-- Click Cast Crib Sheet: spells on cooldown. A row, grid cell or mouse button whose spell is on
-- cooldown gets a grey icon and a red "(12s)", so the player does not try it.
-- The global cooldown is left out. A spell with a charge left is not on cooldown.
-- The game may hide cooldown numbers ("secret values", e.g. in combat): then nothing is shown.
local _, ns = ...

local GCD = 1.5 -- cooldowns this short are the global cooldown

-- The spell a row casts: click cast spell id, the spell a macro casts, or a key binding's spell name.
local function SpellOf(b)
    if not b or b.header or b.note then return nil end
    local info = b.info
    if info then
        if info.type == ns.TYPE.Spell then return info.actionID end
        if info.type == ns.TYPE.Macro and GetMacroSpell then return GetMacroSpell(info.actionID) end
        return nil
    end
    if b.spell then return b.spell end
    if b.macro and GetMacroSpell then return GetMacroSpell(b.macro) end
    if b.name and not b.name:find(":", 1, true) then return b.name end -- "Macro: x" etc. are not spells
end

-- Can the player cast this row's spell now? nil = yes (or the game cannot tell),
-- "spec" = not known (other spec, untrained), "now" = known but not usable now (wrong form, stance...).
-- Only rows that surely cast a spell are checked: click cast spells and macros, key bindings to a spell
-- (b.spell) or a macro (b.macro). Lack of mana does not count.
local function SpellOff(b)
    local spell
    if b.info then spell = SpellOf(b) else
        spell = b.spell or (b.macro and GetMacroSpell and GetMacroSpell(b.macro))
    end
    if not spell then return nil end
    local id = spell
    if type(spell) == "string" then
        local api = C_Spell and C_Spell.GetSpellInfo
        if not api then return nil end
        local info = api(spell)
        if not info then return "spec" end -- the game finds spell names only in your spellbook
        id = info.spellID
    end
    if not ns.SpellKnown(id) then return "spec" end
    local usable = C_Spell and C_Spell.IsSpellUsable
    if usable then
        local ok, yes, noMana = pcall(usable, id)
        if ok and not (issecretvalue and (issecretvalue(yes) or issecretvalue(noMana))) and not yes and not noMana then
            return "now"
        end
    end
end

-- Mark rows whose spell cannot be cast now (b.unknown, reason in b.off). Returns true if any changed.
function ns:CheckSpellStates()
    self.usableDirty = false
    local changed = false
    for _, list in ipairs({ self.bindings, self.keyItems }) do
        for _, b in ipairs(list or {}) do
            if not b.header and not b.note and not b.otherSpec then
                local ok, off = pcall(SpellOff, b)
                off = ok and off or nil
                if off ~= b.off then changed = true end
                b.off, b.unknown = off, off and true or nil
            end
        end
    end
    return changed
end

-- "/ccc why <name>": print everything the "can cast now" check sees for matching rows (for bug reports).
function ns:ExplainSpell(text)
    text = (text or ""):lower()
    if text == "" then return self:Print("Usage: /ccc why <spell name>") end
    self:RefreshKeybinds()
    local function v(f, ...)
        if not f then return "no API" end
        local ok, a, b = pcall(f, ...)
        if not ok then return "error" end
        if issecretvalue and (issecretvalue(a) or issecretvalue(b)) then return "secret" end
        return tostring(a) .. (b ~= nil and (", " .. tostring(b)) or "")
    end
    local group, nGroups, specName = ns.SpecInfo()
    self:Print(string.format("Spec group %s of %s, name %s", tostring(group), tostring(nGroups), tostring(specName)))
    local n = 0
    for _, list in ipairs({ self.bindings or {}, self.keyItems or {} }) do
        for _, b in ipairs(list) do
            if not b.header and not b.note and (b.name or ""):lower():find(text, 1, true) then
                n = n + 1
                local spell = SpellOf(b)
                local id = spell
                if type(spell) == "string" and C_Spell and C_Spell.GetSpellInfo then
                    local info = C_Spell.GetSpellInfo(spell)
                    id = info and info.spellID
                end
                self:Print(string.format("|cffffd100%s|r = %s  (%s)", b.comboText or "?", b.name or "?",
                    b.info and "click cast" or ("binding: " .. tostring(b.command))))
                self:Print(string.format("  spell=%s macro=%s id=%s  greyed=%s", tostring(b.spell), tostring(b.macro),
                    tostring(id), tostring(b.off)))
                if id and type(id) == "number" then
                    self:Print(string.format("  IsSpellKnown=%s  IsPlayerSpell=%s  InSpellBook=%s  Usable=%s",
                        v(C_SpellBook and C_SpellBook.IsSpellKnown, id), v(IsPlayerSpell, id),
                        v(C_SpellBook and C_SpellBook.IsSpellInSpellBook, id), v(C_Spell and C_Spell.IsSpellUsable, id)))
                end
                if spell and C_Spell and C_Spell.GetSpellCooldown then
                    local ok, info = pcall(C_Spell.GetSpellCooldown, spell)
                    if ok and type(info) == "table" then
                        local function sv(x) return (issecretvalue and issecretvalue(x)) and "secret" or tostring(x) end
                        self:Print(string.format("  Cooldown start=%s duration=%s onGCD=%s active=%s  left=%s",
                            sv(info.startTime), sv(info.duration), sv(info.isOnGCD), sv(info.isActive),
                            tostring(self:CooldownLeft(b))))
                    end
                end
                if b.key and GetBindingAction then
                    self:Print("  GetBindingAction(" .. b.key .. ") = " .. tostring(GetBindingAction(b.key)))
                end
            end
        end
    end
    if n == 0 then self:Print("No row matches \"" .. text .. "\".") end
end

-- Forms, stances and spells learned change what can be cast: the poller checks again.
function ns:SPELL_UPDATE_USABLE() self.usableDirty = true end
ns.UPDATE_SHAPESHIFT_FORM = ns.SPELL_UPDATE_USABLE

-- Why a row is greyed, for its label.
function ns.OffText(b)
    if b.otherSpec then return "other spec" end
    return b.off == "now" and "not usable now" or "not in this spec"
end

local function Read(spell)
    local api = C_Spell and C_Spell.GetSpellCharges
    local ch = api and api(spell)
    if ch and ch.currentCharges and ch.currentCharges > 0 then return nil end
    -- Best: the spell's own cooldown, without the global cooldown (ignoreGCD = true).
    local dur = C_Spell and C_Spell.GetSpellCooldownDuration
    local obj = dur and dur(spell, true)
    if obj and obj.GetRemainingDuration and not (obj.HasSecretValues and obj:HasSecretValues()) then
        local left = obj:GetRemainingDuration()
        if type(left) == "number" and left > 0 and (obj:GetTotalDuration() or 0) > GCD then return left end
        return nil
    end
    local start, duration
    if C_Spell and C_Spell.GetSpellCooldown then
        local info = C_Spell.GetSpellCooldown(spell)
        if not info then return nil end
        start, duration = info.startTime, info.duration
    elseif GetSpellCooldown then
        start, duration = GetSpellCooldown(spell)
    end
    -- isOnGCD is not used: right after a cast it can be true while the spell's own cooldown runs.
    if not start or not duration or duration <= GCD or start <= 0 then return nil end
    local left = start + duration - GetTime()
    if left > 0 then return left end
end

-- Seconds left on this row's cooldown, or nil. Never errors (secret values are compared in pcall).
function ns:CooldownLeft(b)
    if ns.CooldownOverride then return ns.CooldownOverride(b) end -- tests
    local spell = SpellOf(b)
    if not spell then return nil end
    local ok, left = pcall(Read, spell)
    if ok and type(left) == "number" then
        self.cdShown = true
        return left
    end
end

function ns.CooldownTime(left)
    if left >= 3600 then return math.ceil(left / 3600) .. "h" end
    if left >= 60 then return math.ceil(left / 60) .. "m" end
    return math.ceil(left) .. "s"
end

-- " (12s)" in red, or "".
function ns:CooldownTag(b)
    local left = self:CooldownLeft(b)
    return left and (" |cffff5050(" .. ns.CooldownTime(left) .. ")|r") or ""
end

-- A cooldown started or ended: the poller redraws, and keeps redrawing for a few seconds. The game
-- does not always send an event when the global cooldown ends and the spell's own cooldown shows.
local WATCH = 3
function ns:SPELL_UPDATE_COOLDOWN()
    self.cdDirty = true
    self.cdWatchUntil = GetTime() + WATCH
end
ns.SPELL_UPDATE_CHARGES = ns.SPELL_UPDATE_COOLDOWN

-- Should the poller redraw for cooldowns now?
function ns:CooldownTicking()
    return self.cdShown or self.cdDirty or (self.cdWatchUntil ~= nil and GetTime() < self.cdWatchUntil)
end
