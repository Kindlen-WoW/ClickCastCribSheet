-- Click Cast Crib Sheet: the panel. A header like Blizzard's damage meter (view menu, quick
-- layout button, gear menu, minimize, close), a scrolling list, and the modifier keys and mouse box.
local _, ns = ...

local WIDTH = 360
local ROW_H = 22
local MAX_ROWS = 24 -- rows on screen; the mouse wheel scrolls the rest
local GRID_MAX_ROWS = 10 -- rows under the grid (grid view)
local PAD = 10
local KEY_H = 30
local MOUSE_W, MOUSE_H = 110, 140
local MIDDLE_ROOM = 52 -- above the mouse: the middle button label (up to 3 lines: name, cast, key)
local ARROW_ROW = 16 -- top of the keys/mouse box: the small arrows that move it
local FOOTER_H = ARROW_ROW + KEY_H + 16 + MOUSE_H + 18 + MIDDLE_ROOM
local LIST_W = WIDTH - 2 * PAD
local FOOTER_W = WIDTH - 2 * PAD
local GRID_LIST_W = 448 -- grid view: a wider panel
local GRID_PAD = 4 -- grid view: space around the grid
local TOP = PAD + 26 -- below the header
local COLLAPSED_H = TOP - 2 -- minimized: the header only
local BAR_H = 0      -- (was the bottom bar; Options and Edit now live in the gear menu)
local VIEW_W = 168 -- the view menu button
local HEADER_BTN = 18 -- minimize and close buttons
local HEADER_Y = -(PAD - 2 + 11) -- middle of the header row
-- Blizzard's gear button art (the damage meter's settings button). Fallback: the old options icon.
local GEAR = {
    normal = "common-dropdown-a-button-settings-shadowless",
    hover = "common-dropdown-a-button-settings-hover-shadowless",
    pressed = "common-dropdown-a-button-settings-pressed-shadowless",
    open = "common-dropdown-a-button-settings-open-shadowless",
}
ns.FOOTER_SIDES = { "BOTTOM", "TOP", "LEFT", "RIGHT", "NONE" }
-- The views in the header menu. "list" and "grid" are the Click Cast tab (db.tab = "clicks") with that
-- db.clickLayout; "keys" is the Keybinding tab. The saved fields stay the same as before views.
ns.VIEWS = {
    { key = "list", label = "Click Casts: List" },
    { key = "grid", label = "Click Casts: Grid" },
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

ns.MakeBox, ns.MakeText = MakeBox, Text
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
function ns:CreateMouse(parent)
    local mouse = CreateFrame("Frame", nil, parent)
    mouse:SetSize(MOUSE_W, MOUSE_H)
    local half = (MOUSE_W - 2) / 2
    local shape = {
        LeftButton = { half, 58, "TOPLEFT", 0, 0 },
        RightButton = { half, 58, "TOPRIGHT", 0, 0 },
        MiddleButton = { 16, 32, "TOP", 0, -10 },
        Button5 = { 10, 22, "TOPLEFT", -11, -66 },
        Button4 = { 10, 22, "TOPLEFT", -11, -92 },
    }
    mouse.body = MakeBox(mouse, MOUSE_W, MOUSE_H - 60)
    mouse.body:SetPoint("TOPLEFT", 0, -60)
    mouse.parts = {}
    for _, button in ipairs(ns.BUTTONS) do
        local d = shape[button]
        local part = MakeBox(mouse, d[1], d[2], "Button")
        part:SetPoint(d[3], d[4], d[5])
        part.button = button
        if button == "MiddleButton" or button:find("^Button") then part:SetFrameLevel(mouse:GetFrameLevel() + 3) end
        if button == "LeftButton" or button == "RightButton" then
            part.icon = part:CreateTexture(nil, "ARTWORK")
            part.icon:SetSize(26, 26)
            part.icon:SetPoint("CENTER", button == "LeftButton" and -6 or 6, 0)
        end
        part.label = Text(parent, "small", "CENTER")
        part.label:SetWidth(100)
        part:SetScript("OnEnter", function(f) ns.ShowBindingTooltip(f, f.binding) end)
        part:SetScript("OnLeave", function() GameTooltip:Hide() end)
        mouse.parts[button] = part
    end
    local lp = mouse.parts
    lp.LeftButton.label:SetPoint("RIGHT", lp.LeftButton, "LEFT", -8, 8)
    lp.LeftButton.label:SetJustifyH("RIGHT")
    lp.RightButton.label:SetPoint("LEFT", lp.RightButton, "RIGHT", 8, 8)
    lp.RightButton.label:SetJustifyH("LEFT")
    lp.MiddleButton.label:SetPoint("BOTTOM", mouse, "TOP", 0, 4)
    lp.MiddleButton.label:SetWidth(200) -- centred above the mouse: room for long names
    lp.Button5.label:SetPoint("RIGHT", lp.Button5, "LEFT", -6, 0)
    lp.Button5.label:SetJustifyH("RIGHT")
    lp.Button4.label:SetPoint("RIGHT", lp.Button4, "LEFT", -6, 0)
    lp.Button4.label:SetJustifyH("RIGHT")
    return mouse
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
-- The view now shown: "list", "grid" or "keys".
function ns:CurrentView()
    if self.db.tab == "keys" then return "keys" end
    return self.db.clickLayout == "grid" and "grid" or "list"
end

function ns:SelectView(view)
    if view == "keys" then return self:SelectTab("keys") end
    if view ~= "list" and view ~= "grid" then return end
    self.db.clickLayout = view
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

-- Where the keys and mouse (or the keyboard) sit. The view's own setting: footerSide on the click
-- views, keyboardSide on Key Bindings. "NONE" = hidden; the last place shown is kept in <field>Last.
local function SideField(self) return self.db.tab == "keys" and "keyboardSide" or "footerSide" end

function ns:SetBoxSide(side)
    local field = SideField(self)
    if side ~= "NONE" then self.db[field .. "Last"] = side end
    if field == "keyboardSide" then self:SetKeyboardSide(side) else self:SetFooterSide(side) end
end

-- Header toggle: hide the keys and mouse, or show them again where they were.
function ns:ToggleBox()
    local field = SideField(self)
    local now = self.db[field]
    if now == "NONE" then
        local last = self.db[field .. "Last"]
        self:SetBoxSide((last and last ~= "NONE") and last or "BOTTOM")
    else
        self.db[field .. "Last"] = now
        self:SetBoxSide("NONE")
    end
end

-- Chevron art (points right); turned for the other sides.
local CHEVRON = "Interface\\ChatFrame\\ChatFrameExpandArrow"
local TURN = { RIGHT = 0, BOTTOM = -math.pi / 2, LEFT = math.pi, TOP = math.pi / 2 }
local function Chevron(parent, size)
    local t = parent:CreateTexture(nil, "ARTWORK")
    t:SetSize(size, size)
    t:SetPoint("CENTER")
    t:SetTexture(CHEVRON)
    return t
end
local function Turn(t, side) if t.SetRotation then t:SetRotation(TURN[side] or 0) end end

local function Tip(f, text)
    f:SetScript("OnEnter", function(b)
        GameTooltip:SetOwner(b, "ANCHOR_TOP")
        GameTooltip:SetText(type(text) == "function" and text() or text)
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- Header button: a chevron toward where the box is, or a minus while it is hidden.
local function MakeBoxToggle(p)
    local b = CreateFrame("Button", nil, p)
    b:SetSize(HEADER_BTN, HEADER_BTN)
    b.chevron = Chevron(b, 16)
    b.minus = b:CreateTexture(nil, "ARTWORK")
    b.minus:SetSize(10, 2)
    b.minus:SetPoint("CENTER")
    b.minus:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
    b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    b:SetScript("OnClick", function() ns:ToggleBox() end)
    Tip(b, function()
        local what = ns.db.tab == "keys" and "keyboard and mouse" or "keys and mouse"
        return (ns.db[SideField(ns)] == "NONE" and "Show the " or "Hide the ") .. what
    end)
    return b
end

-- Four small chevrons at the top right of the box: put the box on that side of the list.
-- The lit one shows where the box is now. Each has a tooltip.
local ARROW_ORDER = { "LEFT", "TOP", "BOTTOM", "RIGHT" }
local ARROW_TIP = { LEFT = "Move to the left", TOP = "Move to the top", BOTTOM = "Move to the bottom",
    RIGHT = "Move to the right" }
local function MakeSideArrows(box)
    local row = CreateFrame("Frame", nil, box)
    row:SetSize(4 * 14, 14)
    row:SetPoint("TOPRIGHT", 0, 0)
    row.buttons = {}
    for i, side in ipairs(ARROW_ORDER) do
        local b = CreateFrame("Button", nil, row)
        b:SetSize(14, 14)
        b:SetPoint("LEFT", (i - 1) * 14, 0)
        b.chevron = Chevron(b, 14)
        Turn(b.chevron, side)
        b.side = side
        b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
        b:SetScript("OnClick", function() ns:SetBoxSide(side) end)
        Tip(b, ARROW_TIP[side])
        row.buttons[side] = b
    end
    return row
end

-- Light the arrow for the box's place.
local function PaintArrows(row, side)
    for s, b in pairs(row.buttons) do
        if s == side then b.chevron:SetVertexColor(1, 0.82, 0) else b.chevron:SetVertexColor(0.5, 0.5, 0.5) end
    end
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

local function HasAtlas(name)
    return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name) ~= nil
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

    p.side = MakeBoxToggle(p)
    p.side:SetPoint("RIGHT", p.gear, "LEFT", -2, 0)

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
        k.label:SetPoint("TOP", 0, -3)
        k.label:SetText(ns.MOD_LABEL[m])
        k.count = Text(k, "small", "CENTER")
        k.count:SetPoint("BOTTOM", 0, 2)
        p.keys[m] = k
    end

    local mouse = self:CreateMouse(p.footer)
    mouse:SetPoint("TOP", p.footer, "TOP", 0, -(ARROW_ROW + KEY_H + MIDDLE_ROOM))
    p.mouse, p.parts = mouse, mouse.parts

    p.other = Text(p.footer, "small", "LEFT")
    p.other:SetPoint("BOTTOMLEFT", 2, 2)
    p.footerArrows = MakeSideArrows(p.footer)
    p.other:SetPoint("BOTTOMRIGHT", -2, 2)

    -- Keybinding tab box: keyboard, and the mouse centred under it (keeps the panel narrow).
    local MOUSE_GAP = 8 + 30 -- gap under the keyboard + room for the middle button label
    p.keybox = CreateFrame("Frame", nil, p)
    p.keyboard = self:CreateKeyboard(p.keybox)
    p.keyboard:SetPoint("TOPLEFT", 0, -ARROW_ROW)
    p.keymouse = self:CreateMouse(p.keybox)
    p.keymouse:SetPoint("TOP", p.keyboard, "BOTTOM", 0, -MOUSE_GAP)
    p.keymouse.wheel = Text(p.keybox, "small", "CENTER")
    p.keymouse.wheel:SetWidth(320)
    p.keymouse.wheel:SetPoint("TOP", p.keymouse, "BOTTOM", 0, -4)
    p.keyArrows = MakeSideArrows(p.keybox)
    p.keybox:SetSize(ns.KEYBOARD_W, ARROW_ROW + ns.KEYBOARD_H + MOUSE_GAP + MOUSE_H + 34)
    p.keybox:Hide()

    -- Pressed keys / mouse buttons and toggle states, polled while the panel is on screen.
    p.poller = self:CreateInputPoller(p)

    p.scrollHint = Text(p.list, "small", "LEFT") -- under the list, only while it can scroll

    p:SetScript("OnShow", function()
        ns:RefreshBindings()
        ns:RefreshKeybinds() -- both tabs show mouse keybinds
    end)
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
    div:SetShown(side ~= "NONE")
    if side == "NONE" then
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

local function Color(fs, c) fs:SetTextColor(c[1], c[2], c[3]) end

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
            name = b.name .. (b.unknown and "" or self:CooldownTag(b)) .. "\n|cff99ccffKey: " .. ns.DisplayName(kr) .. "|r"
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
    local side = onKeys and db.keyboardSide or db.footerSide
    p.side.chevron:SetShown(side ~= "NONE")
    p.side.minus:SetShown(side == "NONE")
    Turn(p.side.chevron, side)
    PaintArrows(onKeys and p.keyArrows or p.footerArrows, side)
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
    p.list:Show()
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

    -- Modifier keys: lit when held. The small number = casts you get by adding that key.
    local keyOrder = {}
    for _, m in ipairs(ns.MODS) do
        if m ~= "META" or self.usesMeta or (IsMacClient and IsMacClient()) then keyOrder[#keyOrder + 1] = m end
    end
    local gap = 6
    local keyW = math.floor((FOOTER_W - gap * (#keyOrder - 1)) / #keyOrder)
    for _, k in pairs(p.keys) do k:Hide() end
    for i, m in ipairs(keyOrder) do
        local k = p.keys[m]
        k:SetWidth(keyW)
        k:ClearAllPoints()
        k:SetPoint("TOPLEFT", p.footer, "TOPLEFT", (i - 1) * (keyW + gap), -(ARROW_ROW + 8))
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
        k:Show()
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
    for _, r in ipairs(self.mouseRows or {}) do -- wheel and buttons 6+ keybinds
        if r.modKey == key and not r.part then
            extra[#extra + 1] = ns.KeyText(select(2, ns.ParseKey(r.key))) .. ": " .. r.name
        end
    end
    p.other:SetText(table.concat(extra, "   "))
end
