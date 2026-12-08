-- Click Cast Crib Sheet: options page (Esc > Options > AddOns, or /ccc options).
local _, ns = ...

local panel, category
local refreshers = {}

local SIDE_LABEL = { BOTTOM = "Bottom", TOP = "Top", LEFT = "Left", RIGHT = "Right", NONE = "Hidden", ONLY = "Only" }
local CHAR_ROW_H = 24
local MAX_CHAR_ROWS = 6

local function Tooltip(frame, tip)
    if not tip then return end
    frame:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(tip, 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function CheckLabel(cb)
    local text = cb.Text or cb.text
    if not text then
        text = cb:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        text:SetPoint("LEFT", cb, "RIGHT", 2, 0)
    end
    return text
end

local function NewCheck(parent, label, tip)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(26, 26)
    CheckLabel(cb):SetText(label)
    Tooltip(cb, tip)
    return cb
end

-- A section title with a divider line running to the right.
local function Header(text, y)
    local fs = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    fs:SetPoint("TOPLEFT", 20, y)
    fs:SetText(text)
    local line = panel:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(1, 0.82, 0, 0.35)
    line:SetHeight(1)
    line:SetPoint("LEFT", fs, "RIGHT", 8, 0)
    line:SetPoint("RIGHT", panel, "RIGHT", -20, 0)
    return fs
end

-- "Label: [-] 100% [+]" in 5% steps.
local function SizeControl(x, y, label, get, set)
    local fs = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetText(label)
    local minus = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    minus:SetSize(26, 22)
    minus:SetPoint("LEFT", fs, "RIGHT", 10, 0)
    minus:SetText("-")
    local text = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    text:SetPoint("LEFT", minus, "RIGHT", 8, 0)
    text:SetWidth(44)
    local plus = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    plus:SetSize(26, 22)
    plus:SetPoint("LEFT", text, "RIGHT", 8, 0)
    plus:SetText("+")
    minus:SetScript("OnClick", function() set(get() - 0.05) end)
    plus:SetScript("OnClick", function() set(get() + 0.05) end)
    refreshers[#refreshers + 1] = function() text:SetText(math.floor(get() * 100 + 0.5) .. "%") end
    return minus, plus, text
end

-- A row of checkboxes that work as one choice: Bottom, Top, Left, Right, Hidden.
local function SideChoice(y, label, get, set)
    local fs = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    fs:SetPoint("TOPLEFT", 24, y)
    fs:SetText(label)
    local buttons, prev = {}, nil
    for _, side in ipairs(ns.FOOTER_SIDES) do
        local cb = NewCheck(panel, SIDE_LABEL[side])
        if prev then cb:SetPoint("LEFT", prev, "RIGHT", 64, 0) else cb:SetPoint("TOPLEFT", 20, y - 18) end
        cb:SetScript("OnClick", function() set(side) end)
        buttons[side] = cb
        prev = cb
    end
    refreshers[#refreshers + 1] = function()
        for side, cb in pairs(buttons) do cb:SetChecked(get() == side) end
    end
    return buttons
end

local function ClassColored(key, class)
    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c and c.colorStr then return "|c" .. c.colorStr .. key .. "|r" end
    return key
end

-- Known characters, sorted by name. The current one first.
function ns:KnownCharacters()
    local keys = {}
    for k in pairs(self.db.chars) do
        if k ~= self.charKey then keys[#keys + 1] = k end
    end
    table.sort(keys)
    table.insert(keys, 1, self.charKey)
    return keys
end

function ns:SetFooterSide(side)
    if not SIDE_LABEL[side] then return end
    self.db.footerSide = side
    self:UpdatePanel()
    self:RefreshOptions()
end

function ns:SetKeyboardSide(side)
    if not SIDE_LABEL[side] then return end
    self.db.keyboardSide = side
    self:UpdatePanel()
    self:RefreshOptions()
end

function ns:SetHideVisibleBars(on)
    self.db.hideVisibleBars = on and true or false
    self:RefreshKeybinds()
    self:RefreshOptions()
end

-- Turn the panel on or off for any known character. The current one changes right away.
function ns:SetCharShown(key, show)
    local c = self.db.chars[key]
    if not c then return end
    c.shown = show and true or false
    if key == self.charKey and self.panel then self.panel:SetShown(c.shown) end
    self:RefreshOptions()
end

function ns:ForgetCharacter(key)
    if key == self.charKey then return end
    self.db.chars[key] = nil
    self:RefreshOptions()
end

function ns:RefreshOptions()
    if not panel then return end
    for _, fn in ipairs(refreshers) do fn() end
end

function ns:BuildOptions()
    if panel then return end
    panel = CreateFrame("Frame", "ClickCastCribSheetOptions")
    panel.name = "Click Cast Crib Sheet"

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Click Cast Crib Sheet  |cff808080v" .. ns.version .. "|r")

    -- Panel
    Header("Panel", -52)
    local lock = NewCheck(panel, "Lock the panel", "When locked, you cannot drag the panel.")
    lock:SetPoint("TOPLEFT", 20, -72)
    lock:SetScript("OnClick", function(self) ns.db.locked = self:GetChecked() and true or false end)
    refreshers[#refreshers + 1] = function() lock:SetChecked(ns.db.locked) end

    local mm = NewCheck(panel, "Show the minimap button",
        "The round C3S button on the edge of the minimap. Left-click shows or hides the panel.")
    mm:SetPoint("TOPLEFT", 220, -72)
    mm:SetScript("OnClick", function(self) ns:SetMinimapButtonShown(self:GetChecked()) end)
    refreshers[#refreshers + 1] = function() mm:SetChecked(not ns.db.minimap.hide) end
    panel.minimapCheck = mm

    -- Window size: - and + buttons, 5% steps.
    panel.sizeMinus, panel.sizePlus, panel.sizeText = SizeControl(24, -108, "Window size:",
        function() return ns.db.scale end, function(n) ns:SetScale(n) end)

    -- Left-handed mouse picture: mirrored; "Swap buttons" for players who swapped them in Windows.
    local lefty = NewCheck(panel, "Left-handed mode",
        "Mirror the mouse picture: the thumb buttons go on the right side.")
    lefty:SetPoint("TOPLEFT", 220, -98)
    lefty:SetScript("OnClick", function(self) ns:SetLeftHanded(self:GetChecked()) end)
    refreshers[#refreshers + 1] = function() lefty:SetChecked(ns.db.leftHanded) end
    panel.leftyCheck = lefty

    local swap = NewCheck(panel, "Swap buttons",
        "Turn on if you swapped the mouse buttons in Windows or macOS: the game's Left click is then under your index finger, on the right.")
    swap:SetPoint("TOPLEFT", 244, -122)
    swap:SetScript("OnClick", function(self) ns:SetSwapButtons(self:GetChecked()) end)
    refreshers[#refreshers + 1] = function()
        swap:SetChecked(ns.db.swapButtons)
        swap:SetEnabled(ns.db.leftHanded)
        CheckLabel(swap):SetAlpha(ns.db.leftHanded and 1 or 0.4)
    end
    panel.swapCheck = swap

    -- Click Cast Crib Sheet tab
    Header("Click Cast Crib Sheet", -156)
    local grid = NewCheck(panel, "Show click casts as a grid",
        "Rows: mouse buttons. Columns: no key, Shift, Ctrl, Alt. Casts with two or more keys stay in a list under the grid.")
    grid:SetPoint("TOPLEFT", 20, -174)
    grid:SetScript("OnClick", function(self) ns:SetClickLayout(self:GetChecked() and "grid" or "list") end)
    refreshers[#refreshers + 1] = function() grid:SetChecked(ns.db.clickLayout == "grid") end
    panel.gridCheck = grid
    panel.sideButtons = SideChoice(-202, "Put the keys and mouse at the (Hidden = list only, Only = no list):",
        function() return ns.db.footerSide end, function(side) ns:SetFooterSide(side) end)

    local hover = NewCheck(panel, "Show a tooltip over unit frames",
        "Point at a party, raid or target frame: a tooltip next to the pointer shows what each mouse button casts there.")
    hover:SetPoint("TOPLEFT", 20, -248)
    hover:SetScript("OnClick", function(self) ns:SetHoverPopup(self:GetChecked()) end)
    refreshers[#refreshers + 1] = function() hover:SetChecked(ns.db.hoverPopup) end
    panel.hoverCheck = hover

    local skip = NewCheck(panel, "Only when a button casts something",
        "Hide the tooltip when the keys you hold only give Target and Open Menu. Hold a modifier to see your casts.")
    skip:SetPoint("TOPLEFT", 44, -274)
    skip:SetScript("OnClick", function(self) ns:SetHoverSkipDefaults(self:GetChecked()) end)
    refreshers[#refreshers + 1] = function()
        skip:SetChecked(ns.db.hoverSkipDefaults)
        skip:SetEnabled(ns.db.hoverPopup)
        CheckLabel(skip):SetAlpha(ns.db.hoverPopup and 1 or 0.4)
    end
    panel.hoverSkipCheck = skip

    local textOnly = NewCheck(panel, "Button names only (no mouse picture)",
        "A smaller tooltip: one line per mouse button, such as \"Left: Flash Heal\".")
    textOnly:SetPoint("TOPLEFT", 44, -300)
    textOnly:SetScript("OnClick", function(self) ns:SetHoverTextOnly(self:GetChecked()) end)
    refreshers[#refreshers + 1] = function()
        textOnly:SetChecked(ns.db.hoverTextOnly)
        textOnly:SetEnabled(ns.db.hoverPopup)
        CheckLabel(textOnly):SetAlpha(ns.db.hoverPopup and 1 or 0.4)
    end
    panel.hoverTextOnlyCheck = textOnly

    panel.hoverMinus, panel.hoverPlus, panel.hoverSizeText = SizeControl(330, -252, "Tooltip size:",
        function() return ns.db.hoverScale end, function(n) ns:SetHoverScale(n) end)

    -- Keybinding Crib Sheet tab
    Header("Keybinding Crib Sheet", -344)
    local hideBars = NewCheck(panel, "Hide keys shown on visible action bars",
        "Only list keys you cannot see on screen: keys on hidden bars, and keys bound straight to a spell or macro.")
    hideBars:SetPoint("TOPLEFT", 20, -364)
    hideBars:SetScript("OnClick", function(self) ns:SetHideVisibleBars(self:GetChecked()) end)
    refreshers[#refreshers + 1] = function() hideBars:SetChecked(ns.db.hideVisibleBars) end
    panel.hideBarsCheck = hideBars
    panel.keyboardButtons = SideChoice(-396, "Put the keyboard at the (Hidden = list only, Only = no list):",
        function() return ns.db.keyboardSide end, function(side) ns:SetKeyboardSide(side) end)

    -- Characters
    Header("Show the panel for these characters", -456)
    local newChars = NewCheck(panel, "Show for new characters",
        "Characters that log in for the first time start with the panel shown.")
    newChars:SetPoint("TOPLEFT", 20, -476)
    newChars:SetScript("OnClick", function(self) ns.db.newCharShown = self:GetChecked() and true or false end)
    refreshers[#refreshers + 1] = function() newChars:SetChecked(ns.db.newCharShown) end

    local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 20, -508)
    scroll:SetSize(380, CHAR_ROW_H * MAX_CHAR_ROWS)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(380, 1)
    scroll:SetScrollChild(child)
    panel.charRows = {}

    local function CharRow(i)
        local row = panel.charRows[i]
        if row then return row end
        row = NewCheck(child, "")
        row:SetPoint("TOPLEFT", 0, -((i - 1) * CHAR_ROW_H))
        row:SetScript("OnClick", function(self) ns:SetCharShown(self.key, self:GetChecked()) end)
        row.forget = CreateFrame("Button", nil, child, "UIPanelButtonTemplate")
        row.forget:SetSize(70, 20)
        row.forget:SetPoint("TOPLEFT", 290, -((i - 1) * CHAR_ROW_H) - 3)
        row.forget:SetText("Forget")
        row.forget:SetScript("OnClick", function() ns:ForgetCharacter(row.key) end)
        Tooltip(row.forget, "Take this character off the list. It comes back the next time it logs in.")
        panel.charRows[i] = row
        return row
    end

    refreshers[#refreshers + 1] = function()
        local keys = ns:KnownCharacters()
        for i, key in ipairs(keys) do
            local row = CharRow(i)
            local c = ns.db.chars[key]
            row.key = key
            row:SetChecked(c.shown)
            local text = ClassColored(key, c.class)
            if key == ns.charKey then text = text .. "  |cff808080(you)|r" end
            CheckLabel(row):SetText(text)
            row:Show()
            row.forget:SetShown(key ~= ns.charKey)
        end
        for i = #keys + 1, #panel.charRows do
            panel.charRows[i]:Hide()
            panel.charRows[i].forget:Hide()
        end
        child:SetHeight(math.max(1, #keys * CHAR_ROW_H))
    end

    panel:SetScript("OnShow", function() ns:RefreshOptions() end)

    if Settings and Settings.RegisterCanvasLayoutCategory then
        category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
        Settings.RegisterAddOnCategory(category)
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
    end
    ns.optionsPanel = panel
end

function ns:OpenOptions()
    if InCombatLockdown() then return self:Print("Options open after combat.") end
    self:CloseEditWindows()
    if category and Settings and Settings.OpenToCategory then
        Settings.OpenToCategory(category.GetID and category:GetID() or category.ID)
        self:BeginEditSession("options") -- closing it goes back to the game, not the Escape menu
    elseif InterfaceOptionsFrame_OpenToCategory then
        InterfaceOptionsFrame_OpenToCategory(panel)
        InterfaceOptionsFrame_OpenToCategory(panel) -- old bug: first call can miss
    end
end
