local TC = TchatchimieUI

local function makeChevron(parent, expanded)
    local tex = parent:CreateTexture(nil, "ARTWORK")
    tex:SetSize(22, 22)
    tex:SetTexture(expanded and "Interface\\AddOns\\Tchatchimie\\Textures\\ChevronDown.tga" or "Interface\\AddOns\\Tchatchimie\\Textures\\ChevronRight.tga")
    return tex
end

function TC.BuildSidebar(parent, leftWidth, height, threads)
    local scroll = TC.MakeScrollPane(parent, nil, leftWidth - 24, height)
    scroll:ClearAllPoints()
    scroll:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    scroll:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -8, 0)
    local child = scroll.child
    local y = -8
    local rowH = 60
    local widths = leftWidth - 48
    TC.sidebarRows = {}

    local function addHeading(label)
        local h = CreateFrame("Frame", nil, child)
        h:SetSize(widths, 43)
        h:SetPoint("TOPLEFT", child, "TOPLEFT", 0, y)
        local chevron = makeChevron(h, true)
        chevron:SetPoint("LEFT", h, "LEFT", 0, 0)
        local title = TC.MakeText(h, "GameFontNormalLarge", label:upper(), 23, { 0.72, 0.73, 0.76 })
        title:SetPoint("LEFT", chevron, "RIGHT", 6, 0)
        y = y - 45
    end

    local function addRow(item)
        local row = CreateFrame("Button", nil, child)
        row:SetSize(widths, rowH)
        row:SetPoint("TOPLEFT", child, "TOPLEFT", 0, y)
        row:EnableMouse(true)
        row.bg = row:CreateTexture(nil, "BACKGROUND")
        row.bg:SetAllPoints()
        row.bg:SetColorTexture(0.58, 0.35, 0.06, 0)

        local icon = row:CreateTexture(nil, "ARTWORK")
        icon:SetSize(36, 36)
        icon:SetPoint("LEFT", row, "LEFT", 6, 0)
        icon:SetTexture(item.icon)
        row.icon = icon

        local label = TC.MakeText(row, "GameFontHighlight", item.title, 23, TC.colors.text)
        label:SetPoint("LEFT", icon, "RIGHT", 10, 0)
        label:SetJustifyH("LEFT")
        row.label = label

        if item.unread then
            local unread = TC.MakeText(row, "GameFontNormalLarge", tostring(item.unread), 24, item.isWhisper and { 1, 0.42, 0.86 } or TC.colors.goldBright)
            unread:SetPoint("RIGHT", row, "RIGHT", -45, 0)
        end

        local gearButton = CreateFrame("Button", nil, row)
        gearButton:SetSize(36, 40)
        gearButton:SetPoint("RIGHT", row, "RIGHT", -2, 0)
        local gear = gearButton:CreateTexture(nil, "ARTWORK")
        gear:SetSize(33, 33)
        gear:SetPoint("CENTER")
        gear:SetTexture("Interface\\AddOns\\Tchatchimie\\Textures\\Gear.tga")
        gearButton:SetScript("OnClick", function()
            if TC.demoNotice then TC.demoNotice:SetText("Aperçu graphique — options individuelles à venir.") end
        end)
        row.gear = gearButton

        row:SetScript("OnEnter", function(self)
            self.bg:SetColorTexture(0.58, 0.35, 0.06, 0.22)
        end)
        row:SetScript("OnLeave", function(self)
            self.bg:SetColorTexture(0.58, 0.35, 0.06, item.key == TC.activeThread and 0.18 or 0)
        end)
        row:SetScript("OnClick", function()
            TC.activeThread = item.key
            for _, r in ipairs(TC.sidebarRows or {}) do
                r.bg:SetColorTexture(0.58, 0.35, 0.06, r.key == item.key and 0.18 or 0)
            end
            if TC.RefreshConversation then
                TC.RefreshConversation(item)
            elseif TC.SetConversationTitle then
                TC.SetConversationTitle(item.title)
            end
        end)
        row.key = item.key
        row.bg:SetColorTexture(0.58, 0.35, 0.06, item.key == TC.activeThread and 0.18 or 0)
        TC.sidebarRows = TC.sidebarRows or {}
        table.insert(TC.sidebarRows, row)
        y = y - rowH
    end

    local previousGroup
    local groupCount = 0
    for _, item in ipairs(threads or {}) do
        if item.group ~= previousGroup then
            if groupCount > 0 then
                local divider = TC.MakeLine(child, { 0.35, 0.35, 0.38 }, 1)
                divider:SetPoint("TOPLEFT", child, "TOPLEFT", 0, y - 3)
                divider:SetWidth(widths)
                y = y - 15
            end
            addHeading(item.group or "Autres")
            previousGroup = item.group
            groupCount = groupCount + 1
        end
        addRow(item)
    end

    TC.SetScrollContent(scroll, -y + 6)
    return scroll
end
