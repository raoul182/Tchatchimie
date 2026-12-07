local TC = TchatchimieUI

function TC.BuildBottomBar(parent)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 0, 10)
    bar:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 10)

    local buttons = {}
    local active
    local remaining = {}
    for _, tab in ipairs(TC.tabs) do
        if tab.key == TC.activeTab then
            active = tab
        else
            table.insert(remaining, tab)
        end
    end
    active = active or TC.tabs[1]
    TC.activeTabColor = active.color
    local pressed
    local scrollStartKey
    local visibleOrder = {}
    local overflowPrevious, overflowNext
    local overflowed = false
    local function release(button)
        if pressed ~= button then return end
        button:SetScript("OnUpdate", nil)
        C_Timer.After(0, function()
            if pressed ~= button then return end
            pressed = nil
            if bar:IsVisible() then bar:PositionInactiveTabs() end
        end)
    end

    local function makeTab(tab, selected)
        local b = CreateFrame("Button", nil, bar)
        b:SetClipsChildren(true)
        local color = tab.color
        if selected then
            local curveFill = b:CreateTexture(nil, "ARTWORK")
            curveFill:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
            curveFill:SetTexture("Interface\\AddOns\\Tchatchimie\\Textures\\ActiveCurveFill.tga")
            curveFill:SetVertexColor(color[1] * 0.34, color[2] * 0.34, color[3] * 0.34, 1)

            local strip = b:CreateTexture(nil, "ARTWORK")
            strip:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
            strip:SetTexture("Interface\\AddOns\\Tchatchimie\\Textures\\ActiveTabStrip.tga")
            strip:SetVertexColor(color[1] * 0.32, color[2] * 0.32, color[3] * 0.32, 1)

            b.curveFill, b.strip = curveFill, strip
            local rightEdge = b:CreateTexture(nil, "OVERLAY")
            rightEdge:SetWidth(1)
            rightEdge:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
            rightEdge:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
            rightEdge:SetColorTexture(color[1] * 0.72, color[2] * 0.66, color[3] * 0.63, 1)
        else
            TC.ApplyBackdrop(b, "Interface\\Buttons\\WHITE8X8", "Interface\\Tooltips\\UI-Tooltip-Border", 12)
            TC.SetPanelColor(b, color[1] * 0.13, color[2] * 0.12, color[3] * 0.14, 1)
            TC.SetPanelBorderColor(b, color[1] * 0.96, color[2] * 0.88, color[3] * 0.84, 1)
        end

        if not selected then
            local accent = b:CreateTexture(nil, "ARTWORK")
            accent:SetHeight(7)
            accent:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 2, 2)
            accent:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
            accent:SetColorTexture(color[1], color[2], color[3], 1)
        end

        if selected then
            local label = TC.MakeText(b, "GameFontNormalLarge", TC.GetTabTitle(tab), 25, color)
            label:SetPoint("RIGHT", b, "RIGHT", -10, 0)
            label:SetJustifyH("CENTER")
            label:SetWordWrap(true)
            label:SetMaxLines(2)
            b.caption = label
            local count = TC.MakeText(b, "GameFontNormalLarge", "", 14, color)
            count:SetPoint("RIGHT", b, "RIGHT", -5, 0)
            b.unread = count
        else
            local count = TC.MakeText(b, "GameFontNormalLarge", "", 46, color)
            count:SetPoint("LEFT", b, "LEFT", 3, 2)
            count:SetPoint("RIGHT", b, "RIGHT", -3, 2)
            count:SetJustifyH("CENTER")
            count:SetWordWrap(false)
            count:SetMaxLines(1)
            b.caption = count
        end

        b:SetScript("OnClick", function()
            if TC.activeTab ~= tab.key then
                TC.activeTab = tab.key
                TC.activeThread = nil
                TC.RebuildFrame()
            else
                TC.SelectThread(nil)
            end
        end)
        b:SetScript("OnMouseDown", function(self, button)
            if button ~= "LeftButton" then return end
            pressed = self
            self:SetScript("OnUpdate", function()
                if not IsMouseButtonDown("LeftButton") then release(self) end
            end)
        end)
        b:SetScript("OnMouseUp", function(self, button)
            if button == "LeftButton" then release(self) end
        end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(TC.GetTabTitle(tab), color[1], color[2], color[3])
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        buttons[tab.key] = b
    end

    makeTab(active, true)
    for _, tab in ipairs(remaining) do makeTab(tab, false) end

    local function commandButton(texturePath, tooltip, onClick)
        local button = CreateFrame("Button", nil, bar)
        TC.ApplyBackdrop(button, "Interface\\Buttons\\WHITE8X8", "Interface\\Tooltips\\UI-Tooltip-Border", 12)
        TC.SetPanelColor(button, 0.035, 0.04, 0.05, 1)
        TC.SetPanelBorderColor(button, 0.38, 0.40, 0.43, 1)
        local icon = button:CreateTexture(nil, "ARTWORK")
        icon:SetSize(48, 48)
        icon:SetPoint("CENTER")
        icon:SetTexture(texturePath)
        button.icon = icon
        button:SetScript("OnClick", onClick)
        button:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(type(tooltip) == "function" and tooltip() or tooltip, 0.88, 0.88, 0.90)
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", function() GameTooltip:Hide() end)
        return button
    end

    local gear = commandButton("Interface\\AddOns\\Tchatchimie\\Textures\\Gear.tga", "Configuration", function()
        TC.ToggleConfiguration(parent)
    end)
    local lock = commandButton("Interface\\AddOns\\Tchatchimie\\Textures\\Lock.tga", function()
        return TC.locked and "Déverrouiller la fenêtre" or "Verrouiller la fenêtre"
    end, function()
        TC.locked = not TC.locked
        parent:ApplyLock()
        GameTooltip:Hide()
    end)

    local function navigationButton(label, delta)
        local button = CreateFrame("Button", nil, bar)
        TC.ApplyBackdrop(button, "Interface\\Buttons\\WHITE8X8", "Interface\\Tooltips\\UI-Tooltip-Border", 8)
        TC.SetPanelColor(button, 0.035, 0.04, 0.05, 1)
        TC.SetPanelBorderColor(button, 0.55, 0.42, 0.22, 1)
        local text = TC.MakeText(button, "GameFontNormalLarge", label, 19, TC.colors.goldBright)
        text:SetPoint("CENTER", button, "CENTER", 0, 0)
        button.label = text
        button:SetScript("OnClick", function()
            bar:ScrollInactiveTabs(delta)
        end)
        button:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(delta < 0 and "Onglet précédent" or "Onglet suivant")
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
        return button
    end
    overflowPrevious = navigationButton("‹", -1)
    overflowNext = navigationButton("›", 1)
    bar.previousButton, bar.nextButton = overflowPrevious, overflowNext

    function bar:UpdateLock()
        lock.icon:SetTexture(TC.locked and "Interface\\AddOns\\Tchatchimie\\Textures\\Lock.tga"
            or "Interface\\Buttons\\LockButton-Unlocked-Up")
        if TC.locked then
            lock.icon:SetTexCoord(0, 1, 0, 1)
            lock.icon:SetVertexColor(1, 1, 1, 1)
        else
            lock.icon:SetTexCoord(0.1875, 0.78125, 0.21875, 0.78125)
            lock.icon:SetVertexColor(1, 0.79, 0.42, 1)
        end
    end

    function bar:ApplyFonts()
        local caption = buttons[active.key].caption
        local size = TC.AppearanceValue("tab")
        TC.SetFontSize(caption, size)
        if self.tabHeight then caption:SetMaxLines(size * 2 + 5 <= self.tabHeight and 2 or 1) end
        self:RefreshUnread()
    end

    function bar:RefreshUnread(view)
        for _, tab in ipairs(TC.tabs) do
            if not view or view.key == tab.key then
                local button = buttons[tab.key]
                local total = TC.GetTabUnread(TC.views[tab.key])
                if button.unread then
                    TC.SetFontSize(button.unread, math.min(18, TC.AppearanceValue("counter")))
                    button.unread:SetText(total > 0 and tostring(total) or "")
                    local padding = total > 0 and button.unread:GetUnboundedStringWidth() + 8 or 10
                    button.caption:SetPoint("RIGHT", button, "RIGHT", -padding, 0)
                elseif self.tabHeight then
                    TC.FitSingleLine(button.caption, tostring(total), button:GetWidth() - 6,
                        math.min(TC.AppearanceValue("counter"), self.tabHeight - 8))
                end
            end
        end
        self:PositionInactiveTabs()
    end

    function bar:PositionInactiveTabs(force)
        if not self.inactiveWidth or (pressed and not force) then return end
        local order = pressed and remaining or TC.RankTabs(active.key)
        remaining = order
        local first = 1
        if #order > (self.visibleCount or 0) then
            for index, tab in ipairs(order) do if tab.key == scrollStartKey then first = index; break end end
        end
        if #order > 0 then scrollStartKey = order[first].key end
        visibleOrder = {}
        self.visibleTabKeys = {}
        for _, button in pairs(buttons) do if button ~= buttons[active.key] then button:Hide() end end
        local visibleCount = math.min(self.visibleCount or 0, #order)
        for slot = 1, visibleCount do
            local index = ((first + slot - 2) % #order) + 1
            local tab = order[index]
            local button = buttons[tab.key]
            visibleOrder[slot] = tab
            self.visibleTabKeys[slot] = tab.key
            if button then
                button:ClearAllPoints()
                button:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", self.inactiveStart + (slot - 1) * self.inactiveWidth, 0)
                button:SetSize(self.inactiveWidth, self.tabHeight)
                button:Show()
                TC.FitSingleLine(button.caption, tostring(TC.GetTabUnread(TC.views[tab.key]) or 0),
                    button:GetWidth() - 6, math.min(TC.AppearanceValue("counter"), self.tabHeight - 8))
            end
        end
        overflowed = #order > visibleCount
        overflowPrevious:SetShown(overflowed)
        overflowNext:SetShown(overflowed)
        if overflowed then
            overflowPrevious:ClearAllPoints()
            overflowPrevious:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", self.inactiveStart + self.inactiveLaneWidth, 0)
            overflowPrevious:SetSize(self.arrowWidth, self.tabHeight)
            overflowNext:ClearAllPoints()
            overflowNext:SetPoint("BOTTOMLEFT", overflowPrevious, "BOTTOMRIGHT", 2, 0)
            overflowNext:SetSize(self.arrowWidth, self.tabHeight)
        end
    end

    function bar:ScrollInactiveTabs(delta)
        local order = TC.RankTabs(active.key)
        if #order == 0 then return end
        local start = 1
        for index, tab in ipairs(order) do if tab.key == scrollStartKey then start = index; break end end
        start = ((start - 1 + delta) % #order) + 1
        scrollStartKey = order[start].key
        self:PositionInactiveTabs(true)
    end

    function bar:Layout(metrics)
        local height, left, command = metrics.tabHeight, metrics.left, metrics.commandWidth
        self.tabHeight = height
        local available = math.max(0, metrics.barWidth - left - 2 * command)
        local minimumTabWidth, arrowWidth = 48, math.max(18, math.min(25, height * 0.68))
        local count = #remaining
        local needsOverflow = count > 0 and available / count < minimumTabWidth
        local lane = math.max(0, available - (needsOverflow and arrowWidth * 2 + 3 or 0))
        local visibleCount
        if count == 0 then
            visibleCount = 0
        elseif needsOverflow then
            visibleCount = math.max(1, math.floor(lane / minimumTabWidth))
            visibleCount = math.min(count, visibleCount)
        else
            visibleCount = count
        end
        local tabWidth = visibleCount > 0 and lane / visibleCount or 0
        self.activeWidth, self.inactiveWidth = left, tabWidth
        self.inactiveStart, self.inactiveLaneWidth = left, lane
        self.visibleCount, self.arrowWidth = visibleCount, arrowWidth
        self:SetHeight(height + 10)
        local x = 0
        local function place(button, width)
            button:ClearAllPoints()
            button:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", x, 0)
            button:SetSize(width, height)
            x = x + width
        end
        local selected = buttons[active.key]
        place(selected, left)
        selected.curveFill:SetSize(height, height)
        selected.strip:SetPoint("TOPLEFT", selected, "TOPLEFT", height, 0)
        selected.caption:SetPoint("LEFT", selected, "LEFT", height + math.min(22, height / 5), 0)
        selected.caption:SetHeight(height - 4)
        selected.caption:SetMaxLines(TC.AppearanceValue("tab") * 2 + 5 <= height and 2 or 1)
        self:PositionInactiveTabs(true)
        x = left + lane + (needsOverflow and arrowWidth * 2 + 3 or 0)
        self:RefreshUnread()
        for _, button in ipairs({ gear, lock }) do
            place(button, command)
            local size = math.min(48, command * 0.7)
            button.icon:SetSize(size, size)
        end
    end

    bar:SetScript("OnHide", function()
        if pressed then pressed:SetScript("OnUpdate", nil) end
        pressed = nil
    end)

    bar:ApplyFonts()
    TC.bottomBar = bar
    TC.tabButtons = buttons
    TC.BuildTabs = function()
        if TC.RebuildFrame then TC.RebuildFrame() end
    end
    return bar
end
