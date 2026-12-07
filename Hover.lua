-- Click Cast Crib Sheet: hover pop-up. While the mouse is over a unit frame (party, raid, target...),
-- a small mouse picture follows the pointer and shows what each button would cast there.
-- Option: db.hoverPopup (off by default). Clicks pass through the pop-up.
local _, ns = ...

local CHECK = 0.1     -- how often to look at what is under the mouse (seconds)
local OFFSET_X, OFFSET_Y = 28, -20

-- The unit a frame (or one of its parents) stands for, or nil. Only real, non-forbidden unit buttons count.
-- Health and mana bars sit several layers inside a unit frame, so look up to 8 parents.
local MAX_DEPTH = 8
function ns.UnitOfFrame(f)
    for _ = 1, MAX_DEPTH do
        if not f or (f.IsForbidden and f:IsForbidden()) then return nil end
        if f == ns.panel or f == ns.hoverPopup then return nil end
        local unit = f.unit
        if not unit and f.GetAttribute then unit = f:GetAttribute("unit") end
        if type(unit) == "string" and unit ~= "" and f.IsObjectType and f:IsObjectType("Button") then
            if not UnitExists or UnitExists(unit) then return unit end
        end
        f = f.GetParent and f:GetParent()
    end
end

local function FrameUnderMouse()
    if GetMouseFoci then
        local foci = GetMouseFoci()
        return foci and foci[1]
    end
    return GetMouseFocus and GetMouseFocus()
end

local function NoMouse(frame)
    frame:EnableMouse(false)
    for _, child in ipairs({ frame:GetChildren() }) do NoMouse(child) end
end

local function FollowCursor(popup)
    local x, y = GetCursorPosition()
    local s = popup:GetEffectiveScale()
    popup:ClearAllPoints()
    popup:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / s + OFFSET_X, y / s + OFFSET_Y)
end

function ns:CreateHoverPopup()
    if self.hoverPopup then return self.hoverPopup end
    local f = CreateFrame("Frame", "ClickCastCribSheetHover", UIParent, BackdropTemplateMixin and "BackdropTemplate")
    self.hoverPopup = f
    f:SetFrameStrata("TOOLTIP")
    f:SetClampedToScreen(true)
    f:SetSize(108 + 110 + 108 + 16, 28 + 140 + 12)
    if f.SetBackdrop then
        f:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 12,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        f:SetBackdropColor(0, 0, 0, 0.8)
    end
    f.mouse = self:CreateMouse(f)
    f.mouse:SetPoint("TOP", f, "TOP", 0, -30)
    NoMouse(f)
    f:Hide()
    f:SetScript("OnUpdate", FollowCursor) -- only runs while shown

    -- The watcher: looks under the mouse 10 times a second, only while the option is on.
    local w = CreateFrame("Frame")
    local since = 0
    w:SetScript("OnUpdate", function(_, elapsed)
        since = since + elapsed
        if since < CHECK then return end
        since = 0
        ns:CheckHover()
    end)
    self.hoverWatcher = w
    self:ApplyHoverSetting()
    return f
end

function ns:ApplyHoverSetting()
    if not self.hoverWatcher then return end
    self.hoverWatcher:SetShown(self.db.hoverPopup and true or false)
    if not self.db.hoverPopup then self.hoverPopup:Hide() end
end

function ns:SetHoverPopup(on)
    self.db.hoverPopup = on and true or false
    self:ApplyHoverSetting()
    if self.RefreshOptions then self:RefreshOptions() end
end

function ns:SetHoverScale(n)
    n = math.floor(math.max(0.5, math.min(2, n)) * 100 + 0.5) / 100
    self.db.hoverScale = n
    if self.hoverPopup then self.hoverPopup:SetScale(n) end
    if self.RefreshOptions then self:RefreshOptions() end
    return n
end

function ns:SetHoverSkipDefaults(on)
    self.db.hoverSkipDefaults = on and true or false
    if self.RefreshOptions then self:RefreshOptions() end
end

-- Show or hide the pop-up for what is under the mouse now.
-- Does any mouse button cast something real (not just Target / Open Menu) with the held keys?
function ns:HoverHasUseful(held)
    for _, b in ipairs(self.bindings or {}) do
        if self.casting then
            if self:IsCastingRow(b) then return true end
        elseif b.modKey == ns.ModKey(held) and b.info.type ~= ns.TYPE.Interaction and not b.unknown then
            return true
        end
    end
    return false
end

function ns:CheckHover()
    local popup = self.hoverPopup
    local unit = (#(self.bindings or {}) > 0) and ns.UnitOfFrame(FrameUnderMouse())
    if unit and self.db.hoverSkipDefaults and not self:HoverHasUseful(self.held or {}) then unit = nil end
    if unit then
        popup:SetScale(self.db.hoverScale or 1)
        self:UpdateHover()
        if not popup:IsShown() then
            FollowCursor(popup)
            popup:Show()
        end
    elseif popup:IsShown() then
        popup:Hide()
    end
end

function ns:UpdateHover()
    local popup = self.hoverPopup
    if popup then self:FillClickMouse(popup.mouse, self.held or {}, false) end
end
