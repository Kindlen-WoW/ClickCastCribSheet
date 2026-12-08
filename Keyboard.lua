-- Click Cast Crib Sheet: the keyboard picture on the Keybinding tab.
-- Each key shows what it does with the modifier keys you hold now. Keys you press light up blue.
local _, ns = ...

local U, GAP = 30, 2
local STEP = U + GAP
local COLS = 15 -- every row is 15 key widths wide

-- { key, label, width }. key = nil: a cap that cannot be bound (Caps Lock) or a gap (no label).
-- mod = a modifier cap, lit while that modifier is held.
local ROWS = {
    { { "ESCAPE", "Esc" }, { gap = 0.5 }, { "F1" }, { "F2" }, { "F3" }, { "F4" }, { gap = 0.5 },
      { "F5" }, { "F6" }, { "F7" }, { "F8" }, { gap = 0.5 }, { "F9" }, { "F10" }, { "F11" }, { "F12" } },
    { { "`" }, { "1" }, { "2" }, { "3" }, { "4" }, { "5" }, { "6" }, { "7" }, { "8" }, { "9" }, { "0" },
      { "-" }, { "=" }, { "BACKSPACE", "Bksp", 2 } },
    { { "TAB", "Tab", 1.5 }, { "Q" }, { "W" }, { "E" }, { "R" }, { "T" }, { "Y" }, { "U" }, { "I" }, { "O" },
      { "P" }, { "[" }, { "]" }, { "\\", "\\", 1.5 } },
    { { nil, "Caps", 1.75 }, { "A" }, { "S" }, { "D" }, { "F" }, { "G" }, { "H" }, { "J" }, { "K" }, { "L" },
      { ";" }, { "'" }, { "ENTER", "Enter", 2.25 } },
    { { mod = "SHIFT", label = "Shift", w = 2.25 }, { "Z" }, { "X" }, { "C" }, { "V" }, { "B" }, { "N" }, { "M" },
      { "," }, { "." }, { "/" }, { mod = "SHIFT", label = "Shift", w = 2.75 } },
    { { mod = "CTRL", label = "Ctrl", w = 1.5 }, { mod = "ALT", label = "Alt", w = 1.5 },
      { "SPACE", "Space", 9 }, { mod = "ALT", label = "Alt", w = 1.5 }, { mod = "CTRL", label = "Ctrl", w = 1.5 } },
}

ns.KEYBOARD_W = COLS * STEP - GAP
ns.KEYBOARD_H = #ROWS * STEP + 6 - GAP + 34 -- + the "other keys" line

local PRESSED = { 0.2, 0.55, 1, 0.85 }
local PRESSED_EDGE = { 0.7, 0.9, 1, 1 }

-- "ALT-CTRL-SHIFT-": WoW's order for modifier prefixes.
function ns.HeldPrefix(held)
    return (held.ALT and "ALT-" or "") .. (held.CTRL and "CTRL-" or "") .. (held.SHIFT and "SHIFT-" or "")
end

-- Short text for a key cap with no icon: "Toggle Quest Log" -> "Quest".
local function Short(name)
    name = tostring(name or ""):gsub("^Toggle ", ""):gsub("^Macro: ", "")
    return name:sub(1, 5)
end

local function CapTooltip(cap)
    GameTooltip:SetOwner(cap, "ANCHOR_TOP")
    local key = ns.HeldPrefix(ns.held or {}) .. cap.key
    GameTooltip:AddLine(ns.KeyText(key), unpack(ns.COLORS.GOLD))
    if cap.action then
        GameTooltip:AddLine(cap.actionName or cap.action, 1, 1, 1)
    else
        GameTooltip:AddLine("Not bound", 0.6, 0.6, 0.6)
    end
    GameTooltip:Show()
end

function ns:CreateKeyboard(parent)
    local kb = CreateFrame("Frame", nil, parent)
    kb:SetSize(ns.KEYBOARD_W, ns.KEYBOARD_H)
    kb.caps, kb.modCaps, kb.pressed = {}, {}, {}
    kb.onKeyboard = {}
    for r, row in ipairs(ROWS) do
        local x = 0
        local y = -((r - 1) * STEP + (r > 1 and 6 or 0))
        for _, k in ipairs(row) do
            local w = k.gap or k.w or k[3] or 1
            if not k.gap then
                local cap = ns.MakeBox(kb, w * STEP - GAP, U, "Button")
                cap:SetPoint("TOPLEFT", x, y)
                cap.label = ns.MakeText(cap, "small", "LEFT")
                cap.label:SetPoint("TOPLEFT", 2, -2)
                cap.label:SetText(k.label or k[2] or k[1])
                if k.mod then
                    cap.mod = k.mod
                    kb.modCaps[#kb.modCaps + 1] = cap
                elseif k[1] then
                    cap.key = k[1]
                    kb.onKeyboard[k[1]] = true
                    cap.icon = cap:CreateTexture(nil, "ARTWORK")
                    cap.icon:SetSize(16, 16)
                    cap.icon:SetPoint("BOTTOMRIGHT", -2, 2)
                    cap.short = cap:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                    cap.short:SetPoint("BOTTOM", 0, 1)
                    cap.short:SetTextColor(1, 0.9, 0.6)
                    cap:SetScript("OnEnter", CapTooltip)
                    cap:SetScript("OnLeave", function() GameTooltip:Hide() end)
                    kb.caps[#kb.caps + 1] = cap
                else
                    cap.label:SetTextColor(0.4, 0.4, 0.4)
                end
            end
            x = x + w * STEP
        end
    end
    kb.other = ns.MakeText(kb, "small", "LEFT")
    kb.other:SetPoint("BOTTOMLEFT", 2, 2)
    kb.other:SetPoint("BOTTOMRIGHT", -2, 2)
    kb.other:SetWordWrap(true)
    self:CreateKeyListener(kb)
    return kb
end

-- Watch key presses without eating them. The listener passes every key on to the game.
-- If the game will not promise that, the listener stays off (only held modifiers light up).
function ns:CreateKeyListener(kb)
    local f = CreateFrame("Frame", nil, UIParent)
    if not (f.SetPropagateKeyboardInput and f.EnableKeyboard) or InCombatLockdown() then return end
    local ok = pcall(f.SetPropagateKeyboardInput, f, true)
    if not ok or (f.GetPropagateKeyboardInput and not f:GetPropagateKeyboardInput()) then return end
    f:EnableKeyboard(true)
    f:SetScript("OnKeyDown", function(_, key)
        kb.pressed[key] = true
        ns:UpdateKeyboard(ns.held or {})
    end)
    f:SetScript("OnKeyUp", function(_, key)
        kb.pressed[key] = nil
        ns:UpdateKeyboard(ns.held or {})
    end)
    f:Hide()
    kb.listener = f
    kb:HookScript("OnShow", function() f:Show() end)
    kb:HookScript("OnHide", function() f:Hide(); for k in pairs(kb.pressed) do kb.pressed[k] = nil end end)
end

function ns:UpdateKeyboard(held)
    local kb = self.panel and self.panel.keyboard
    if not kb or not kb:IsVisible() then return end
    local C = ns.COLORS
    local prefix = ns.HeldPrefix(held)
    for _, cap in ipairs(kb.caps) do
        local action = GetBindingAction and GetBindingAction(prefix .. cap.key)
        if action == "" then action = nil end
        cap.action = action
        local name, icon
        if action then name, icon = ns.DescribeCommand(action) end
        cap.actionName = action and ns.ToggleLabel(action, name)
        if kb.pressed[cap.key] or (ns.casting and name and name == ns.casting.name) then
            cap:SetColors(PRESSED, PRESSED_EDGE)
        elseif action then
            cap:SetColors(C.LIT, C.EDGE_LIT)
        else
            cap:SetColors(C.UNLIT, C.EDGE)
        end
        cap.label:SetTextColor(action and 1 or 0.55, action and 1 or 0.55, action and 1 or 0.55)
        if icon then
            cap.icon:SetTexture(icon)
            cap.icon:Show()
            cap.short:SetText("")
        else
            cap.icon:Hide()
            cap.short:SetText(action and Short(name) or "")
        end
    end
    for _, cap in ipairs(kb.modCaps) do
        if held[cap.mod] then
            cap:SetColors(C.LIT, C.EDGE_LIT)
            cap.label:SetTextColor(1, 1, 1)
        else
            cap:SetColors(C.UNLIT, C.EDGE)
            cap.label:SetTextColor(C.GOLD[1], C.GOLD[2], C.GOLD[3])
        end
    end
    -- Bound keys the picture does not have: numpad, arrows, mouse wheel and so on.
    local other = {}
    for _, base in ipairs(ns.BASE_KEYS) do
        if not kb.onKeyboard[base] and not ns.MOUSE_PART[base] and not base:find("^MOUSEWHEEL") then
            local action = GetBindingAction and GetBindingAction(prefix .. base)
            if action and action ~= "" then
                local name = ns.DescribeCommand(action)
                other[#other + 1] = ns.KeyText(base) .. ": " .. tostring(name)
            end
        end
    end
    if #other > 8 then
        local n = #other - 8
        for i = #other, 9, -1 do other[i] = nil end
        other[#other + 1] = "and " .. n .. " more"
    end
    self:UpdateKeyMouse(held, prefix)
    kb.other:SetText(#other > 0 and ("|cff808080Other keys:|r " .. table.concat(other, ", ")) or "")
end

-- The mouse next to the keyboard: what each button does with the held modifiers.
function ns:UpdateKeyMouse(held, prefix)
    local m = self.panel and self.panel.keymouse
    if not m then return end
    for base, button in pairs(ns.MOUSE_PART) do
        local part = m.parts[button]
        local key = prefix .. base
        local action = GetBindingAction and GetBindingAction(key)
        if action == "" then action = nil end
        local name, icon
        if action then
            name, icon = ns.DescribeCommand(action)
            name = ns.ToggleLabel(action, name)
        end
        part.binding = action and {
            name = name, comboText = ns.KeyText(key), where = "Mouse keybind", mods = {}, keys = { key },
        } or nil
        local mode = action and ((ns.casting and name == ns.casting.name) and "cast" or "lit") or nil
        ns.SetMousePart(part, name, icon, mode)
    end
    local wheel = {}
    for _, base in ipairs({ "MOUSEWHEELUP", "MOUSEWHEELDOWN" }) do
        local action = GetBindingAction and GetBindingAction(prefix .. base)
        if action and action ~= "" then
            wheel[#wheel + 1] = ns.WheelLine(base, ns.KeyText(base) .. ": " .. tostring((ns.DescribeCommand(action))))
        end
    end
    m.wheel:SetText(table.concat(wheel, "\n"))
    self:PaintMousePress(m)
end
