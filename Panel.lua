-- Click Cast Crib Sheet: the panel. A header like Blizzard's damage meter (view menu, quick
-- layout button, gear menu, minimize, close), a scrolling list, and the modifier keys and mouse box.
local _, ns = ...

local WIDTH = 360
local ROW_H = 22
local MAX_ROWS = 24 -- rows on screen; the mouse wheel scrolls the rest
local GRID_MAX_ROWS = 10 -- rows under the grid (grid view)
local PAD = 10
local KEY_H = 28 -- one modifier key cap
local KEY_GAP = 3
local KEYS_H = 2 * KEY_H + KEY_GAP + 8 -- two rows, like the bottom left of a keyboard (+ top margin)
local KEY_U = 44 -- one key unit wide
local MOUSE_W, MOUSE_H = 90, 150 -- the gaming mouse picture (media/mouse, tools/make_mouse.py)
local MIDDLE_ROOM = 52 -- above the mouse: the middle button label (up to 3 lines: name, cast, key)
local FOOTER_H = KEYS_H + 16 + MOUSE_H + 30 + MIDDLE_ROOM -- 30: room for the Wheel Up / Down lines
local LIST_W = WIDTH - 2 * PAD
local FOOTER_W = WIDTH - 2 * PAD
local GRID_LIST_W = 448 -- grid view: a wider panel
local GRID_PAD = 4 -- grid view: space around the grid
local TOP = PAD + 26 -- below the header
local COLLAPSED_H = TOP - 2 -- minimized: the header only
local BAR_H = 0      -- (was the bottom bar; Options and Edit now live in the gear menu)
local VIEW_W = 168 -- the view menu button
local VIEW_W_GRID = 230 -- the view menu button on the (wider) grid views: longer names
local HEADER_BTN = 18 -- minimize and close buttons
local HEADER_Y = -(PAD - 2 + 11) -- middle of the header row
-- Blizzard's gear button art (the damage meter's settings button). Fallback: the old options icon.
local GEAR = {
    normal = "common-dropdown-a-button-settings-shadowless",
    hover = "common-dropdown-a-button-settings-hover-shadowless",
    pressed = "common-dropdown-a-button-settings-pressed-shadowless",
    open = "common-dropdown-a-button-settings-open-shadowless",
}
ns.FOOTER_SIDES = { "BOTTOM", "TOP", "LEFT", "RIGHT", "ONLY", "NONE" } -- NONE = list only; ONLY = no list
-- The views in the header menu. "list", "grid" and "gridcast" are the Click Cast tab (db.tab = "clicks"):
-- db.clickLayout, and for the grids db.gridClickOnly (gridcast = click casts only). "keys" is the
-- Keybinding tab. The saved fields stay the same as before views.
ns.VIEWS = {
    { key = "list", label = "Click Casts: List" },
    { key = "grid", label = "Click Casts: Grid - Full" },
    { key = "gridcast", label = "Click Casts: Grid - Cast only" },
    { key = "keys", label = "Key Bindings" },
}


local GOLD = { 1, 0.82, 0 }
local READY_BG = { 0.95, 0.75, 0.1, 0.25 }
local CAST_BG = { 0.2, 0.55, 1, 0.5 }
local CAST = { 0.2, 0.55, 1, 0.85 }
local CAST_EDGE = { 0.7, 0.9, 1, 1 }
local CAST_TEXT = { 0.75, 0.9, 1 }
local WHITE, GREY80, GREY45, GREY40 = { 1, 1, 1 }, { 0.8, 0.8, 0.8 }, { 0.45, 0.45, 0.45 }, { 0.4, 0.4, 0.4 }
local COOLDOWN_TEXT = { 1, 0.4, 0.4 }
local COOLDOWN_BG = { 0.7, 0.1, 0.1, 0.3 } -- a row that fires now, but its spell is on cooldown
local LIT = { 0.95, 0.75, 0.1, 0.75 }
local UNLIT = { 0.08, 0.08, 0.08, 0.85 }
local EDGE = { 0.55, 0.55, 0.55, 1 }
local EDGE_LIT = { 1, 0.85, 0.2, 1 }

---------------------------------------------------------------------------
-- Small helpers
---------------------------------------------------------------------------
-- A frame with a flat fill and a 1-pixel outline.
local function MakeBox(parent, w, h, frameType)
    local f = CreateFrame(frameType or "Frame", nil, parent)
    f:SetSize(w, h)
    f.bg = f:CreateTexture(nil, "BACKGROUND")
    f.bg:SetAllPoints()
    f.edges = {}
    local function edge(p1, p2, horiz)
        local t = f:CreateTexture(nil, "BORDER")
        t:SetPoint(p1)
        t:SetPoint(p2)
        if horiz then t:SetHeight(1) else t:SetWidth(1) end
        f.edges[#f.edges + 1] = t
    end
    edge("TOPLEFT", "TOPRIGHT", true)
    edge("BOTTOMLEFT", "BOTTOMRIGHT", true)
    edge("TOPLEFT", "BOTTOMLEFT", false)
    edge("TOPRIGHT", "BOTTOMRIGHT", false)
    function f:SetColors(fill, edgeColor)
        self.bg:SetColorTexture(unpack(fill))
        for _, e in ipairs(self.edges) do e:SetColorTexture(unpack(edgeColor)) end
    end
    f:SetColors(UNLIT, EDGE)
    return f
end

local function Text(parent, size, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY", size == "small" and "GameFontHighlightSmall" or "GameFontHighlight")
    fs:SetJustifyH(justify or "LEFT")
    return fs
end

local function Color(fs, c) fs:SetTextColor(c[1], c[2], c[3]) end
ns.MakeBox, ns.MakeText = MakeBox, Text

-- Mac or Windows keyboard (the game can tell; it cannot tell the keyboard model). Tests set ns.forceMac.
function ns.IsMac()
    if ns.forceMac ~= nil then return ns.forceMac end
    return IsMacClient and IsMacClient() and true or false
end
-- Mac key names on the key caps (WoW's Alt is the Option key, Meta is Command).
local MAC_LABEL = { SHIFT = "Shift", CTRL = "Ctrl", ALT = "Opt", META = "Cmd" }
ns.COLORS = { GOLD = GOLD, LIT = LIT, UNLIT = UNLIT, EDGE = EDGE, EDGE_LIT = EDGE_LIT,
    PRESSED = { 0.2, 0.55, 1, 0.85 }, PRESSED_EDGE = { 0.7, 0.9, 1, 1 } }

-- The spell id for a key binding's spell name, or nil.
local function SpellIDByName(name)
    if not (name and C_Spell and C_Spell.GetSpellInfo) or name:find(":", 1, true) then return nil end
    local ok, info = pcall(C_Spell.GetSpellInfo, name)
    return ok and type(info) == "table" and info.spellID or nil
end

-- Fill a tooltip for one row: a click cast, or a key binding. tip: GameTooltip unless given.
function ns.ShowBindingTooltip(owner, b, tip, anchor)
    if b and (b.header or b.note) then return end
    tip = tip or GameTooltip
    tip:SetOwner(owner, anchor or "ANCHOR_RIGHT")
    if b and not b.info then -- a key binding row
        local id = tip.SetSpellByID and SpellIDByName(b.name)
        if id then tip:SetSpellByID(id) else tip:AddLine(b.name, 1, 1, 1) end
        tip:AddLine("Key: " .. b.comboText, unpack(GOLD))
        if b.where then tip:AddLine(b.where, 0.7, 0.7, 0.7) end
        if b.changed then tip:AddLine("Right-click: this is the default, hide it", 0.5, 0.8, 1) end
    elseif b then
        if b.info.type == ns.TYPE.Spell and tip.SetSpellByID then
            tip:SetSpellByID(b.info.actionID)
        else
            tip:AddLine(b.name, 1, 1, 1)
        end
        tip:AddLine(b.comboText, unpack(GOLD))
    else
        tip:AddLine("Nothing bound here", 0.6, 0.6, 0.6)
    end
    tip:Show()
end

-- Grid cell with a click cast and a key binding: two tooltips, the key one under the click cast one.
-- A GameTooltip needs a global name (its text lines are found by name): ClickCastCribSheetKeyTooltip.
function ns.ShowCellTooltips(owner, b, kr)
    if not (b and kr) then return ns.ShowBindingTooltip(owner, b or kr) end
    ns.ShowBindingTooltip(owner, b)
    local tip2 = ns.keyTooltip
    if not tip2 then
        tip2 = CreateFrame("GameTooltip", "ClickCastCribSheetKeyTooltip", UIParent, "GameTooltipTemplate")
        tip2:SetClampedToScreen(true)
        ns.keyTooltip = tip2
    end
    ns.ShowBindingTooltip(owner, kr, tip2, "ANCHOR_NONE")
    tip2:ClearAllPoints()
    tip2:SetPoint("TOPLEFT", GameTooltip, "BOTTOMLEFT", 0, -2)
end

function ns.HideCellTooltips()
    GameTooltip:Hide()
    if ns.keyTooltip then ns.keyTooltip:Hide() end
end


---------------------------------------------------------------------------
-- Mouse picture (used on both tabs). Labels sit outside the mouse, so leave ~108 px each side.
---------------------------------------------------------------------------
-- The picture is a gaming mouse made of white textures (tools/make_mouse.py) that are tinted.
-- Every texture covers the whole mouse frame, so they line up; left-handed mode flips them.
local MOUSE_MEDIA = "Interface\\AddOns\\ClickCastCribSheet\\media\\mouse\\"
local MOUSE_TC_R, MOUSE_TC_B = 0.9919, 0.8266 -- the drawn part of each 128x256 texture
-- Hit boxes (x, y from the top left, w, h) of each physical button, right-handed, in frame pixels.
local MOUSE_BOXES = {
    L = { 11, 1, 31, 67 },
    R = { 47, 1, 31, 67 },
    WHEEL = { 41, 11, 8, 51 },
    B4 = { 5, 87, 10, 20 },
    B5 = { 6, 68, 8, 18 },
}
local SLOT_ART = { L = "left", R = "right", WHEEL = "wheel", B4 = "b4", B5 = "b5" }
local BODY_FILL, BODY_EDGE = { 0.13, 0.13, 0.14, 0.95 }, { 0.43, 0.43, 0.45, 1 }
local CHANNEL_FILL, DECO = { 0.05, 0.05, 0.05, 1 }, { 0.35, 0.35, 0.37, 1 }

local function Flip(t, flip)
    if flip then t:SetTexCoord(MOUSE_TC_R, 0, 0, MOUSE_TC_B) else t:SetTexCoord(0, MOUSE_TC_R, 0, MOUSE_TC_B) end
end

local function Layer(mouse, owner, art, layer, sub)
    local t = owner:CreateTexture(nil, layer, nil, sub)
    t:SetTexture(MOUSE_MEDIA .. art)
    t:SetAllPoints(mouse)
    mouse.layers[#mouse.layers + 1] = t
    return t
end

-- Which physical button shows each game button. Left-handed: the picture is mirrored (thumb buttons on
-- the right). "Swap buttons" (Windows swapped for left hands): the game's Left click is under the index
-- finger, which the mirror already does; without the swap, Left stays on the left of the picture.
local function SlotFor(button, db)
    local lefty = db and db.leftHanded
    local keep = lefty and not db.swapButtons
    if button == "LeftButton" then return keep and "R" or "L" end
    if button == "RightButton" then return keep and "L" or "R" end
    if button == "MiddleButton" then return "WHEEL" end
    return button == "Button4" and "B4" or "B5"
end

function ns:CreateMouse(parent)
    local mouse = CreateFrame("Frame", nil, parent)
    mouse:SetSize(MOUSE_W, MOUSE_H)
    mouse.layers = {}
    mouse.body = Layer(mouse, mouse, "body", "BACKGROUND", 0)
    mouse.bodyEdge = Layer(mouse, mouse, "body_edge", "BORDER", 0)
    mouse.channel = Layer(mouse, mouse, "channel", "BORDER", 1)
    mouse.deco = Layer(mouse, mouse, "deco", "BORDER", 2)
    mouse.body:SetVertexColor(unpack(BODY_FILL))
    mouse.bodyEdge:SetVertexColor(unpack(BODY_EDGE))
    mouse.channel:SetVertexColor(unpack(CHANNEL_FILL))
    mouse.deco:SetVertexColor(unpack(DECO))
    mouse.parts = {}
    for _, button in ipairs(ns.BUTTONS) do
        local part = CreateFrame("Button", nil, mouse)
        part.button = button
        part:SetFrameLevel(mouse:GetFrameLevel() + (button == "MiddleButton" and 3 or 2))
        part.fill = Layer(mouse, part, "left", "ARTWORK", 0)
        part.edgeTex = Layer(mouse, part, "left_edge", "ARTWORK", 1)
        function part:SetColors(fillColor, edgeColor)
            self.fill:SetVertexColor(unpack(fillColor))
            self.edgeTex:SetVertexColor(unpack(edgeColor))
        end
        if button == "LeftButton" or button == "RightButton" then
            part.icon = part:CreateTexture(nil, "OVERLAY")
            part.icon:SetSize(24, 24)
        end
        part.label = Text(parent, "small", "CENTER")
        part.label:SetWidth(100)
        part:SetScript("OnEnter", function(f) ns.ShowBindingTooltip(f, f.binding) end)
        part:SetScript("OnLeave", function() GameTooltip:Hide() end)
        part:SetColors(UNLIT, EDGE)
        mouse.parts[button] = part
    end
    -- Wheel turned: a blue arrow up or down on the wheel (a wheel click lights the wheel itself).
    local wheel = mouse.parts.MiddleButton
    for dir, turn in pairs({ MOUSEWHEELUP = math.pi / 2, MOUSEWHEELDOWN = -math.pi / 2 }) do
        local t = wheel:CreateTexture(nil, "OVERLAY")
        t:SetSize(14, 14)
        t:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
        if t.SetRotation then t:SetRotation(turn) end
        t:SetVertexColor(0.35, 0.7, 1, 1)
        -- Just above and just below the wheel itself (the part is the taller wheel channel).
        t:SetPoint("CENTER", wheel, "TOP", 0, dir == "MOUSEWHEELUP" and -3 or -35)
        t:Hide()
        mouse[dir] = t
    end
    ns.ShapeMouse(mouse, self.db)
    return mouse
end

-- Put each button's art, hit box, icon and label where they belong (right- or left-handed).
function ns.ShapeMouse(mouse, db)
    local lefty = db and db.leftHanded and true or false
    for _, t in ipairs(mouse.layers) do Flip(t, lefty) end
    for button, part in pairs(mouse.parts) do
        local slot = SlotFor(button, db)
        part.slot = slot
        part.fill:SetTexture(MOUSE_MEDIA .. SLOT_ART[slot])
        part.edgeTex:SetTexture(MOUSE_MEDIA .. SLOT_ART[slot] .. "_edge")
        Flip(part.fill, lefty)
        Flip(part.edgeTex, lefty)
        local x, y, w, h = unpack(MOUSE_BOXES[slot])
        if lefty then x = MOUSE_W - x - w end
        part:ClearAllPoints()
        part:SetPoint("TOPLEFT", mouse, "TOPLEFT", x, -y)
        part:SetSize(w, h)
        local onLeft = x + w / 2 < MOUSE_W / 2
        part.onLeft = onLeft
        if part.icon then
            part.icon:ClearAllPoints()
            part.icon:SetPoint("CENTER", part, "CENTER", 0, 4)
        end
        local label = part.label
        label:ClearAllPoints()
        if slot == "WHEEL" then
            label:SetPoint("BOTTOM", mouse, "TOP", 0, 4)
            label:SetWidth(200) -- centred above the mouse: room for long names
            label:SetJustifyH("CENTER")
        else
            -- Left / Right labels sit beside the mouse, level with their button (a little high);
            -- thumb button labels sit beside their button.
            local big = slot == "L" or slot == "R"
            local gap = big and 8 or 6
            -- The thumb buttons sit close together: their labels spread apart (room for 3 lines each).
            local nudge = big and 8 or (slot == "B5" and 10 or -12)
            local cy = -(y + h / 2) + nudge
            if onLeft then
                label:SetPoint("RIGHT", mouse, "TOPLEFT", (big and 0 or x) - gap, cy)
                label:SetJustifyH("RIGHT")
            else
                label:SetPoint("LEFT", mouse, "TOPLEFT", (big and MOUSE_W or x + w) + gap, cy)
                label:SetJustifyH("LEFT")
            end
            label:SetWidth(100)
        end
        -- The game does not redraw a new justify while the text stays the same: set the text again.
        local text = label:GetText()
        label:SetText("")
        label:SetText(text)
    end
end

-- A wheel line ("Wheel Up: Zoom In") turns blue while that way of the wheel was just turned.
function ns.WheelLine(base, text)
    if ns.wheelDir == base and ns:WheelFlashing() then return "|cff59b3ff" .. text .. "|r" end
    return text
end

-- Re-shape every mouse picture (Options: left-handed, swap buttons).
function ns:ReshapeMice()
    local p, h = self.panel, self.hoverPopup
    if p then ns.ShapeMouse(p.mouse, self.db); ns.ShapeMouse(p.keymouse, self.db) end
    if h and h.mouse then ns.ShapeMouse(h.mouse, self.db) end
end

function ns:SetLeftHanded(on)
    self.db.leftHanded = on and true or false
    self:ReshapeMice()
    self:UpdatePanel()
    if self.RefreshOptions then self:RefreshOptions() end
end

function ns:SetSwapButtons(on)
    self.db.swapButtons = on and true or false
    self:ReshapeMice()
    self:UpdatePanel()
    if self.RefreshOptions then self:RefreshOptions() end
end

-- Draw one mouse button. mode: "cast" (blue), "lit" (gold), "unknown" (grey: not in this spec) or nil (empty).
function ns.SetMousePart(part, name, icon, mode)
    local label = ns.BUTTON_LABEL[part.button]
    if part.icon and part.icon.SetDesaturated then part.icon:SetDesaturated(mode == "unknown" or mode == "dim") end
    if mode == "unknown" then
        part:SetColors(UNLIT, EDGE)
        part.label:SetText("|cff808080" .. label .. "\n" .. name .. "\n(not in this spec)|r")
    elseif mode == "cast" then
        part:SetColors(CAST, CAST_EDGE)
        part.label:SetText("|cff99ccff" .. label .. "|r\n" .. name)
    elseif mode == "dim" then -- does not fire where the pointer is now
        part:SetColors(UNLIT, EDGE)
        part.label:SetText("|cff808080" .. label .. "\n" .. name .. "|r")
    elseif mode == "lit" then
        part:SetColors(LIT, EDGE_LIT)
        part.label:SetText("|cffffd100" .. label .. "|r\n" .. name)
    else
        part:SetColors(UNLIT, EDGE)
        part.label:SetText("|cff808080" .. label .. "\n-|r")
    end
    if part.icon then
        part.icon:SetTexture(icon or nil)
        part.icon:SetShown(mode ~= nil and icon ~= nil)
    end
end

---------------------------------------------------------------------------
-- Build
---------------------------------------------------------------------------
local function HasAtlas(name)
    return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name) ~= nil
end

-- The view now shown: "list", "grid", "gridcast" or "keys".
function ns:CurrentView()
    if self.db.tab == "keys" then return "keys" end
    if self.db.clickLayout ~= "grid" then return "list" end
    return self.db.gridClickOnly and "gridcast" or "grid"
end

function ns:SelectView(view)
    if view == "keys" then return self:SelectTab("keys") end
    if view ~= "list" and view ~= "grid" and view ~= "gridcast" then return end
    self.db.clickLayout = view == "list" and "list" or "grid"
    if view ~= "list" then self.db.gridClickOnly = view == "gridcast" end
    self:SelectTab("clicks")
    if self.RefreshOptions then self:RefreshOptions() end
end

-- The view menu (radio choices, like the damage meter's meter type menu).
function ns:FillViewMenu(root)
    for _, v in ipairs(ns.VIEWS) do
        if root.CreateRadio then
            root:CreateRadio(v.label, function() return ns:CurrentView() == v.key end, function() ns:SelectView(v.key) end)
        else
            root:CreateButton(v.label, function() ns:SelectView(v.key) end)
        end
    end
end

-- The view name with a down arrow, no box (like the damage meter's title).
local function MakeViewButton(p)
    local b = CreateFrame("Button", nil, p)
    b:SetSize(VIEW_W, 22)
    b:SetPoint("TOPLEFT", PAD - 2, -PAD + 2)
    b:SetScript("OnEnter", function(f) f.text:SetTextColor(1, 1, 1) end)
    b:SetScript("OnLeave", function(f) f.text:SetTextColor(GOLD[1], GOLD[2], GOLD[3]) end)
    b.arrow = b:CreateTexture(nil, "ARTWORK")
    b.arrow:SetSize(18, 18)
    b.arrow:SetPoint("LEFT", 2, 0)
    b.arrow:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    b.text:SetPoint("LEFT", b.arrow, "RIGHT", 2, 0)
    b.text:SetPoint("RIGHT", -4, 0)
    b.text:SetJustifyH("LEFT")
    b.text:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
    b:SetScript("OnClick", function(f)
        if MenuUtil and MenuUtil.CreateContextMenu then
            MenuUtil.CreateContextMenu(f, function(_, root) ns:FillViewMenu(root) end)
        else -- no menu system: step to the next view
            local next = 1
            for i, v in ipairs(ns.VIEWS) do if v.key == ns:CurrentView() then next = i % #ns.VIEWS + 1 end end
            ns:SelectView(ns.VIEWS[next].key)
        end
    end)
    return b
end

-- Where the keys and mouse (or the keyboard) sit: footerSide on the click views, keyboardSide on
-- Key Bindings. "NONE" = hidden.
local function SideField(self) return self.db.tab == "keys" and "keyboardSide" or "footerSide" end

function ns:SetBoxSide(side)
    if SideField(self) == "keyboardSide" then self:SetKeyboardSide(side) else self:SetFooterSide(side) end
end

local SIDE_MENU = { { "BOTTOM", "Bottom" }, { "TOP", "Top" }, { "LEFT", "Left" }, { "RIGHT", "Right" },
    { "ONLY", "%s only" }, { "NONE", "List only" } }
local function BoxName(self) return self.db.tab == "keys" and "Keyboard and mouse" or "Keys and mouse" end
local function SideText(self, e) return (e[2]:gsub("%%s", BoxName(self))) end

-- The place menu (radio choices). The header button opens it.
function ns:FillSideMenu(root)
    if root.CreateTitle then root:CreateTitle(BoxName(self)) end
    for _, e in ipairs(SIDE_MENU) do
        local side = e[1]
        if side == "ONLY" and root.CreateDivider then root:CreateDivider() end
        local text = SideText(self, e)
        if root.CreateRadio then
            root:CreateRadio(text, function() return ns.db[SideField(ns)] == side end, function() ns:SetBoxSide(side) end)
        else
            root:CreateButton(text, function() ns:SetBoxSide(side) end)
        end
    end
end

-- Chevron art (points right); turned toward the box's side.
local CHEVRON = "Interface\\ChatFrame\\ChatFrameExpandArrow"
local TURN = { RIGHT = 0, BOTTOM = -math.pi / 2, LEFT = math.pi, TOP = math.pi / 2 }
local function Turn(t, side) if t.SetRotation then t:SetRotation(TURN[side] or 0) end end
local EYE_HIDDEN = "transmog-icon-hidden" -- Blizzard's crossed-out eye

-- Header button: a chevron toward where the box is, or a crossed-out eye while it is hidden.
-- Click: the place menu.
local function MakeSideButton(p)
    local b = CreateFrame("Button", nil, p)
    b:SetSize(HEADER_BTN, HEADER_BTN)
    b.chevron = b:CreateTexture(nil, "ARTWORK")
    b.chevron:SetSize(16, 16)
    b.chevron:SetPoint("CENTER")
    b.chevron:SetTexture(CHEVRON)
    b.eye = b:CreateTexture(nil, "ARTWORK")
    b.eye:SetSize(16, 16)
    b.eye:SetPoint("CENTER")
    b.eye.ok = HasAtlas(EYE_HIDDEN)
    if b.eye.ok then b.eye:SetAtlas(EYE_HIDDEN) end
    b.mouseIcon = b:CreateTexture(nil, "ARTWORK") -- "keys and mouse only": a small mouse
    b.mouseIcon:SetSize(10, 16)
    b.mouseIcon:SetPoint("CENTER")
    b.mouseIcon:SetTexture("Interface\\AddOns\\ClickCastCribSheet\\media\\mouse\\body")
    b.mouseIcon:SetTexCoord(0, 0.9919, 0, 0.8266)
    b.mouseIcon:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 1)
    b.minus = b:CreateTexture(nil, "ARTWORK") -- no eye art in this game: a minus instead
    b.minus:SetSize(10, 2)
    b.minus:SetPoint("CENTER")
    b.minus:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
    b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    b:SetScript("OnClick", function(f)
        GameTooltip:Hide()
        if MenuUtil and MenuUtil.CreateContextMenu then
            MenuUtil.CreateContextMenu(f, function(_, root) ns:FillSideMenu(root) end)
        else -- no menu system: step to the next place
            local now, next = ns.db[SideField(ns)], 1
            for i, e in ipairs(SIDE_MENU) do if e[1] == now then next = i % #SIDE_MENU + 1 end end
            ns:SetBoxSide(SIDE_MENU[next][1])
        end
    end)
    b:SetScript("OnEnter", function(f)
        local now = ns.db[SideField(ns)]
        local label = "List only"
        for _, e in ipairs(SIDE_MENU) do if e[1] == now then label = SideText(ns, e) end end
        GameTooltip:SetOwner(f, "ANCHOR_TOP")
        GameTooltip:SetText(now == "ONLY" and label or (BoxName(ns) .. ": " .. label))
        GameTooltip:AddLine("Click to choose where they show.", 1, 1, 1)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

-- Minimize: "-" leaves only the header, "+" shows everything again (db.collapsed).
function ns:SetCollapsed(on)
    self.db.collapsed = on and true or false
    self:UpdatePanel()
end

local function MakeCollapseButton(p)
    local b = CreateFrame("Button", nil, p)
    b:SetSize(HEADER_BTN, HEADER_BTN)
    b:SetScript("OnClick", function() ns:SetCollapsed(not ns.db.collapsed) end)
    b:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight", "ADD")
    b:SetScript("OnEnter", function(f)
        GameTooltip:SetOwner(f, "ANCHOR_TOP")
        GameTooltip:SetText(ns.db.collapsed and "Show the panel" or "Minimize")
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end


-- The gear menu: same menu system as Blizzard's damage meter.
function ns:FillGearMenu(root)
    root:CreateButton("Options", function() ns:OpenOptions() end)
    root:CreateButton("Edit Click Casting", function() ns:OpenClickCastSetup() end)
    root:CreateButton("Edit Key Bindings", function() ns:OpenKeybindSetup() end)
    root:CreateButton("Help Tour", function() ns:StartTour() end)
    root:CreateDivider()
    root:CreateButton(ns.db.locked and "Unlock Panel" or "Lock Panel", function()
        ns.db.locked = not ns.db.locked
        if ns.RefreshOptions then ns:RefreshOptions() end
    end)
    root:CreateButton("Hide Panel", function() ns:TogglePanel(false) end)
end

local function MakeGear(p)
    local g = CreateFrame("Button", nil, p)
    g:SetSize(27, 27)
    g.icon = g:CreateTexture(nil, "ARTWORK")
    g.icon:SetAllPoints()
    local useAtlas = HasAtlas(GEAR.normal)
    local function Look(state)
        if useAtlas then g.icon:SetAtlas(GEAR[state] or GEAR.normal) end
    end
    if useAtlas then Look("normal") else g.icon:SetTexture("Interface\\Buttons\\UI-OptionsButton") end
    g:SetScript("OnEnter", function() Look("hover") end)
    g:SetScript("OnLeave", function() Look(g.menuOpen and "open" or "normal") end)
    g:SetScript("OnMouseDown", function() Look("pressed") end)
    g:SetScript("OnMouseUp", function() Look("hover") end)
    g:SetScript("OnClick", function()
        if MenuUtil and MenuUtil.CreateContextMenu then
            local menu = MenuUtil.CreateContextMenu(g, function(_, root) ns:FillGearMenu(root) end)
            g.menuOpen = true
            if menu and menu.SetClosedCallback then
                menu:SetClosedCallback(function() g.menuOpen = false; Look("normal") end)
            end
        else
            ns:OpenOptions() -- no menu system: go straight to the options
        end
    end)
    return g
end

-- Drag from anywhere: frames that catch the mouse (rows, grid cells, mouse picture, key caps, the spec
-- text) pass a left-drag on to the panel. Frames with a left-click (header buttons) are left out.
local function DragThrough(p, frame)
    for _, child in ipairs({ frame:GetChildren() }) do
        local clicks = child.GetScript and child:HasScript("OnClick") and child:GetScript("OnClick")
        if child.RegisterForDrag and (child.dragThrough or not clicks) then
            child:RegisterForDrag("LeftButton")
            child:SetScript("OnDragStart", function() p:GetScript("OnDragStart")(p) end)
            child:SetScript("OnDragStop", function() p:GetScript("OnDragStop")(p) end)
        end
        if not clicks or child.dragThrough then DragThrough(p, child) end
    end
end
ns.DragThrough = DragThrough

function ns:CreatePanel()
    if self.panel then return self.panel end
    local p = CreateFrame("Frame", "ClickCastCribSheetPanel", UIParent, BackdropTemplateMixin and "BackdropTemplate")
    self.panel = p
    p:SetWidth(WIDTH)
    p:SetFrameStrata("MEDIUM")
    p:SetClampedToScreen(true)
    p:SetMovable(true)
    p:EnableMouse(true)
    p:RegisterForDrag("LeftButton")
    p:SetScript("OnDragStart", function(f) if not ns.db.locked then f:StartMoving() end end)
    p:SetScript("OnDragStop", function(f)
        f:StopMovingOrSizing()
        local point, _, relPoint, x, y = f:GetPoint()
        ns.db.point = { point, relPoint, x, y }
    end)
    if p.SetBackdrop then
        p:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 16,
            insets = { left = 4, right = 4, top = 4, bottom = 4 },
        })
        p:SetBackdropColor(0, 0, 0, 0.85)
    end

    -- Header: [v View] ... [side] [gear] [-] [x]
    p.view = MakeViewButton(p)

    -- Close: same size as minimize, inside the window, with a tooltip.
    p.close = CreateFrame("Button", nil, p, "UIPanelCloseButton")
    p.close:SetSize(HEADER_BTN, HEADER_BTN)
    p.close:SetPoint("RIGHT", p, "TOPRIGHT", -PAD, HEADER_Y)
    p.close:SetScript("OnClick", function() ns:TogglePanel(false) end)
    p.close:SetScript("OnEnter", function(f)
        GameTooltip:SetOwner(f, "ANCHOR_TOP")
        GameTooltip:SetText("Close")
        GameTooltip:Show()
    end)
    p.close:SetScript("OnLeave", function() GameTooltip:Hide() end)

    p.collapse = MakeCollapseButton(p)
    p.collapse:SetPoint("RIGHT", p.close, "LEFT", -4, 0)

    p.gear = MakeGear(p)
    p.gear:SetPoint("RIGHT", p.collapse, "LEFT", -2, 0)

    p.side = MakeSideButton(p)
    p.side:SetPoint("RIGHT", p.gear, "LEFT", -2, 0)

    -- Dual spec: which spec is active, between the view menu and the header buttons.
    p.spec = CreateFrame("Frame", nil, p)
    p.spec:SetHeight(18)
    p.spec:SetPoint("LEFT", p.view, "RIGHT", 4, 0)
    p.spec:SetPoint("RIGHT", p.side, "LEFT", -4, 0)
    p.spec.text = Text(p.spec, "small", "RIGHT")
    p.spec.text:SetAllPoints()
    p.spec.text:SetWordWrap(false)
    p.spec:SetScript("OnEnter", function(f)
        local group, n, name = ns.SpecInfo()
        GameTooltip:SetOwner(f, "ANCHOR_TOP")
        GameTooltip:SetText("Spec " .. tostring(group) .. " of " .. n .. (name and (": " .. name) or ""))
        GameTooltip:AddLine("Click casts for spells you do not know in this spec are greyed.", 1, 1, 1, true)
        if not ns.db.locked then GameTooltip:AddLine("Drag to move the panel.", 0.7, 0.7, 0.7) end
        GameTooltip:Show()
    end)
    p.spec:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- A long bar under the header, as on the damage meter.
    p.headerBar = p:CreateTexture(nil, "ARTWORK")
    p.headerBar:SetColorTexture(0.6, 0.6, 0.6, 0.6)
    p.headerBar:SetHeight(2)
    p.headerBar:SetPoint("TOPLEFT", PAD - 4, -(TOP - 5))
    p.headerBar:SetPoint("TOPRIGHT", -(PAD - 4), -(TOP - 5))

    -- List rows, in a box the layout can move. The mouse wheel scrolls it.
    p.list = CreateFrame("Frame", nil, p)
    p.list:SetWidth(LIST_W)
    p.list:EnableMouseWheel(true)
    p.list:SetScript("OnMouseWheel", function(_, delta) ns:ScrollList(-delta * 3) end)
    p.offset = 0
    -- Grid view: the grid sits at the top of the list box; the rows start under it (p.rowTop).
    p.grid = self:CreateGrid(p.list)
    p.grid:SetPoint("TOPLEFT", GRID_PAD, -GRID_PAD)
    p.grid:SetPoint("TOPRIGHT", -GRID_PAD, -GRID_PAD)
    p.grid:Hide()
    p.rowTop = CreateFrame("Frame", nil, p.list)
    p.rowTop:SetHeight(1)
    p.rowTop:SetPoint("TOPLEFT")
    p.rowTop:SetPoint("TOPRIGHT")
    p.rows = {}
    for i = 1, MAX_ROWS do
        local r = CreateFrame("Button", nil, p.list)
        r:SetHeight(ROW_H)
        r:SetPoint("TOPLEFT", p.rowTop, "TOPLEFT", 0, -((i - 1) * ROW_H))
        r:SetPoint("TOPRIGHT", p.rowTop, "TOPRIGHT", 0, -((i - 1) * ROW_H))
        r:RegisterForClicks("RightButtonUp")
        r.dragThrough = true -- right-click only, so a left-drag moves the panel
        r.bg = r:CreateTexture(nil, "BACKGROUND")
        r.bg:SetAllPoints()
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetSize(ROW_H - 4, ROW_H - 4)
        r.icon:SetPoint("LEFT", 2, 0)
        r.combo = Text(r, nil, "RIGHT")
        r.combo:SetPoint("RIGHT", -4, 0)
        r.name = Text(r, nil, "LEFT")
        r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
        r.name:SetPoint("RIGHT", r.combo, "LEFT", -6, 0)
        r.name:SetWordWrap(false)
        r:SetScript("OnEnter", function(row) ns.ShowBindingTooltip(row, row.binding) end)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        r:SetScript("OnClick", function(row)
            if row.binding and row.binding.changed then ns:MarkAsDefault(row.binding.command) end
        end)
        r:Hide()
        p.rows[i] = r
    end
    p.more = Text(p.list, "small", "LEFT")
    p.empty = Text(p.list, nil, "LEFT")
    p.empty:SetPoint("TOPLEFT", 4, -6)
    p.empty:SetPoint("RIGHT", 0, 0)
    p.empty:SetText("No click casts yet.\nSet some in Game Menu > Options > Click Casting.")

    -- Keys + mouse box
    p.footer = CreateFrame("Frame", nil, p)
    p.footer:SetSize(FOOTER_W, FOOTER_H)
    p.divider = p:CreateTexture(nil, "ARTWORK")
    p.divider:SetColorTexture(0.5, 0.5, 0.5, 0.5)

    p.keys = {}
    for _, m in ipairs(ns.MODS) do
        local k = MakeBox(p.footer, 70, KEY_H)
        k.label = Text(k, nil, "CENTER")
        k.label:SetPoint("TOP", 0, -2)
        k.label:SetText(ns.MOD_LABEL[m])
        k.count = Text(k, "small", "CENTER")
        k.count:SetPoint("BOTTOM", 0, 2)
        p.keys[m] = k
    end
    -- Keys the game cannot bind, drawn only so the layout looks like the real keyboard.
    p.keyWin = MakeBox(p.footer, KEY_U, KEY_H)
    p.keyWin.glyph = {}
    for i = 0, 1 do
        for j = 0, 1 do
            local t = p.keyWin:CreateTexture(nil, "ARTWORK")
            t:SetSize(5, 5)
            t:SetPoint("TOPLEFT", p.keyWin, "TOP", -6 + i * 6, -3 - j * 6)
            t:SetColorTexture(0.45, 0.45, 0.45, 1)
            p.keyWin.glyph[#p.keyWin.glyph + 1] = t
        end
    end
    p.keyFn = MakeBox(p.footer, KEY_U, KEY_H)
    p.keyFn.label = Text(p.keyFn, nil, "CENTER")
    p.keyFn.label:SetPoint("TOP", 0, -2)
    p.keyFn.label:SetText("fn")
    for _, k in ipairs({ p.keyWin, p.keyFn }) do
        k.count = Text(k, "small", "CENTER")
        k.count:SetPoint("BOTTOM", 0, 2)
        k.count:SetText("not used")
        k:SetColors({ 0.05, 0.05, 0.05, 0.8 }, { 0.28, 0.28, 0.28, 1 })
        if k.label then Color(k.label, GREY45) end
        Color(k.count, GREY45)
        k:Hide()
    end

    local mouse = self:CreateMouse(p.footer)
    mouse:SetPoint("TOP", p.footer, "TOP", 0, -(KEYS_H + MIDDLE_ROOM))
    p.mouse, p.parts = mouse, mouse.parts

    p.other = Text(p.footer, "small", "CENTER") -- wheel and Button 6+ lines, centred under the mouse
    p.other:SetPoint("BOTTOMLEFT", 2, 2)
    p.other:SetPoint("BOTTOMRIGHT", -2, 2)

    -- Keybinding tab box: keyboard, and the mouse centred under it (keeps the panel narrow).
    local MOUSE_GAP = 8 + 30 -- gap under the keyboard + room for the middle button label
    p.keybox = CreateFrame("Frame", nil, p)
    p.keyboard = self:CreateKeyboard(p.keybox)
    p.keyboard:SetPoint("TOPLEFT")
    p.keymouse = self:CreateMouse(p.keybox)
    p.keymouse:SetPoint("TOP", p.keyboard, "BOTTOM", 0, -MOUSE_GAP)
    p.keymouse.wheel = Text(p.keybox, "small", "CENTER")
    p.keymouse.wheel:SetWidth(320)
    p.keymouse.wheel:SetPoint("TOP", p.keymouse, "BOTTOM", 0, -4)
    p.keybox:SetSize(ns.KEYBOARD_W, ns.KEYBOARD_H + MOUSE_GAP + MOUSE_H + 34)
    p.keybox:Hide()

    -- Pressed keys / mouse buttons and toggle states, polled while the panel is on screen.
    p.poller = self:CreateInputPoller(p)

    p.scrollHint = Text(p.list, "small", "LEFT") -- under the list, only while it can scroll

    p:SetScript("OnShow", function()
        ns:RefreshBindings()
        ns:RefreshKeybinds() -- both tabs show mouse keybinds
    end)
    DragThrough(p, p)
    self:ApplyPanelSettings()
    return p
end

function ns:ApplyPanelSettings()
    local p, db = self.panel, self.db
    if not p then return end
    p:SetScale(db.scale or 1)
    p:ClearAllPoints()
    if db.point then
        p:SetPoint(db.point[1], UIParent, db.point[2], db.point[3], db.point[4])
    else
        p:SetPoint("CENTER", UIParent, "CENTER", 300, 0)
    end
    p:SetShown(self:ShownForMe())
    self:UpdatePanel()
end

function ns:SetScale(n)
    n = math.floor(math.max(0.5, math.min(2, n)) * 100 + 0.5) / 100
    self.db.scale = n
    if self.panel then self.panel:SetScale(n) end
    if self.RefreshOptions then self:RefreshOptions() end
    return n
end

function ns:TogglePanel(show)
    if show == nil then show = not self.panel:IsShown() end
    self:SetShownForMe(show)
    self.panel:SetShown(show)
    if self.RefreshOptions then self:RefreshOptions() end
end

function ns:SelectTab(key)
    if key ~= "clicks" and key ~= "keys" then return end
    self.db.tab = key
    self.panel.offset = 0
    if key == "keys" and (self.keysDirty or not self.keyItems) then
        self:RefreshKeybinds()
    else
        self:UpdatePanel()
    end
end

function ns:ScrollList(by)
    local p = self.panel
    p.offset = p.offset + by
    self:UpdatePanel()
end

-- Options, Key Bindings and Click Casting replace each other: close whichever is open first.
-- The game ignores a request to open one while another is up, and the old edit session's
-- "skip the way back" hook would hide the new window. A "switch" session keeps the Escape menu
-- away while the old window closes; the new window starts its own session.
local function CloseFrame(f)
    if not (f and f:IsShown()) then return end
    HideUIPanel(f)
    if f:IsShown() then f:Hide() end
end

function ns:CloseEditWindows()
    local c, s = _G.ClickBindingFrame, _G.SettingsPanel
    if not ((c and c:IsShown()) or (s and s:IsShown())) then return end
    self.editSession = { kind = "switch" }
    CloseFrame(c)
    CloseFrame(s) -- Settings saves as it closes
end

-- Blizzard's Click Casting window opens the spell window beside it, on the tab used last.
-- On the Talents tab that window takes the full screen and pushes Click Casting away (seen in 0.7.14,
-- also from the game's own Options button). Fix: put the spell window on its Spellbook tab, which
-- can sit beside Click Casting. Returns true when it changed the tab.
function ns.UseSpellbookTab(f)
    f = f or _G.PlayerSpellsFrame
    if not (f and f.SetTab and f.GetTab and f.spellBookTabID) then return false end
    if f:GetTab() == f.spellBookTabID then return false end
    return pcall(f.SetTab, f, f.spellBookTabID) and true or false
end

-- After the Click Casting window shows (from us or from the game's Options): if the spell window
-- opened on another tab, switch it and show Click Casting again.
local function AfterClickBindingShown()
    if ns.fixingClickWindow or InCombatLockdown() then return end
    local spells, click = _G.PlayerSpellsFrame, _G.ClickBindingFrame
    if not (spells and spells:IsShown()) then return end
    if not ns.UseSpellbookTab(spells) then return end
    ns.fixingClickWindow = true
    if click and not click:IsShown() then ShowUIPanel(click) end
    ns.fixingClickWindow = nil
end

function ns:HookClickBindingFrame()
    local click = _G.ClickBindingFrame
    if not click or self.clickFrameHooked then return end
    self.clickFrameHooked = true
    click:HookScript("OnShow", function()
        if C_Timer and C_Timer.After then C_Timer.After(0, AfterClickBindingShown) else AfterClickBindingShown() end
    end)
end

-- Same as the macro "/run ClickBindingFrame_Toggle()". The window updates our list when it saves.
function ns:OpenClickCastSetup()
    if InCombatLockdown() then
        return self:Print("You cannot change click casts in combat.")
    end
    self:CloseEditWindows()
    local load = (C_AddOns and C_AddOns.LoadAddOn) or LoadAddOn
    if load and not _G.PlayerSpellsFrame then pcall(load, "Blizzard_PlayerSpells") end
    ns.UseSpellbookTab() -- before it opens, so Talents never takes the screen
    if load and not _G.ClickBindingFrame then pcall(load, "Blizzard_ClickBindingUI") end
    self:HookClickBindingFrame()
    if ClickBindingFrame_Toggle then
        ClickBindingFrame_Toggle()
        self:BeginEditSession("clicks")
        return true
    end
    if ClickBindingFrame then
        ToggleFrame(ClickBindingFrame)
        self:BeginEditSession("clicks")
        return true
    end
    self:Print("Could not find the Click Casting window. Use Game Menu > Options > Click Casting.")
end

---------------------------------------------------------------------------
-- Edit sessions: Blizzard's Settings window reopens the Escape menu when it closes (and the Click
-- Casting window may go back to Settings). When our Edit button opened the window, close that
-- "way back" once, so the player lands back in the game.
---------------------------------------------------------------------------
local EDIT_WINDOWS = { "SettingsPanel", "ClickBindingFrame", "KeyBindingFrame" }
local hooked = {}

local function AnyEditWindowOpen()
    for _, name in ipairs(EDIT_WINDOWS) do
        local f = _G[name]
        if f and f:IsShown() then return true end
    end
    return false
end

local function CheckEditSessionEnd()
    if ns.editSession and not AnyEditWindowOpen() then ns.editSession = nil end
end

local function HookEditWindows()
    for _, name in ipairs(EDIT_WINDOWS) do
        local f = _G[name]
        if f and not hooked[name] then
            hooked[name] = true
            f:HookScript("OnHide", function()
                if ns.editSession then ns.editSession.closedAt = GetTime() end
                if C_Timer and C_Timer.After then C_Timer.After(0.2, CheckEditSessionEnd) end
            end)
            if name == "SettingsPanel" then
                -- The Click Casting window going back to Settings: skip it.
                f:HookScript("OnShow", function(self)
                    local sess = ns.editSession
                    if sess and sess.kind == "clicks" and sess.closedAt and GetTime() - sess.closedAt < 0.5 then
                        HideUIPanel(self)
                    end
                end)
            end
        end
    end
    local menu = _G.GameMenuFrame
    if menu and not hooked.GameMenuFrame then
        hooked.GameMenuFrame = true
        menu:HookScript("OnShow", function(self)
            if ns.editSession and not AnyEditWindowOpen() then
                ns.editSession = nil
                HideUIPanel(self)
            end
        end)
    end
end

function ns:BeginEditSession(kind)
    self.editSession = { kind = kind }
    HookEditWindows()
end
ns.CheckEditSessionEnd = CheckEditSessionEnd

---------------------------------------------------------------------------
-- Update (runs when the held keys, the bindings, or the tab change)
---------------------------------------------------------------------------
-- Put the list and a box next to each other. Click Cast tab: the keys + mouse box, placed by
-- db.footerSide. Keybinding tab: the keyboard, placed by db.keyboardSide. "NONE" = list only.
function ns:LayoutPanel(listH)
    local p, db = self.panel, self.db
    local onKeys = db.tab == "keys"
    local box = onKeys and p.keybox or p.footer
    local side = onKeys and db.keyboardSide or db.footerSide
    local list, div = p.list, p.divider
    local boxW, boxH = box:GetWidth(), box:GetHeight()
    local LIST_W = (not onKeys and db.clickLayout == "grid") and GRID_LIST_W or LIST_W
    local WIDTH = LIST_W + 2 * PAD
    list:SetHeight(math.max(listH, 1))
    list:ClearAllPoints()
    div:ClearAllPoints()
    p.footer:ClearAllPoints()
    p.keybox:ClearAllPoints()
    p.footer:SetShown(not onKeys and side ~= "NONE")
    p.keybox:SetShown(onKeys and side ~= "NONE")
    div:SetShown(side ~= "NONE" and side ~= "ONLY")
    list:SetShown(side ~= "ONLY")
    if side == "ONLY" then -- the keys and mouse alone, no list
        box:SetPoint("TOPLEFT", p, "TOPLEFT", PAD, -TOP)
        p:SetSize(PAD + boxW + PAD, TOP + boxH + 6 + BAR_H + PAD)
    elseif side == "NONE" then
        list:SetWidth(LIST_W)
        list:SetPoint("TOPLEFT", p, "TOPLEFT", PAD, -TOP)
        p:SetSize(WIDTH, TOP + listH + 6 + BAR_H + PAD)
    elseif side == "LEFT" or side == "RIGHT" then
        list:SetWidth(LIST_W)
        local h = math.max(listH, boxH)
        local boxY = -(TOP + math.floor((h - boxH) / 2)) -- the keys and mouse sit in the middle, top to bottom
        local leftW = side == "LEFT" and boxW or LIST_W
        local boxX = side == "LEFT" and PAD or (PAD + LIST_W + PAD)
        list:SetPoint("TOPLEFT", p, "TOPLEFT", side == "LEFT" and (PAD + boxW + PAD) or PAD, -TOP)
        box:SetPoint("TOPLEFT", p, "TOPLEFT", boxX, boxY)
        div:SetWidth(1)
        div:SetPoint("TOPLEFT", p, "TOPLEFT", PAD + leftW + PAD / 2, -TOP)
        div:SetHeight(h)
        p:SetSize(PAD + LIST_W + PAD + boxW + PAD, TOP + h + 6 + BAR_H + PAD)
    else
        local w = math.max(LIST_W, boxW)
        list:SetWidth(w)
        local bx = PAD + math.floor((w - boxW) / 2) -- a narrower box sits in the middle
        if side == "TOP" then
            box:SetPoint("TOPLEFT", p, "TOPLEFT", bx, -TOP)
            list:SetPoint("TOPLEFT", p, "TOPLEFT", PAD, -(TOP + boxH + 8))
            div:SetPoint("TOPLEFT", p, "TOPLEFT", PAD, -(TOP + boxH + 4))
        else
            list:SetPoint("TOPLEFT", p, "TOPLEFT", PAD, -TOP)
            box:SetPoint("TOPLEFT", p, "TOPLEFT", bx, -(TOP + listH + 8))
            div:SetPoint("TOPLEFT", p, "TOPLEFT", PAD, -(TOP + listH + 4))
        end
        div:SetHeight(1)
        div:SetWidth(w)
        p:SetSize(PAD + w + PAD, TOP + listH + 8 + boxH + 6 + BAR_H + PAD)
    end
end


local function DrawRow(r, b, held, db, ctx)
    r.binding = b
    if b.header or b.note then
        r.state = nil
        r:SetAlpha(1)
        r.icon:Hide()
        r.bg:SetColorTexture(1, 1, 1, b.header and 0.06 or 0)
        r.name:SetText(b.header and ("|cffffd100" .. b.name .. "|r") or ("|cff808080" .. b.name .. "|r"))
        r.combo:SetText("")
        return
    end
    local state = b.unbound and ns.NEXT or ns.Classify(b.mods, held)
    if b.unknown then state = ns.UNKNOWN end
    -- Click casts only fire over unit frames; mouse keybinds only in the world.
    if state == ns.READY and ((ctx == "world" and b.info) or (ctx == "unit" and b.mouse)) then state = ns.NEXT end
    if ns.casting then
        state = ns:IsCastingRow(b) and ns.CASTING or ns.OUT -- during a cast: only the cast row is lit
    end
    r.state = state
    r.icon:SetTexture(b.icon)
    r.icon:SetShown(b.icon ~= nil)
    local cd = not b.unknown and ns:CooldownTag(b) or ""
    r.name:SetText(b.unknown and ("|cff808080" .. ns.DisplayName(b) .. "|r |cff707070(" .. ns.OffText(b) .. ")|r")
        or (ns.DisplayName(b) .. cd))
    if r.icon.SetDesaturated then r.icon:SetDesaturated((b.unknown or cd ~= "") and true or false) end
    r.combo:SetText(b.comboText)
    if state == ns.UNKNOWN then
        r:SetAlpha(0.6)
        r.bg:SetColorTexture(0, 0, 0, 0)
        Color(r.combo, GREY45)
    elseif state == ns.CASTING then
        r:SetAlpha(1)
        r.bg:SetColorTexture(unpack(CAST_BG))
        Color(r.combo, CAST_TEXT)
    elseif state == ns.READY then
        r:SetAlpha(1)
        r.bg:SetColorTexture(unpack(cd ~= "" and COOLDOWN_BG or READY_BG))
        Color(r.combo, cd ~= "" and COOLDOWN_TEXT or GOLD)
    else
        r:SetAlpha(state == ns.NEXT and db.nextAlpha or db.dimAlpha)
        r.bg:SetColorTexture(0, 0, 0, 0)
        Color(r.combo, GREY80)
    end
end

-- Click Cast tab list: the click casts, then every mouse keybind (they also fire on mouse buttons).
function ns:ClickItems()
    local casts, mouse, other = self.bindings or {}, self.mouseRows or {}, self.otherSpecRows or {}
    if #mouse == 0 and #other == 0 then return casts end
    local items = { { header = true, name = "Click casts" } }
    if #casts == 0 then items[2] = { note = true, name = "No click casts yet." } end
    for _, b in ipairs(casts) do items[#items + 1] = b end
    if #other > 0 then
        items[#items + 1] = { header = true, name = "Other spec" }
        for _, b in ipairs(other) do items[#items + 1] = b end
    end
    if #mouse > 0 then
        items[#items + 1] = { header = true, name = "Mouse keybinds" }
        for _, b in ipairs(mouse) do items[#items + 1] = b end
    end
    return items
end

-- The mouse keybind for this mouse button with exactly these held keys (or the one being cast).
function ns:MouseKeybindFor(button, held)
    local key = ns.ModKey(held)
    for _, r in ipairs(self.mouseRows or {}) do
        if r.part == button then
            if self.casting then
                if self:IsCastingRow(r) then return r end
            elseif r.modKey == key then
                return r
            end
        end
    end
end

-- What a mouse button does in the game world with these keys: its mouse keybind, else the plain
-- button's keybind (the game falls back to it when a modified click has no binding), else the
-- game's own default for Left and Right. Returns name, icon, or nil.
local WORLD_DEFAULT = { LeftButton = "Select / Rotate Camera", RightButton = "Interact / Mouse Look" }
ns.WORLD_DEFAULT = WORLD_DEFAULT
function ns:WorldActionFor(button, held)
    local kr = self:MouseKeybindFor(button, held)
    if not kr and next(held) then kr = self:MouseKeybindFor(button, {}) end
    if kr then return ns.DisplayName(kr), kr.icon end
    return WORLD_DEFAULT[button]
end

-- Mouse picture for a known pointer place ("unit" or "world"): what fires there is lit, the rest grey.
local function FillByContext(self, mouse, held, ctx)
    for _, button in ipairs(ns.BUTTONS) do
        local part = mouse.parts[button]
        local b = self:ReadyFor(button, held)
        local name, icon, mode, show
        if ctx == "unit" then
            local kr = self:MouseKeybindFor(button, held)
            if b then
                show, name, icon = b, b.name .. (b.unknown and "" or self:CooldownTag(b)), b.icon
                mode = b.unknown and "unknown" or "lit"
                if kr then name = name .. "\n|cff808080Key: " .. ns.DisplayName(kr) .. "|r" end
            elseif kr then
                show, name, icon, mode = kr, ns.DisplayName(kr) .. " (key)", kr.icon, "dim"
            end
        else
            local wname, wicon = self:WorldActionFor(button, held)
            if wname then
                name, icon, mode = wname, wicon, "lit"
                show = self:MouseKeybindFor(button, held) or (next(held) and self:MouseKeybindFor(button, {})) or b
                if show and show ~= b then
                    if show.unknown then mode = "unknown" else name = name .. self:CooldownTag(show) end
                end
                if b then name = name .. "\n|cff808080Click cast: " .. b.name .. "|r" end
            elseif b then
                show, name, icon, mode = b, b.name, b.icon, "dim"
            end
        end
        part.binding = show
        ns.SetMousePart(part, name, icon, mode)
    end
    self:PaintMousePress(mouse)
end

-- Fill a mouse picture with click casts for the held keys (or the one being cast).
-- withKeys: also show mouse keybinds (they work in the world, not over unit frames).
-- ctx: "unit" / "world" = where the pointer is (lights only what fires there); nil = show both.
function ns:FillClickMouse(mouse, held, withKeys, ctx)
    if ctx and withKeys and not self.casting then return FillByContext(self, mouse, held, ctx) end
    for _, button in ipairs(ns.BUTTONS) do
        local part = mouse.parts[button]
        local b = self:ReadyFor(button, held)
        if self.casting then -- during a cast: the button that cast it
            b = nil
            for _, cb in ipairs(self.bindings or {}) do
                if cb.button == button and self:IsCastingRow(cb) then b = cb; break end
            end
        end
        local kr = withKeys and self:MouseKeybindFor(button, held) or nil
        local show = b or kr -- nil when the button has nothing
        local name = show and (show.name .. (show.unknown and "" or self:CooldownTag(show)))
        if b and kr then
            name = b.name .. (b.unknown and "" or self:CooldownTag(b)) .. "\n|cff808080Key: " .. ns.DisplayName(kr) .. "|r"
        elseif kr then
            name = ns.DisplayName(kr) .. " |cff808080(key)|r"
        end
        part.binding = show
        local mode = show and ((show.unknown and "unknown") or (self.casting and "cast") or "lit")
        ns.SetMousePart(part, name, show and show.icon, mode)
    end
    self:PaintMousePress(mouse)
end

function ns:UpdatePanel()
    local p = self.panel
    if not p then return end
    local db, held = self.db, self.held or {}
    local onKeys = db.tab == "keys"
    self.cdShown = false -- set again by CooldownLeft while a cooldown is drawn
    local useGrid = not onKeys and db.clickLayout == "grid"
    local list = onKeys and (self.keyItems or {}) or (useGrid and self:GridLeftovers()) or self:ClickItems()
    local maxRows = useGrid and GRID_MAX_ROWS or MAX_ROWS
    local ctx = not onKeys and self.mouseContext or nil

    -- Header
    local view = self:CurrentView()
    for _, v in ipairs(ns.VIEWS) do if v.key == view then p.view.text:SetText(v.label) end end
    p.view:SetWidth(useGrid and VIEW_W_GRID or VIEW_W)
    -- No list shown: List or Grid makes no difference, so the title says only "Click Casts".
    if view ~= "keys" and self.db[SideField(self)] == "ONLY" then p.view.text:SetText("Click Casts") end
    local group, nGroups, specName, specIcon = ns.SpecInfo()
    p.spec:SetShown(nGroups > 1 and group ~= nil)
    if nGroups > 1 and group then
        p.spec.text:SetText((specIcon and ("|T" .. specIcon .. ":14:14|t ") or "")
            .. "|cffd0d0d0" .. (specName or ("Spec " .. group)) .. "|r")
    end
    local side = onKeys and db.keyboardSide or db.footerSide
    p.side.chevron:SetShown(side ~= "NONE" and side ~= "ONLY")
    p.side.mouseIcon:SetShown(side == "ONLY")
    Turn(p.side.chevron, side)
    p.side.eye:SetShown(side == "NONE" and p.side.eye.ok)
    p.side.minus:SetShown(side == "NONE" and not p.side.eye.ok)
    local plus = db.collapsed and "Plus" or "Minus"
    p.collapse:SetNormalTexture("Interface\\Buttons\\UI-" .. plus .. "Button-Up")
    p.collapse:SetPushedTexture("Interface\\Buttons\\UI-" .. plus .. "Button-Down")
    if db.collapsed then
        p.list:Hide()
        p.footer:Hide()
        p.keybox:Hide()
        p.divider:Hide()
        p.poller:Hide() -- nothing to light up: stop polling
        p.headerBar:Hide()
        p:SetHeight(COLLAPSED_H)
        return
    end
    p.poller:Show()
    p.headerBar:Show()

    -- Rows, from the scroll offset.
    local maxOffset = math.max(0, #list - maxRows)
    p.offset = math.max(0, math.min(p.offset or 0, maxOffset))
    local shown = math.min(#list, maxRows)
    local gridH = 0
    p.grid:SetShown(useGrid)
    if useGrid then gridH = self:UpdateGrid(held, ctx) + 2 * GRID_PAD + (#list > 0 and 4 or 0) end
    p.rowTop:SetPoint("TOPLEFT", 0, -gridH)
    p.rowTop:SetPoint("TOPRIGHT", 0, -gridH)
    for i, r in ipairs(p.rows) do
        local b = list[i + p.offset]
        if b and i <= shown then
            DrawRow(r, b, held, db, ctx)
            r:Show()
        else
            r.binding = nil
            r:Hide()
        end
    end
    p.empty:SetShown(#list == 0 and not useGrid)
    p.more:Hide()
    local listH = gridH + math.max(shown, (#list == 0 and not useGrid) and 2 or 0) * ROW_H
    if maxOffset > 0 then
        p.scrollHint:SetText(string.format("|cff808080%d-%d of %d. Scroll for more.|r",
            p.offset + 1, p.offset + shown, #list))
        p.scrollHint:ClearAllPoints()
        p.scrollHint:SetPoint("TOPLEFT", p.list, "TOPLEFT", 4, -(listH + 3))
        listH = listH + 16
    else
        p.scrollHint:SetText("")
    end
    self:LayoutPanel(listH)
    if onKeys then
        self:UpdateKeyboard(held)
        return
    end

    -- Modifier keys, laid out like the bottom left of the player's keyboard: Shift on top; under it
    -- Ctrl, Windows key, Alt (Windows) or fn, Control, Option, Command (Mac). Lit when held; the small
    -- number = casts you get by adding that key.
    local mac = ns.IsMac()
    local row2 = mac and { { "FN", 0.9 }, { "CTRL", 1.1 }, { "ALT", 1.1 }, { "META", 1.3 } }
        or { { "CTRL", 1.25 }, { "WIN", 1.0 }, { "ALT", 1.25 } }
    if not mac and self.usesMeta then row2[#row2 + 1] = { "META", 1.25 } end
    local rowW = -KEY_GAP
    for _, e in ipairs(row2) do rowW = rowW + math.floor(e[2] * KEY_U) + KEY_GAP end
    local x0 = math.floor((FOOTER_W - rowW) / 2)
    for _, k in pairs(p.keys) do k:Hide() end
    p.keyWin:Hide()
    p.keyFn:Hide()
    local function Place(k, x, y, w)
        k:SetWidth(w)
        k:ClearAllPoints()
        k:SetPoint("TOPLEFT", p.footer, "TOPLEFT", x, y)
        k:Show()
    end
    Place(p.keys.SHIFT, x0, -8, math.floor(2.25 * KEY_U))
    local x = x0
    for _, e in ipairs(row2) do
        local w = math.floor(e[2] * KEY_U)
        local k = (e[1] == "WIN" and p.keyWin) or (e[1] == "FN" and p.keyFn) or p.keys[e[1]]
        Place(k, x, -(8 + KEY_H + KEY_GAP), w)
        x = x + w + KEY_GAP
    end
    for _, m in ipairs(ns.MODS) do
        local k = p.keys[m]
        if k:IsShown() then
            k.label:SetText(mac and MAC_LABEL[m] or ns.MOD_LABEL[m])
            if held[m] then
                k:SetColors(LIT, EDGE_LIT)
                Color(k.label, WHITE)
                k.count:SetText("held")
                Color(k.count, WHITE)
            else
                k:SetColors(UNLIT, EDGE)
                Color(k.label, GOLD)
                local n = self:CountWithExtra(m, held)
                k.count:SetText(n > 0 and ("+" .. n .. " cast" .. (n == 1 and "" or "s")) or "-")
                Color(k.count, n > 0 and GREY80 or GREY40)
            end
        end
    end

    self:FillClickMouse(p.mouse, held, true, self.mouseContext)
    self:PaintMousePress(p.mouse)

    -- Buttons the mouse picture does not have (Button6 and up).
    local extra = {}
    local key = ns.ModKey(held)
    for _, b in ipairs(self.bindings or {}) do
        if b.modKey == key and not p.parts[b.button] then
            extra[#extra + 1] = (ns.BUTTON_LABEL[b.button] or b.button) .. ": " .. b.name
        end
    end
    -- Wheel keybinds: one line each, Up above Down (like the wheel), so long names do not wrap.
    local wheel = {}
    for _, r in ipairs(self.mouseRows or {}) do -- wheel and buttons 6+ keybinds
        if r.modKey == key and not r.part then
            local base = select(2, ns.ParseKey(r.key))
            local line = ns.WheelLine(base, ns.KeyText(base) .. ": " .. r.name)
            if base:find("^MOUSEWHEEL") then wheel[base] = line else extra[#extra + 1] = line end
        end
    end
    local lines = {}
    if wheel.MOUSEWHEELUP then lines[#lines + 1] = wheel.MOUSEWHEELUP end
    if wheel.MOUSEWHEELDOWN then lines[#lines + 1] = wheel.MOUSEWHEELDOWN end
    if #extra > 0 then lines[#lines + 1] = table.concat(extra, "   ") end
    p.other:SetText(table.concat(lines, "\n"))
end
