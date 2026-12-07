-- Click Cast Crib Sheet: the round C³S button on the minimap edge.
-- Left-click: show or hide the panel. Right-click: options. Drag: move it round the minimap.
local _, ns = ...

ns.MINIMAP_ICON = "Interface\\AddOns\\ClickCastCribSheet\\media\\minimap"

-- Place the button on the minimap edge at db.minimap.angle (degrees, 0 = right, 90 = top).
function ns:PlaceMinimapButton()
    local b = self.minimapButton
    if not b then return end
    local a = math.rad(self.db.minimap.angle or 225)
    local r = (Minimap:GetWidth() / 2) + 5
    b:ClearAllPoints()
    b:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end

local function AngleFromCursor()
    local mx, my = Minimap:GetCenter()
    local scale = Minimap:GetEffectiveScale()
    local cx, cy = GetCursorPosition()
    return math.deg(math.atan2(cy / scale - my, cx / scale - mx)) % 360
end

function ns:CreateMinimapButton()
    if self.minimapButton or not Minimap then return self.minimapButton end
    local b = CreateFrame("Button", "ClickCastCribSheetMinimapButton", Minimap)
    self.minimapButton = b
    b:SetSize(31, 31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetTexture(ns.MINIMAP_ICON)
    b.icon:SetSize(21, 21)
    b.icon:SetPoint("TOPLEFT", 6, -5)

    b.border = b:CreateTexture(nil, "OVERLAY")
    b.border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    b.border:SetSize(53, 53)
    b.border:SetPoint("TOPLEFT")

    b:SetScript("OnClick", function(_, button)
        if button == "RightButton" then ns:OpenOptions() else ns:TogglePanel() end
    end)
    b:SetScript("OnDragStart", function(f)
        f:SetScript("OnUpdate", function()
            ns.db.minimap.angle = AngleFromCursor()
            ns:PlaceMinimapButton()
        end)
    end)
    b:SetScript("OnDragStop", function(f) f:SetScript("OnUpdate", nil) end)
    b:SetScript("OnEnter", function(f)
        GameTooltip:SetOwner(f, "ANCHOR_LEFT")
        GameTooltip:AddLine("Click Cast Crib Sheet", 0.4, 0.8, 1)
        GameTooltip:AddLine("Left-click: show or hide the panel", 1, 1, 1)
        GameTooltip:AddLine("Right-click: options", 1, 1, 1)
        GameTooltip:AddLine("Drag: move this button", 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)

    self:PlaceMinimapButton()
    self:UpdateMinimapButton()
    return b
end

function ns:UpdateMinimapButton()
    if self.minimapButton then self.minimapButton:SetShown(not self.db.minimap.hide) end
end

function ns:SetMinimapButtonShown(show)
    self.db.minimap.hide = not show
    self:UpdateMinimapButton()
    if self.RefreshOptions then self:RefreshOptions() end
end
