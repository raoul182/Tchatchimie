local TC = TchatchimieUI
local TAB_HEIGHT = 78

function TC.BuildBottomBar(parent, leftWidth, width)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetHeight(88)
    bar:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 0, 5)
    bar:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 5)

    local buttons = {}
    local iconButtonWidth = 72
    local reserve = iconButtonWidth * 2
    local activeWidth = leftWidth
    local otherWidth = math.max(112, (width - activeWidth - reserve) / 4)
    local x = 0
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
    table.sort(remaining, function(a, b) return (a.unread or 0) > (b.unread or 0) end)
    TC.activeTabColor = active.color

    local function makeTab(tab, selected, tabWidth)
        local b = CreateFrame("Button", nil, bar)
        b:SetSize(tabWidth, TAB_HEIGHT)
        b:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", x, 0)
        local color = tab.color
        if selected then
            local curveFill = b:CreateTexture(nil, "ARTWORK")
            curveFill:SetSize(TAB_HEIGHT, TAB_HEIGHT)
            curveFill:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
            curveFill:SetTexture("Interface\\AddOns\\Tchatchimie\\Textures\\ActiveCurveFill.tga")
            curveFill:SetVertexColor(color[1] * 0.22, color[2] * 0.22, color[3] * 0.22, 1)

            local strip = b:CreateTexture(nil, "ARTWORK")
            strip:SetPoint("TOPLEFT", b, "TOPLEFT", TAB_HEIGHT, 0)
            strip:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
            strip:SetTexture("Interface\\AddOns\\Tchatchimie\\Textures\\ActiveTabStrip.tga")
            strip:SetVertexColor(color[1] * 0.22, color[2] * 0.22, color[3] * 0.22, 1)

            local curveTrim = b:CreateTexture(nil, "OVERLAY")
            curveTrim:SetSize(TAB_HEIGHT, TAB_HEIGHT)
            curveTrim:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
            curveTrim:SetTexture("Interface\\AddOns\\Tchatchimie\\Textures\\ActiveCurveTrim.tga")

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
            local label = TC.MakeText(b, "GameFontNormalLarge", tab.title, 25, color)
            label:SetPoint("LEFT", b, "LEFT", TAB_HEIGHT + 22, 0)
            label:SetPoint("RIGHT", b, "RIGHT", -10, 0)
            label:SetJustifyH("CENTER")
            label:SetWordWrap(false)
        else
            local count = TC.MakeText(b, "GameFontNormalLarge", tostring(tab.unread or 0), 46, color)
            count:SetPoint("CENTER", b, "CENTER", 0, 2)
        end

        b:SetScript("OnClick", function()
            if TC.activeTab ~= tab.key then
                TC.activeTab = tab.key
                TC.RebuildFrame()
            end
        end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(tab.title, color[1], color[2], color[3])
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        buttons[tab.key] = b
        x = x + tabWidth
    end

    makeTab(active, true, activeWidth)
    for _, tab in ipairs(remaining) do makeTab(tab, false, otherWidth) end

    local function commandButton(texturePath, tooltip, onClick)
        local button = CreateFrame("Button", nil, bar)
        button:SetSize(iconButtonWidth, TAB_HEIGHT)
        button:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", x, 0)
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
            GameTooltip:SetText(tooltip, 0.88, 0.88, 0.90)
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", function() GameTooltip:Hide() end)
        x = x + iconButtonWidth
        return button
    end

    commandButton("Interface\\AddOns\\Tchatchimie\\Textures\\Gear.tga", "Gestion des onglets (aperçu)", function()
        if TC.demoNotice then TC.demoNotice:SetText("Aperçu graphique — gestion des onglets à venir.") end
    end)
    commandButton("Interface\\AddOns\\Tchatchimie\\Textures\\Lock.tga", "Verrouillage (aperçu)", function()
        TC.locked = not TC.locked
        if TC.demoNotice then TC.demoNotice:SetText("Aperçu graphique — déplacement et verrouillage à venir.") end
    end)

    TC.bottomBar = bar
    TC.tabHeight = TAB_HEIGHT
    TC.medallionSize = TAB_HEIGHT
    TC.tabButtons = buttons
    TC.BuildTabs = function()
        if TC.RebuildFrame then TC.RebuildFrame() end
    end
    return bar
end
