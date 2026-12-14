-- Click Cast Crib Sheet: help tour. Steps through the panel: a gold outline around one part, and a note
-- box with an arrow beside the panel. Back / Next / Close. Shown once on a first install
-- (db.tourSeen = false only for brand new saved data), and any time from the gear menu or /ccc tour.
local _, ns = ...

local BOX_W = 270
local GOLD = { 1, 0.82, 0 }
local ARROW = "Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up"

-- Rows of one list section: the header row with this name, down to the row before the next header.
local function SectionRows(p, name)
    local first, last
    for _, r in ipairs(p.rows) do
        if r:IsShown() and r.binding then
            if r.binding.header then
                if first then break end
                if r.binding.name == name then first = r end
            elseif first then
                last = r
            end
        end
    end
    return first, last or first
end

-- The list has no headers when there are only click casts: then every row is a click cast.
local function ClickRows(p)
    if p.grid and p.grid:IsVisible() then return p.grid, p.grid end
    local first, last = SectionRows(p, "Click casts")
    if first then return first, last end
    for _, r in ipairs(p.rows) do
        if r:IsShown() then
            first = first or r
            last = r
        end
    end
    return first, last
end

local function ShownKeys(p)
    local first, last
    for _, m in ipairs(ns.MODS) do
        local k = p.keys[m]
        if k and k:IsVisible() then
            first = first or k
            last = k
        end
    end
    return first, last
end

local function BoxShown(f) return f and f:IsVisible() and f or nil end

-- Each step: title, text, and the part to outline (top-left frame, bottom-right frame).
-- A step whose part is not on screen is skipped.
ns.TOUR_STEPS = {
    { title = "Welcome to Click Cast Crib Sheet",
      text = "This panel is a crib sheet for your mouse and keys. It shows what each click does, "
          .. "and what changes when you hold Shift, Ctrl or Alt.\n\nClick Next for a short tour.",
      target = function(p) return p, p end },
    { title = "Click casts",
      text = "Your click casts, from the game's Click Casting window.\n\nThey fire only when the mouse is "
          .. "over a unit frame: party, raid, target or your own frame. There they light up gold.",
      target = ClickRows },
    { title = "Mouse keybinds",
      text = "Key bindings on mouse buttons and the wheel.\n\nThey fire when the mouse is over the open "
          .. "world, not over a unit frame.",
      grid = "Key bindings on mouse buttons and the wheel are the bottom half of each grid cell.\n\nThey fire when "
          .. "the mouse is over the open world, not over a unit frame.",
      target = function(p)
          if p.grid and p.grid:IsVisible() then return p.grid, p.grid end
          return SectionRows(p, "Mouse keybinds")
      end },
    { title = "Modifier keys",
      text = "Hold Shift, Ctrl or Alt:\n- Gold rows fire now.\n- Faded rows need one more key.\n"
          .. "- Nearly hidden rows are ruled out.\n\n\"+3 casts\" says how many casts that key adds.",
      target = ShownKeys },
    { title = "The mouse",
      text = "What each button does right now. It follows your mouse:\n- Over a unit frame: click casts "
          .. "light up.\n- In the world: key bindings and the game's defaults light up.\n"
          .. "- Over this panel: both show.",
      target = function(p) local m = BoxShown(p.mouse); return m, m end },
    { title = "Views",
      text = "Click here to pick a view:\n- Click Casts: List\n- Click Casts: Grid - Full (with key bindings)\n- Click Casts: Grid - Cast only\n- Key Bindings: keys that "
          .. "cast spells, macros or items, and keys you changed from the game's default.",
      target = function(p) return p.view, p.view end },
    { title = "Header buttons",
      text = "Arrow: choose where the keys and mouse show (bottom, top, left, right), or hide them.\n\n"
          .. "Gear: Options, edit your click casts or key bindings, and lock or hide the panel.\n\n"
          .. "- / +: shrink the panel to this header, and back.\n\n"
          .. "To move the panel, drag it from any place that is not a button.",
      target = function(p) return p.side, p.collapse end },
    { title = "That's it",
      text = "Run this tour again from the gear menu, or type /ccc tour.",
      target = function(p) return p, p end },
}

local function Line(parent)
    local t = parent:CreateTexture(nil, "OVERLAY")
    t:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
    return t
end

local function CreateTour()
    local t = CreateFrame("Frame", nil, UIParent, BackdropTemplateMixin and "BackdropTemplate")
    t:SetFrameStrata("FULLSCREEN_DIALOG")
    t:SetSize(BOX_W, 150)
    t:SetClampedToScreen(true)
    t:EnableMouse(true)
    if t.SetBackdrop then
        t:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 16,
            insets = { left = 4, right = 4, top = 4, bottom = 4 },
        })
        t:SetBackdropColor(0.08, 0.06, 0, 0.95)
        t:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3], 1)
    end
    t.title = t:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    t.title:SetPoint("TOPLEFT", 12, -12)
    t.title:SetPoint("RIGHT", -28, 0)
    t.title:SetJustifyH("LEFT")
    t.body = t:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    t.body:SetPoint("TOPLEFT", t.title, "BOTTOMLEFT", 0, -8)
    t.body:SetWidth(BOX_W - 24)
    t.body:SetJustifyH("LEFT")
    t.count = t:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    t.count:SetPoint("BOTTOMLEFT", 12, 14)
    t.close = CreateFrame("Button", nil, t, "UIPanelCloseButton")
    t.close:SetPoint("TOPRIGHT", 2, 2)
    t.close:SetScript("OnClick", function() ns:EndTour() end)
    t.next = CreateFrame("Button", nil, t, "UIPanelButtonTemplate")
    t.next:SetSize(70, 22)
    t.next:SetPoint("BOTTOMRIGHT", -10, 10)
    t.next:SetScript("OnClick", function() ns:TourStep(1) end)
    t.back = CreateFrame("Button", nil, t, "UIPanelButtonTemplate")
    t.back:SetSize(70, 22)
    t.back:SetPoint("RIGHT", t.next, "LEFT", -6, 0)
    t.back:SetText("Back")
    t.back:SetScript("OnClick", function() ns:TourStep(-1) end)

    -- The arrow between the note box and the panel.
    t.arrow = t:CreateTexture(nil, "OVERLAY")
    t.arrow:SetSize(32, 32)
    t.arrow:SetTexture(ARROW)

    -- Gold outline around the part this step is about.
    local o = CreateFrame("Frame", nil, UIParent)
    o:SetFrameStrata("FULLSCREEN_DIALOG")
    o.top, o.bottom, o.left, o.right = Line(o), Line(o), Line(o), Line(o)
    o.top:SetPoint("TOPLEFT"); o.top:SetPoint("TOPRIGHT"); o.top:SetHeight(2)
    o.bottom:SetPoint("BOTTOMLEFT"); o.bottom:SetPoint("BOTTOMRIGHT"); o.bottom:SetHeight(2)
    o.left:SetPoint("TOPLEFT"); o.left:SetPoint("BOTTOMLEFT"); o.left:SetWidth(2)
    o.right:SetPoint("TOPRIGHT"); o.right:SetPoint("BOTTOMRIGHT"); o.right:SetWidth(2)
    t.outline = o

    t:Hide()
    o:Hide()
    return t
end

-- Put the note box beside the panel (right side, or left if there is no room), level with the target.
local function Place(t, p, first, last)
    local o = t.outline
    o:ClearAllPoints()
    o:SetPoint("TOPLEFT", first, "TOPLEFT", -3, 3)
    o:SetPoint("BOTTOMRIGHT", last, "BOTTOMRIGHT", 3, -3)
    o:Show()

    local ps, ts = p:GetEffectiveScale(), t:GetEffectiveScale()
    local top, bottom = first:GetTop(), last:GetBottom()
    local fs, ls = first:GetEffectiveScale(), last:GetEffectiveScale()
    local pTop, pBottom = p:GetTop(), p:GetBottom()
    local dy = 0
    if top and bottom and pTop and pBottom then
        dy = ((top * fs + bottom * ls) / 2 - (pTop + pBottom) / 2 * ps) / ts
    end
    local right = p:GetRight()
    local onRight = true
    if right and UIParent:GetRight() then
        onRight = right * ps + (BOX_W + 50) * ts <= UIParent:GetRight() * UIParent:GetEffectiveScale()
    end
    t:ClearAllPoints()
    t.arrow:ClearAllPoints()
    if onRight then
        t:SetPoint("LEFT", p, "RIGHT", 40, dy)
        t.arrow:SetPoint("RIGHT", t, "LEFT", -4, 0)
        t.arrow:SetTexCoord(1, 0, 0, 1) -- point left, at the panel
    else
        t:SetPoint("RIGHT", p, "LEFT", -40, dy)
        t.arrow:SetPoint("LEFT", t, "RIGHT", 4, 0)
        t.arrow:SetTexCoord(0, 1, 0, 1)
    end
end

local function Steps(p)
    local list = {}
    for _, step in ipairs(ns.TOUR_STEPS) do
        local first, last = step.target(p)
        if first and last then list[#list + 1] = step end
    end
    return list
end

local function Show(self)
    local t, p = self.tour, self.panel
    local steps = Steps(p)
    t.index = math.max(1, math.min(t.index, #steps))
    local step = steps[t.index]
    t.step = step
    t.title:SetText(step.title)
    t.body:SetText(step.grid and p.grid:IsVisible() and step.grid or step.text)
    t.count:SetText(t.index .. " / " .. #steps)
    t.back:SetEnabled(t.index > 1)
    t.next:SetText(t.index == #steps and "Done" or "Next")
    t.last = #steps
    t:SetHeight(12 + 22 + 8 + (t.body:GetStringHeight() or 60) + 46)
    Place(t, p, step.target(p))
    t:Show()
end

function ns:StartTour()
    if not self.panel then return end
    if not self.tour then
        self.tour = CreateTour()
        self.panel:HookScript("OnHide", function() ns:EndTour() end)
    end
    self.db.tourSeen = true
    if not self.panel:IsShown() then self:TogglePanel(true) end
    if self.db.collapsed then self:SetCollapsed(false) end
    if self.db.tab ~= "clicks" then self:SelectTab("clicks") end
    self.panel.offset = 0
    self:UpdatePanel()
    self.tour.index = 1
    Show(self)
end

function ns:TourStep(by)
    local t = self.tour
    if not t or not t:IsShown() then return end
    if by > 0 and t.index >= t.last then return self:EndTour() end
    t.index = t.index + by
    self:UpdatePanel()
    Show(self)
end

function ns:EndTour()
    local t = self.tour
    if not t then return end
    t:Hide()
    t.outline:Hide()
end

-- First install: show the tour once, a moment after login, if the panel is shown for this character.
function ns:MaybeFirstTour()
    if self.db.tourSeen or not self:ShownForMe() then return end
    if C_Timer and C_Timer.After then
        C_Timer.After(2, function() if not ns.db.tourSeen then ns:StartTour() end end)
    end
end
