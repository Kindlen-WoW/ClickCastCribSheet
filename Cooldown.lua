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
    local start, duration, onGCD
    if C_Spell and C_Spell.GetSpellCooldown then
        local info = C_Spell.GetSpellCooldown(spell)
        if not info then return nil end
        start, duration, onGCD = info.startTime, info.duration, info.isOnGCD
    elseif GetSpellCooldown then
        start, duration = GetSpellCooldown(spell)
    end
    if onGCD or not start or not duration or duration <= GCD or start <= 0 then return nil end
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

-- A cooldown started or ended: the poller redraws.
function ns:SPELL_UPDATE_COOLDOWN() self.cdDirty = true end
function ns:SPELL_UPDATE_CHARGES() self.cdDirty = true end
