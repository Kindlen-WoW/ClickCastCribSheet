-- Click Cast Crib Sheet: while you cast, the row (and mouse button, and key) for that spell lights up blue.
-- Cast-time and channelled spells stay lit until the cast ends. Instant spells flash briefly.
local _, ns = ...

local FLASH = 0.6 -- seconds an instant cast stays lit

local function SafeNumber(v)
    if issecretvalue and issecretvalue(v) then return nil end
    return type(v) == "number" and v or nil
end

local function SpellName(id)
    return (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)) or (GetSpellInfo and GetSpellInfo(id))
end

-- Is this list row (click cast or key binding) the spell being cast?
function ns:IsCastingRow(b)
    local c = self.casting
    if not c or not b or b.header or b.note then return false end
    if b.info and b.info.type == ns.TYPE.Spell and b.info.actionID == c.spellID then return true end
    return c.name ~= nil and b.name == c.name
end

-- Is this cast on one of our lists? Spells that are not (hidden server spells, procs, buff
-- refreshes) must be ignored, or every row would dim for a moment and the panel would blink.
function ns:IsListedCast(c)
    local saved = self.casting
    self.casting = c
    local found = false
    for _, list in ipairs({ self.bindings, self.keyItems, self.mouseRows }) do
        for _, b in ipairs(list or {}) do
            if self:IsCastingRow(b) then found = true; break end
        end
        if found then break end
    end
    self.casting = saved
    return found
end

function ns:SetCasting(spellID, flash)
    local id = SafeNumber(spellID)
    if not id then return end
    local token = {}
    local c = { spellID = id, name = SpellName(id), token = token, flashing = flash or nil }
    if not self:IsListedCast(c) then
        if self.debug then self:Print("debug: ignored cast " .. tostring(c.name) .. " (" .. id .. ")") end
        return
    end
    if self.debug then self:Print("debug: cast " .. tostring(c.name) .. " (" .. id .. ")") end
    self.casting = c
    self:UpdatePanel()
    if flash and C_Timer and C_Timer.After then
        C_Timer.After(FLASH, function()
            if ns.casting and ns.casting.token == token then ns:ClearCasting() end
        end)
    end
end

function ns:ClearCasting()
    if not self.casting then return end
    self.casting = nil
    self:UpdatePanel()
end

function ns:UNIT_SPELLCAST_START(unit, _, spellID)
    if unit == "player" then self:SetCasting(spellID) end
end
ns.UNIT_SPELLCAST_CHANNEL_START = ns.UNIT_SPELLCAST_START

-- Instant spells have no START: flash them. Cast-time spells wait for STOP.
function ns:UNIT_SPELLCAST_SUCCEEDED(unit, _, spellID)
    if unit == "player" and not self.casting then self:SetCasting(spellID, true) end
end

function ns:UNIT_SPELLCAST_STOP(unit)
    if unit == "player" and self.casting and not self.casting.flashing then self:ClearCasting() end
end
ns.UNIT_SPELLCAST_CHANNEL_STOP = ns.UNIT_SPELLCAST_STOP
ns.UNIT_SPELLCAST_INTERRUPTED = ns.UNIT_SPELLCAST_STOP
ns.UNIT_SPELLCAST_FAILED = ns.UNIT_SPELLCAST_STOP

ns.CAST_EVENTS = { "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_SUCCEEDED",
    "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_FAILED" }
