-- Click Cast Crib Sheet: grid view of the Click Cast tab (db.clickLayout = "grid").
-- Columns: no modifier, Shift, Ctrl, Alt. Rows: Left, Middle, Right, Button 4, Button 5, Wheel Down, Wheel Up.
-- A cell has two halves: the click cast on top, the mouse keybind for the same button and keys under it.
-- Casts the grid has no cell for (two or more modifiers, Button 6+) stay in the list under it.
local _, ns = ...

ns.GRID_COLS = { { key = "", label = "None" }, { key = "SHIFT-", label = "Shift" },
    { key = "CTRL-", label = "Ctrl" }, { key = "ALT-", label = "Alt" } }
ns.GRID_ROWS = { "LeftButton", "MiddleButton", "RightButton", "Button4", "Button5", "MOUSEWHEELUP", "MOUSEWHEELDOWN" }
local defaultRows = {} -- button -> the game's own world action row (Left, Right)
local ROW_LABEL = { MOUSEWHEELDOWN = "Wheel Down", MOUSEWHEELUP = "Wheel Up" }

-- Where a mouse keybind sits: its mouse picture button, else the bare key (the wheel, Button 6+).
local function PartOf(r)
    if r.part then return r.part end
    local _, base = ns.ParseKey(r.key or "")
    return base
end

local LABEL_W = 52
local HEAD_H = 18
local HALF_H = 28 -- each cell: click cast half on top, key half under it
local CELL_H = 2 * HALF_H + 1
local GAP = 2     -- between columns
local ROW_GAP = 6 -- between rows, so each two-part row is easy to tell apart
local COL_MODS = {} -- column key -> { SHIFT = true } etc.
for _, c in ipairs(ns.GRID_COLS) do
    local set = {}
    for m in c.key:gmatch("(%u+)%-") do set[m] = true end
    COL_MODS[c.key] = set
end

local IN_GRID_COL, IN_GRID_ROW = {}, {}
for _, c in ipairs(ns.GRID_COLS) do IN_GRID_COL[c.key] = true end
for _, b in ipairs(ns.GRID_ROWS) do IN_GRID_ROW[b] = true end

-- db.gridClickOnly: the grid shows click casts only (one-part cells); rows with no click cast are left out.
local function ClickOnly(self) return self.db and self.db.gridClickOnly end

-- Grid rows to show now: all of them, or (click casts only) those with a click cast in some column.
function ns:GridRowsShown()
    local shown = {}
    for r, button in ipairs(ns.GRID_ROWS) do
        local keep = not ClickOnly(self)
        if not keep then
            for _, b in ipairs(self.bindings or {}) do
                if b.button == button and IN_GRID_COL[b.modKey] then keep = true; break end
            end
        end
        if keep then shown[#shown + 1] = r end
    end
    return shown
end

local function CellH(self) return ClickOnly(self) and HALF_H or CELL_H end
local function RowGap(self) return ClickOnly(self) and GAP or ROW_GAP end

function ns.GridHeight()
    local self = ns
    return HEAD_H + #self:GridRowsShown() * (CellH(self) + RowGap(self))
end

-- The click cast and the mouse keybind for one cell (either can be nil).
function ns:GridCell(button, modKey)
    local b, kr
    for _, x in ipairs(self.bindings or {}) do
        if x.button == button and x.modKey == modKey then b = x; break end
    end
    for _, x in ipairs(self.mouseRows or {}) do
        if PartOf(x) == button and x.modKey == modKey then kr = x; break end
    end
    -- Left and Right with no key binding: the game's own world action (camera, mouse look).
    if not kr and modKey == "" and ns.WORLD_DEFAULT[button] then
        kr = defaultRows[button]
        if not kr then
            kr = { name = ns.WORLD_DEFAULT[button], mods = {}, modKey = "", comboText = ns.BUTTON_LABEL[button],
                where = "Game default", gameDefault = true }
            defaultRows[button] = kr
        end
    end
    return b, kr
end

-- List rows for what the grid cannot show.
function ns:GridLeftovers()
    local casts, keys, other = {}, {}, self.otherSpecRows or {}
    for _, b in ipairs(self.bindings or {}) do
        if not (IN_GRID_ROW[b.button] and IN_GRID_COL[b.modKey]) then casts[#casts + 1] = b end
    end
    for _, r in ipairs(self.mouseRows or {}) do
        if not (IN_GRID_ROW[PartOf(r)] and IN_GRID_COL[r.modKey]) then keys[#keys + 1] = r end
    end
    local items = {}
    local function section(name, rows)
        if #rows == 0 then return end
        items[#items + 1] = { header = true, name = name }
        for _, b in ipairs(rows) do items[#items + 1] = b end
    end
    section("More click casts", casts)
    section("Other spec", other)
    if not ClickOnly(self) then section("More mouse keybinds", keys) end
    return items
end

function ns:CreateGrid(parent)
    local T = ns.MakeText
    local g = CreateFrame("Frame", nil, parent)
    g:SetHeight(ns.GridHeight())
    g.heads, g.labels, g.cells = {}, {}, {}
    for i, c in ipairs(ns.GRID_COLS) do
        local h = T(g, "small", "CENTER")
        h:SetHeight(HEAD_H)
        h:SetText(c.label)
        g.heads[i] = h
    end
    for r, button in ipairs(ns.GRID_ROWS) do
        local y = -(HEAD_H + (r - 1) * (CELL_H + ROW_GAP))
        local l = T(g, "small", "LEFT")
        l:SetPoint("LEFT", g, "TOPLEFT", 2, y - HALF_H) -- level with the line between the halves
        l.y = y
        l:SetWidth(LABEL_W - 4)
        l:SetText(ROW_LABEL[button] or ns.BUTTON_LABEL[button])
        g.labels[r] = l
        g.cells[r] = {}
        for i in ipairs(ns.GRID_COLS) do
            -- Two halves: click cast on top, key binding under it. An empty half shows "-".
            local cell = CreateFrame("Button", nil, g)
            cell:SetHeight(CELL_H)
            local function Half(top)
                local h = ns.MakeBox(cell, 10, HALF_H)
                h:SetPoint(top and "TOPLEFT" or "BOTTOMLEFT")
                h:SetPoint(top and "TOPRIGHT" or "BOTTOMRIGHT")
                h.icon = h:CreateTexture(nil, "ARTWORK")
                h.icon:SetSize(14, 14)
                h.icon:SetPoint("TOPLEFT", 3, -3)
                h.text = T(h, "small", "LEFT")
                h.text:SetPoint("TOPLEFT", 20, -3)
                h.text:SetPoint("BOTTOMRIGHT", -2, 2)
                h.text:SetJustifyV("TOP")
                h.text:SetWordWrap(true)
                return h
            end
            cell.top, cell.bottom = Half(true), Half(false)
            cell.icon, cell.name = cell.top.icon, cell.top.text
            cell.keyIcon, cell.key = cell.bottom.icon, cell.bottom.text
            cell:SetScript("OnEnter", function(f) ns.ShowCellTooltips(f, f.cast, f.keybind) end)
            cell:SetScript("OnLeave", ns.HideCellTooltips)
            g.cells[r][i] = cell
        end
    end
    g:SetScript("OnSizeChanged", function(f) ns.LayoutGrid(f) end)
    return g
end

-- Column widths follow the grid width. Rows: the shown ones, one under the other; cells are one or two
-- parts high (click casts only, or click cast + key binding).
function ns.LayoutGrid(g)
    local w = g:GetWidth() or 0
    if w < 1 then return end
    local self = ns
    local cellH, rowGap, two = CellH(self), RowGap(self), not ClickOnly(self)
    local colW = math.floor((w - LABEL_W - GAP * #ns.GRID_COLS) / #ns.GRID_COLS)
    local slot = {}
    for n, r in ipairs(self:GridRowsShown()) do slot[r] = n end
    for r in ipairs(ns.GRID_ROWS) do
        local l, n = g.labels[r], slot[r]
        l:SetShown(n ~= nil)
        if n then
            local y = -(HEAD_H + (n - 1) * (cellH + rowGap))
            l:ClearAllPoints()
            l:SetPoint("LEFT", g, "TOPLEFT", 2, y - (two and HALF_H or HALF_H / 2))
        end
    end
    for i, h in ipairs(g.heads) do
        local x = LABEL_W + (i - 1) * (colW + GAP)
        h:ClearAllPoints()
        h:SetPoint("TOPLEFT", x, 0)
        h:SetWidth(colW)
        for r in ipairs(ns.GRID_ROWS) do
            local cell, n = g.cells[r][i], slot[r]
            cell:SetShown(n ~= nil)
            cell.bottom:SetShown(two)
            cell:SetHeight(cellH)
            if n then
                cell:ClearAllPoints()
                cell:SetPoint("TOPLEFT", x, -(HEAD_H + (n - 1) * (cellH + rowGap)))
                cell:SetWidth(colW)
            end
        end
    end
end

local function Color(fs, c, a) fs:SetTextColor(c[1], c[2], c[3], a or 1) end
-- Shared colours and rows: a redraw (up to twice a second while a cooldown runs) makes no new tables.
local WHITE, CAST_TEXT, KEY_TEXT = { 1, 1, 1 }, { 0.85, 0.85, 0.85 }, { 0.6, 0.75, 0.9 }
local COOLDOWN_FILL = { 0.7, 0.1, 0.1, 0.45 }

-- Colour one half of a cell for the cell state. lit: this half fires now.
local function Paint(self, half, row, state, lit, onCooldown)
    local C = ns.COLORS
    if state == ns.CASTING then
        if row and self:IsCastingRow(row) then half:SetColors(C.PRESSED, C.PRESSED_EDGE)
        else half:SetColors(C.UNLIT, C.EDGE) end
    elseif state == ns.READY then
        half:SetColors((lit and row) and (onCooldown and COOLDOWN_FILL or C.LIT) or C.UNLIT, C.EDGE_LIT)
    else
        half:SetColors(C.UNLIT, C.EDGE)
    end
end

-- Paint the grid for the held keys. ctx: "unit" / "world" / nil, as on the mouse picture.
function ns:UpdateGrid(held, ctx)
    local g = self.panel and self.panel.grid
    if not g then return end
    local sig = (self.db.gridClickOnly and "c" or "k") .. table.concat(self:GridRowsShown(), ",")
    if (g.laidW or 0) ~= g:GetWidth() or g.laidSig ~= sig then
        g.laidW, g.laidSig = g:GetWidth(), sig
        g:SetHeight(ns.GridHeight())
        ns.LayoutGrid(g)
    end
    local clickOnly = self.db.gridClickOnly
    local db, C = self.db, ns.COLORS
    local heldKey = ns.ModKey(held)
    for i, c in ipairs(ns.GRID_COLS) do
        Color(g.heads[i], c.key == heldKey and WHITE or C.GOLD)
    end
    for r, button in ipairs(ns.GRID_ROWS) do
        for i, col in ipairs(ns.GRID_COLS) do
            local cell = g.cells[r][i]
            local b, kr = self:GridCell(button, col.key)
            if clickOnly then kr = nil end -- key bindings and game defaults are hidden
            local state = ns.Classify(COL_MODS[col.key], held)
            -- Click casts fire over unit frames, mouse keybinds in the world.
            local castLit = state == ns.READY and ctx ~= "world" and not (b and b.unknown)
            local keyLit = state == ns.READY and ctx ~= "unit" and not (kr and kr.unknown)
            if self.casting then
                local hit = (b and self:IsCastingRow(b)) or (kr and self:IsCastingRow(kr))
                state = hit and ns.CASTING or ns.OUT
                castLit, keyLit = false, false
            end
            cell.binding, cell.cast, cell.keybind = b or kr, b, kr
            local cd = (b and not b.unknown) and self:CooldownTag(b) or ""
            local kcd = (kr and not kr.unknown) and self:CooldownTag(kr) or ""
            -- Top half: the click cast.
            local top, bottom = cell.top, cell.bottom
            top.icon:SetTexture(b and b.icon or nil)
            top.icon:SetShown(b ~= nil)
            if top.icon.SetDesaturated then top.icon:SetDesaturated((b and (b.unknown or cd ~= "")) and true or false) end
            top.text:SetText(not b and "|cff505050-|r" or b.unknown and ("|cff808080" .. b.name .. "|r") or (b.name .. cd))
            Color(top.text, castLit and WHITE or CAST_TEXT)
            -- Bottom half: the key binding.
            bottom.icon:SetTexture(kr and kr.icon or nil)
            bottom.icon:SetShown(kr ~= nil)
            if bottom.icon.SetDesaturated then bottom.icon:SetDesaturated((kr and (kr.unknown or kcd ~= "")) and true or false) end
            bottom.text:SetText(not kr and "|cff505050-|r" or kr.unknown and ("|cff808080" .. ns.DisplayName(kr) .. "|r")
                or (ns.DisplayName(kr) .. kcd))
            Color(bottom.text, keyLit and WHITE or KEY_TEXT)
            top.pressed, bottom.pressed = nil, nil
            Paint(self, top, b, state, castLit, cd ~= "")
            Paint(self, bottom, kr, state, keyLit, kcd ~= "")
            if state == ns.CASTING then
                cell:SetAlpha(1)
            elseif state == ns.READY then
                cell:SetAlpha((b or kr) and 1 or db.nextAlpha)
            else
                cell:SetAlpha(state == ns.NEXT and db.nextAlpha or db.dimAlpha)
            end
        end
    end
    self:PaintGridPress(g, held, ctx)
    return ns.GridHeight()
end

-- A held mouse button (or the wheel just turned) lights the half that fires: the column of the held
-- keys; the click cast over a unit frame, else the key binding. A modified click with no key binding
-- falls back to the plain one (the game does that too), so camera turning lights "None".
function ns:PaintGridPress(g, held, ctx)
    if self.casting then return end
    local col
    for i, c in ipairs(ns.GRID_COLS) do if c.key == ns.ModKey(held) then col = i end end
    if not col then return end
    local C = ns.COLORS
    for r, button in ipairs(ns.GRID_ROWS) do
        local down = self.mouseDown[button] or (self.wheelDir == button and self:WheelFlashing())
        if down then
            local cell = g.cells[r][col]
            local half
            if ctx == "unit" or (ctx == nil and cell.cast) then
                half = cell.cast and cell.top
            else
                if not cell.keybind then cell = g.cells[r][1] end
                half = cell.keybind and cell.bottom:IsShown() and cell.bottom
            end
            if half then
                cell:SetAlpha(1)
                half:SetColors(C.PRESSED, C.PRESSED_EDGE)
                half.pressed = true
            end
        end
    end
end

function ns:SetClickLayout(layout)
    if layout ~= "list" and layout ~= "grid" then return end
    self.db.clickLayout = layout
    if self.panel then self.panel.offset = 0 end
    self:UpdatePanel()
    if self.RefreshOptions then self:RefreshOptions() end
end
