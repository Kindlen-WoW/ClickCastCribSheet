-- Click Cast Crib Sheet: live input and toggle states.
--   * Pressed keys and mouse buttons light up blue, and go dark again when released (polled 20 times a
--     second, because key-up events do not reach a listener that passes keys on).
--   * Mouse wheel camera zoom flashes the middle button.
--   * Toggle bindings say what they will do now: "Show Enemy Nameplates Off" while they are shown.
--     Only toggles the game can report are labelled. Autorun and walk/run cannot be read, so they are not.
local _, ns = ...

local WHEEL_FLASH = 0.3
local STATE_POLL = 0.25
local INPUT_POLL = 0.05 -- 20 times a second: looks instant, costs almost nothing

ns.mouseDown = {}  -- "MiddleButton" = true while held
ns.wheelUntil = 0  -- GetTime() until which the wheel flash shows

---------------------------------------------------------------------------
-- Toggle states
---------------------------------------------------------------------------
local function CVarOn(name)
    if C_CVar and C_CVar.GetCVarBool then return C_CVar.GetCVarBool(name) and true or false end
    return GetCVar and GetCVar(name) == "1"
end

-- command -> function returning the label to add. Each says what the key will do NOW.
local function OnOff(on) return on and " |cffff8080Off|r" or " |cff80ff80On|r" end
local TOGGLES = {
    TOGGLESHEATH = function()
        local s = GetSheathState and GetSheathState()
        if not s then return nil end
        return s == 1 and ": |cff80ff80Draw|r" or ": |cffff8080Sheathe|r"
    end,
    NAMEPLATES = function() return OnOff(CVarOn("nameplateShowEnemies")) end,
    FRIENDNAMEPLATES = function() return OnOff(CVarOn("nameplateShowFriends")) end,
    TOGGLESOUND = function() return OnOff(CVarOn("Sound_EnableAllSound")) end,
    TOGGLEMUSIC = function() return OnOff(CVarOn("Sound_EnableMusic")) end,
    TOGGLEFPS = function()
        local f = _G.FramerateFrame or _G.FramerateLabel
        if not f then return nil end
        return OnOff(f:IsShown())
    end,
}
ns.TOGGLES = TOGGLES

-- Name to show for a binding command: with "On"/"Off" (or similar) for toggles.
function ns.ToggleLabel(command, name)
    local fn = command and TOGGLES[command]
    if not fn then return name end
    local ok, extra = pcall(fn)
    if not ok or not extra then return name end
    return tostring(name) .. extra
end

-- The name to show for a list row.
function ns.DisplayName(b)
    if b and b.command and not b.info then return ns.ToggleLabel(b.command, b.name) end
    return b and b.name
end

local function ToggleSignature()
    local t = {}
    for cmd in pairs(TOGGLES) do t[#t + 1] = ns.ToggleLabel(cmd, "") or "" end
    table.sort(t)
    return table.concat(t, "|")
end

---------------------------------------------------------------------------
-- Hooks: wheel zoom
---------------------------------------------------------------------------
local function Changed() if ns.UpdatePanel then ns:UpdatePanel() end end

local function Hook(name, fn)
    if type(_G[name]) == "function" then hooksecurefunc(name, fn) end
end

function ns:InitInputHooks()
    local function Wheel()
        ns.wheelUntil = GetTime() + WHEEL_FLASH
        Changed()
    end
    Hook("CameraZoomIn", function() ns.wheelDir = "MOUSEWHEELUP"; Wheel() end)
    Hook("CameraZoomOut", function() ns.wheelDir = "MOUSEWHEELDOWN"; Wheel() end)
    -- Minimap zoom (often on Shift + wheel): flash the wheel key it is bound to with the held keys.
    -- Every way to zoom the minimap ends in Minimap:SetZoom, so that is hooked.
    if Minimap and Minimap.SetZoom and Minimap.GetZoom then
        local last = Minimap:GetZoom()
        hooksecurefunc(Minimap, "SetZoom", function(_, zoom)
            local was = last
            last = zoom
            if type(zoom) ~= "number" or type(was) ~= "number" or zoom == was then return end
            if ns:WheelFired(zoom > was and "MINIMAPZOOMIN" or "MINIMAPZOOMOUT") then Wheel() end
        end)
    end
end

-- A wheel binding ran this command: find the wheel key for it with the held keys. True if found.
function ns:WheelFired(command)
    if not GetBindingAction then return false end
    local prefix = ns.HeldPrefix(self.held or {})
    for _, base in ipairs({ "MOUSEWHEELUP", "MOUSEWHEELDOWN" }) do
        if GetBindingAction(prefix .. base) == command then
            self.wheelDir = base
            return true
        end
    end
    return false
end

function ns:WheelFlashing()
    return GetTime() < (self.wheelUntil or 0)
end

---------------------------------------------------------------------------
-- Polling (only while the panel is on screen)
---------------------------------------------------------------------------
local MOUSE_BUTTONS = { "LeftButton", "RightButton", "MiddleButton", "Button4", "Button5" }

-- One step of polling. Returns true if anything on screen must change.
function ns:PollInput()
    local changed = false
    -- Mouse buttons
    if IsMouseButtonDown then
        for _, b in ipairs(MOUSE_BUTTONS) do
            local down = IsMouseButtonDown(b) and true or nil
            if down ~= self.mouseDown[b] then
                self.mouseDown[b] = down
                changed = true
            end
        end
    end
    -- Keys let go
    local kb = self.panel and self.panel.keyboard
    if kb and IsKeyDown then
        for key in pairs(kb.pressed) do
            if not IsKeyDown(key) then
                kb.pressed[key] = nil
                changed = true
            end
        end
    end
    -- Pointer over a unit frame, the world, or other UI (Click Cast tab only)
    local ctx = (self.db.tab == "clicks") and self:MouseContext() or nil
    if ctx ~= self.mouseContext then
        self.mouseContext = ctx
        changed = true
    end
    -- A cast with no "stopped" event (seen after login): clear it when the game says no cast is running.
    local c = self.casting
    if c and not c.flashing and UnitCastingInfo and UnitChannelInfo
        and not UnitCastingInfo("player") and not UnitChannelInfo("player") then
        if self.debug then self:Print("debug: cleared a stuck cast " .. tostring(c.name)) end
        self.casting = nil
        changed = true
    end
    -- Wheel flash ended
    if self.wheelWasFlashing and not self:WheelFlashing() then changed = true end
    self.wheelWasFlashing = self:WheelFlashing()
    return changed
end

function ns:CreateInputPoller(parent)
    local f = CreateFrame("Frame", nil, parent)
    local since, sinceInput, cdSince = 0, 0, 0
    f:SetScript("OnUpdate", function(_, elapsed)
        sinceInput = sinceInput + elapsed
        if sinceInput < INPUT_POLL then return end
        elapsed, sinceInput = sinceInput, 0
        local changed = ns:PollInput()
        since = since + elapsed
        if since >= STATE_POLL then
            since = 0
            local sig = ToggleSignature()
            if sig ~= ns.toggleSig then
                ns.toggleSig = sig
                changed = true
            end
        end
        -- Cooldowns count down: redraw twice a second while one is shown, or after a cooldown event.
        cdSince = cdSince + elapsed
        if (ns.cdShown or ns.cdDirty) and cdSince >= 0.5 then
            cdSince, ns.cdDirty = 0, false
            changed = true
        end
        if ns.usableDirty and ns:CheckSpellStates() then changed = true end
        if changed then ns:UpdatePanel() end
    end)
    return f
end

-- Paint pressed mouse buttons (and the wheel flash on the middle button) on a mouse picture.
function ns:PaintMousePress(mouse)
    if not mouse then return end
    for button, part in pairs(mouse.parts) do
        if self.mouseDown[button] then -- a click (the wheel too): the button turns blue
            part:SetColors(ns.COLORS.PRESSED, ns.COLORS.PRESSED_EDGE)
        end
    end
    -- A turn of the wheel: a blue arrow, up or down.
    local turning = self:WheelFlashing()
    for _, dir in ipairs({ "MOUSEWHEELUP", "MOUSEWHEELDOWN" }) do
        if mouse[dir] then mouse[dir]:SetShown(turning and self.wheelDir == dir) end
    end
end
