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
    if b.name and not b.name:find(":", 1, true) then return b.name end -- "Macro: x" etc. are not spells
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
