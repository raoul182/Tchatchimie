local TC = TchatchimieUI

local sections = {
    { key = "filters", title = "Onglets et filtres de discussion" },
    { key = "appearance", title = "Apparence" },
    { key = "behavior", title = "Comportement" },
    { key = "history", title = "Historique", notice = "Les réglages d’historique seront ajoutés ultérieurement." },
}

local function buildConfiguration(owner)
    local panel = CreateFrame("Frame", nil, owner, "TooltipBackdropTemplate")
    panel:SetPoint("CENTER", UIParent, "CENTER")
    panel:SetClampedToScreen(true)
    panel:SetFrameStrata("FULLSCREEN_DIALOG")
    panel:EnableMouse(true)
    TC.ApplyBackdrop(panel, "Interface\\Buttons\\WHITE8X8", "Interface\\Tooltips\\UI-Tooltip-Border", 12)
    TC.SetPanelColor(panel, 0.045, 0.051, 0.061, 1)
    TC.SetPanelBorderColor(panel, 0.72, 0.52, 0.22, 1)
    local title = TC.MakeText(panel, "GameFontNormalLarge", "Configuration de Tchatchimie", 17, TC.colors.goldBright)
    title:SetPoint("TOPLEFT", 13, -12)
    local close = TC.MakeButton(panel, "X", 28, 24, function() panel:Hide() end)
    close:SetPoint("TOPRIGHT", -8, -8)

    local page = sections[1]
    local selectedTab = TC.GetTab(TC.configSelectedTabKey) or TC.GetTab(TC.activeTab) or TC.tabs[1]
    TC.configSelectedTabKey = selectedTab.key
    local buttons, rows, expanded = {}, {}, {}
    local scroll = TC.MakeScrollPane(panel, nil, 400, 380)
    scroll:SetPoint("TOPLEFT", 13, -94)
    scroll:SetPoint("BOTTOMRIGHT", -13, 12)
    local child = scroll.child
    local appearance = CreateFrame("Frame", nil, child)
    appearance:SetPoint("TOPLEFT")
    appearance:SetPoint("TOPRIGHT")
    local appearanceHeight = TC.BuildAppearance(appearance)
    appearance:SetHeight(appearanceHeight)
    local behavior = CreateFrame("Frame", nil, child)
    behavior:SetPoint("TOPLEFT")
    behavior:SetPoint("TOPRIGHT")
    local behaviorHeight = TC.BuildBehavior(behavior)
    behavior:SetHeight(behaviorHeight)
    local info = TC.MakeText(child, "GameFontHighlight", "")
    info:SetPoint("TOPLEFT", 0, -4)
    info:SetJustifyH("LEFT")

    local tree, render, nameEdit
    local nameDrafts = {}
    local tabList = TC.MakeScrollPane(child, nil, 400, 94)
    local tabManagementTitle = TC.MakeText(child, "GameFontNormal", "Gestion des onglets", 14, TC.colors.goldBright)
    local filtersTitle = TC.MakeText(child, "GameFontNormal", "Filtres de discussion", 14, TC.colors.goldBright)
    local filtersRule = TC.MakeLine(child, { 0.42, 0.36, 0.27 }, 1)
    local tabRows = {}
    local recoveryRows = {}
    local recoveryHeading = TC.MakeText(child, "GameFontNormal", "Chuchotements en attente", 14, TC.colors.goldBright)
    local createTabButton = TC.MakeButton(child, "Créer", 68, 23)
    local duplicateTabButton = TC.MakeButton(child, "Dupliquer", 78, 23)
    local colorTabButton = TC.MakeButton(child, "Couleur", 70, 23)
    local iconTabButton = TC.MakeButton(child, "Icône", 58, 23)
    local deleteTabButton = TC.MakeButton(child, "Supprimer", 75, 23)
    local restoreTabsButton = TC.MakeButton(child, "Onglets par défaut", 128, 23)
    local function filterTree()
        local native = TC.GetFilterTree()
        if selectedTab.role == "journal" then
            local discussion = native[1].children
            for index = #discussion, 1, -1 do
                local kind = discussion[index].chatType
                if kind == "WHISPER" or kind == "BN_WHISPER" then table.remove(discussion, index) end
            end
        end
        return native
    end
    local picker = TC.MakeButton(child, "", 280, 25, function(self)
        MenuUtil.CreateContextMenu(self, function(_, menu)
            for _, tab in ipairs(TC.tabs) do
                local option = tab
                local color = option.color
                local label = ("|cff%02x%02x%02x%s|r"):format(
                    math.floor(color[1] * 255 + 0.5), math.floor(color[2] * 255 + 0.5),
                    math.floor(color[3] * 255 + 0.5), TC.GetTabTitle(option))
                menu:CreateRadio(label, function() return selectedTab == option end, function()
                    nameEdit:ClearFocus()
                    selectedTab = option
                    tree = filterTree()
                    render()
                end)
            end
        end)
    end)

    nameEdit = CreateFrame("EditBox", nil, child, "InputBoxTemplate")
    nameEdit:SetAutoFocus(false)
    nameEdit:SetMaxLetters(40)
    nameEdit:SetHeight(24)
    local function rename()
        if not TC.SetTabName(selectedTab, nameEdit:GetText()) then
            UIErrorsFrame:AddMessage("Saisis un nom non vide, sans barre verticale ni caractère de contrôle.", 1, 0.35, 0.25, 1)
            return
        end
        nameDrafts[selectedTab.key] = nil
        nameEdit:ClearFocus()
        render()
    end
    local renameButton = TC.MakeButton(child, "Renommer", 87, 24, rename)
    local resetName = TC.MakeButton(child, "Nom par défaut", 110, 24, function()
        TC.SetTabName(selectedTab, nil)
        nameEdit:ClearFocus()
        render()
    end)
    nameEdit:SetScript("OnEnterPressed", rename)
    nameEdit:SetScript("OnTextChanged", function(self, userInput)
        if userInput then nameDrafts[selectedTab.key] = self:GetText() end
    end)
    nameEdit:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
        render()
    end)

    local function getTabRow(index)
        if tabRows[index] then return tabRows[index] end
        local row = CreateFrame("Button", nil, tabList.child)
        row:SetHeight(24)
        row:SetFrameLevel(tabList.child:GetFrameLevel() + 1)
        row.color = row:CreateTexture(nil, "ARTWORK")
        row.color:SetSize(14, 14)
        row.color:SetPoint("LEFT", row, "LEFT", 5, 0)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(18, 18)
        row.icon:SetPoint("LEFT", row.color, "RIGHT", 4, 0)
        row.label = TC.MakeText(row, "GameFontHighlight", "", 12, TC.colors.text)
        row.label:SetPoint("LEFT", row.icon, "RIGHT", 7, 0)
        row.label:SetPoint("RIGHT", row, "RIGHT", -8, 0)
        row.label:SetJustifyH("LEFT")
        row:SetScript("OnClick", function(self)
            selectedTab = self.tab
            TC.configSelectedTabKey = selectedTab.key
            nameEdit:ClearFocus()
            tree = filterTree()
            render()
        end)
        tabRows[index] = row
        return row
    end

    local function renderTabList(width, top)
        tabList:ClearAllPoints()
        tabList:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -top)
        tabList:SetSize(width, 94)
        tabList.viewHeight = 94
        tabList.child:SetWidth(width - 9)
        local rowHeight = 25
        for index, tab in ipairs(TC.tabs) do
            local row = getTabRow(index)
            row.tab = tab
            row:SetPoint("TOPLEFT", tabList.child, "TOPLEFT", 0, -(index - 1) * rowHeight)
            row:SetPoint("TOPRIGHT", tabList.child, "TOPRIGHT", 0, -(index - 1) * rowHeight)
            row.color:SetColorTexture(tab.color[1], tab.color[2], tab.color[3], 1)
            TC.ApplyThreadIcon(row.icon, TC.views[tab.key], {
                key = "__tab_icon__", defaultIcon = TC.GetDefaultTabIcon(tab),
            })
            local roleLabel = tab.role and "  ·  prédéfini" or "  ·  personnalisé"
            row.label:SetText(TC.GetTabTitle(tab) .. roleLabel)
            row.label:SetTextColor(unpack(tab.color))
            TC.FitSingleLine(row.label, TC.GetTabTitle(tab) .. roleLabel,
                math.max(1, tabList.child:GetWidth() - 34), TC.AppearanceValue("sidebar"))
            row.bg = row.bg or row:CreateTexture(nil, "BACKGROUND")
            row.bg:SetAllPoints(row)
            row.bg:SetTexture("Interface\\Buttons\\WHITE8X8")
            row.bg:SetVertexColor(0.65, 0.43, 0.08, selectedTab.key == tab.key and 0.26 or 0)
            row:Show()
        end
        for index = #TC.tabs + 1, #tabRows do tabRows[index]:Hide() end
        TC.SetScrollContent(tabList, #TC.tabs * rowHeight, tabList.slider:GetValue())
    end

    local function getRow(index)
        if rows[index] then return rows[index] end
        local row = CreateFrame("Frame", nil, child)
        row.chevron = TC.MakeButton(row, "", 21, 21, function()
            expanded[row.node.key] = not expanded[row.node.key]
            render()
        end)
        row.chevron:SetPoint("TOPLEFT")
        row.arrow = row.chevron:CreateTexture(nil, "ARTWORK")
        row.arrow:SetPoint("CENTER")
        row.arrow:SetSize(12, 12)
        row.check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
        row.check:SetSize(22, 22)
        row.check:SetPoint("TOPLEFT", 25, 0)
        row.check:SetScript("OnClick", function()
            TC.ToggleFilter(row.node, TC.GetFilterDraft(selectedTab.key))
            TC.RefreshFilterRouting(TC.views[selectedTab.key])
            render()
        end)
        row.partial = row.check:CreateTexture(nil, "OVERLAY")
        row.partial:SetColorTexture(1, 0.78, 0.24, 1)
        row.partial:SetSize(9, 2)
        row.partial:SetPoint("CENTER")
        row.label = TC.MakeText(row, "GameFontHighlight", "")
        row.label:SetPoint("TOPLEFT", 52, -3)
        row.label:SetJustifyH("LEFT")
        row.example = TC.MakeText(row, "GameFontHighlightSmall", "")
        row.example:SetJustifyH("LEFT")
        rows[index] = row
        return row
    end

    function render()
        local width = child:GetWidth()
        local showFilters = page.key == "filters"
        local showAppearance = page.key == "appearance"
        local showBehavior = page.key == "behavior"
        appearance:SetShown(showAppearance)
        behavior:SetShown(showBehavior)
        picker:Hide()
        tabList:SetShown(showFilters)
        createTabButton:SetShown(showFilters)
        duplicateTabButton:SetShown(showFilters)
        colorTabButton:SetShown(showFilters)
        iconTabButton:SetShown(showFilters)
        deleteTabButton:SetShown(showFilters)
        restoreTabsButton:SetShown(showFilters)
        nameEdit:SetShown(showFilters)
        renameButton:SetShown(showFilters)
        resetName:SetShown(showFilters)
        info:SetShown(page.key == "history")
        tabManagementTitle:SetShown(showFilters)
        filtersTitle:SetShown(showFilters)
        filtersRule:SetShown(showFilters)
        recoveryHeading:SetShown(showFilters and TC.recoveryView and #TC.recoveryView.threads > 0)
        for key, button in pairs(buttons) do
            button.label:SetTextColor(1, key == page.key and 0.78 or 0.93, key == page.key and 0.24 or 0.93)
        end
        local rowIndex = 0
        local height = showBehavior and behaviorHeight or appearanceHeight
        if showFilters then
            height = 0
        elseif not showAppearance and not showBehavior then
            local notice = page.notice or "Sélectionne les messages reçus dans cet onglet."
            height = TC.LayoutWrappedText(info, notice, width - 6, 13) + 10
        end
        if showFilters then
            local filters = TC.GetFilterDraft(selectedTab.key)
            tabManagementTitle:ClearAllPoints()
            tabManagementTitle:SetPoint("TOPLEFT", child, "TOPLEFT", 5, -height)
            height = height + 21
            renderTabList(width, height)
            height = height + 99
            local buttonsList = { createTabButton, duplicateTabButton, deleteTabButton,
                colorTabButton, iconTabButton, restoreTabsButton }
            local columns = width >= 440 and 3 or 2
            local buttonWidth = math.floor((width - (columns - 1) * 4) / columns)
            for index, button in ipairs(buttonsList) do
                button:ClearAllPoints()
                local row = math.floor((index - 1) / columns)
                local column = (index - 1) % columns
                button:SetPoint("TOPLEFT", child, "TOPLEFT", column * (buttonWidth + 4), -(height + row * 28))
                button:SetSize(buttonWidth, 24)
                TC.FitSingleLine(button.label, ({ "Créer", "Dupliquer", "Supprimer", "Couleur", "Icône", "Onglets par défaut" })[index], buttonWidth - 10, 12)
            end
            height = height + math.ceil(#buttonsList / columns) * 28 + 3
            nameEdit:ClearAllPoints()
            nameEdit:SetPoint("TOPLEFT", child, "TOPLEFT", 5, -height)
            nameEdit:SetWidth(math.max(40, width - 10))
            nameEdit:SetHeight(24)
            if not nameEdit:HasFocus() then
                nameEdit:SetText(nameDrafts[selectedTab.key] or TC.GetTabTitle(selectedTab))
            end
            height = height + 27
            local editButtonWidth = math.floor((width - 4) / 2)
            renameButton:ClearAllPoints()
            renameButton:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -height)
            renameButton:SetSize(editButtonWidth, 24)
            resetName:ClearAllPoints()
            resetName:SetPoint("TOPLEFT", child, "TOPLEFT", editButtonWidth + 4, -height)
            resetName:SetSize(editButtonWidth, 24)
            TC.FitSingleLine(renameButton.label, "Renommer", editButtonWidth - 10, 12)
            TC.FitSingleLine(resetName.label, "Nom par défaut", editButtonWidth - 10, 12)
            height = height + 33
            filtersTitle:ClearAllPoints()
            filtersTitle:SetPoint("TOPLEFT", child, "TOPLEFT", 5, -height)
            filtersRule:ClearAllPoints()
            filtersRule:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -(height + 21))
            filtersRule:SetPoint("TOPRIGHT", child, "TOPRIGHT", 0, -(height + 21))
            height = height + 28

            local function place(node, depth)
                rowIndex = rowIndex + 1
                local row = getRow(rowIndex)
                local state, total = TC.GetFilterState(node, filters)
                local inset = depth * 15
                row.node = node
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", child, "TOPLEFT", inset, -height)
                local label = node.label
                if total == 0 then label = label .. " (aucun filtre disponible)" end
                local font = TC.AppearanceValue(node.children and "category" or "sidebar")
                local rowHeight = math.max(23, TC.LayoutWrappedText(row.label, label, width - inset - 55, font) + 6)
                row:SetSize(width - inset, rowHeight)
                row.chevron:SetShown(node.children ~= nil)
                local color = node.color
                if color and (not issecretvalue or not (issecretvalue(color) or issecretvalue(color.r)
                    or issecretvalue(color.g) or issecretvalue(color.b)))
                    and type(color.r) == "number" and type(color.g) == "number" and type(color.b) == "number" then
                    row.label:SetTextColor(color.r, color.g, color.b)
                else
                    row.label:SetTextColor(unpack(TC.colors.text))
                end
                row.example:SetShown(not node.children)
                if not node.children then
                    local example = TC.PlainChatText(TC.GetFilterExample(node))
                    row.example:SetPoint("TOPLEFT", row, "TOPLEFT", 52, -rowHeight)
                    local r, g, b = row.label:GetTextColor()
                    row.example:SetTextColor(example and r or 0.62, example and g or 0.62, example and b or 0.65)
                    rowHeight = rowHeight + TC.LayoutWrappedText(row.example,
                        example and ("Exemple — " .. example) or "Exemple non vérifié", width - inset - 55, math.max(10, font - 2)) + 6
                    row:SetHeight(rowHeight)
                end
                if node.children then
                    row.arrow:SetTexture(expanded[node.key]
                        and "Interface\\AddOns\\Tchatchimie\\Textures\\ChevronDown.tga"
                        or "Interface\\AddOns\\Tchatchimie\\Textures\\ChevronRight.tga")
                end
                row.check:SetEnabled(total > 0)
                row.check:SetChecked(state == "all")
                row.partial:SetShown(state == "partial")
                row:Show()
                height = height + rowHeight
                if node.children and expanded[node.key] then
                    for _, sub in ipairs(node.children) do place(sub, depth + 1) end
                end
            end
            for _, node in ipairs(tree) do place(node, 0) end
            local recovered = TC.recoveryView and TC.recoveryView.threads or {}
            if #recovered > 0 then
                height = height + 10
                recoveryHeading:ClearAllPoints()
                recoveryHeading:SetPoint("TOPLEFT", child, "TOPLEFT", 5, -height)
                recoveryHeading:SetText("Chuchotements en attente — destination à choisir")
                height = height + 24
                for index, item in ipairs(recovered) do
                    local row = recoveryRows[index]
                    if not row then
                        row = CreateFrame("Button", nil, child)
                        row:SetHeight(26)
                        row.label = TC.MakeText(row, "GameFontHighlight", "", 12, TC.colors.text)
                        row.label:SetPoint("LEFT", row, "LEFT", 6, 0)
                        row.label:SetPoint("RIGHT", row, "RIGHT", -8, 0)
                        row.label:SetJustifyH("LEFT")
                        row:SetScript("OnClick", function(self)
                            local destinations = TC.GetWhisperTabs(self.item.isBattleNet and "BN_WHISPER" or "WHISPER")
                            if #destinations == 0 then
                                UIErrorsFrame:AddMessage("Active le filtre Chuchotements sur un onglet compatible pour récupérer cette conversation.", 1, 0.35, 0.22, 1)
                                return
                            end
                            MenuUtil.CreateContextMenu(self, function(_, menu)
                                menu:CreateTitle("Déplacer la conversation vers")
                                for _, tab in ipairs(destinations) do
                                    local key = tab.key
                                    menu:CreateButton(TC.GetTabTitle(tab), function()
                                        if TC.MoveWhisper(self.item, key, true) then TC.RebuildTabNavigation() end
                                    end)
                                end
                            end)
                        end)
                        recoveryRows[index] = row
                    end
                    row.item = item
                    row:ClearAllPoints()
                    row:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -height)
                    row:SetPoint("TOPRIGHT", child, "TOPRIGHT", 0, -height)
                    row.label:SetText(item.title .. " — choisir une destination")
                    row:SetFrameLevel(child:GetFrameLevel() + 1)
                    row:Show()
                    height = height + 27
                end
            end
        end
        for index = #(TC.recoveryView and TC.recoveryView.threads or {}) + 1, #recoveryRows do recoveryRows[index]:Hide() end
        for index = rowIndex + 1, #rows do rows[index]:Hide() end
        TC.SetScrollContent(scroll, height + 4, scroll.slider:GetValue())
    end

    for index, section in ipairs(sections) do
        local entry = section
        local button = TC.MakeButton(panel, entry.title, 150, 23, function()
            page = entry
            scroll.slider:SetValue(0)
            render()
        end)
        button.label:SetFontObject(GameFontHighlightSmall)
        buttons[entry.key] = button
    end

    createTabButton:SetScript("OnClick", function() TC.OpenTabEditor(panel) end)
    duplicateTabButton:SetScript("OnClick", function()
        TC.OpenTabEditor(panel, selectedTab.key, TC.GetTabTitle(selectedTab) .. " (copie)")
    end)
    colorTabButton:SetScript("OnClick", function()
        TC.OpenTabColorPicker(panel, selectedTab, function()
            selectedTab = TC.GetTab(TC.configSelectedTabKey) or selectedTab
        end)
    end)
    iconTabButton:SetScript("OnClick", function()
        TC.OpenTabIconPicker(panel, selectedTab, function(tab)
            selectedTab = TC.GetTab(tab.key) or selectedTab
            render()
        end)
    end)
    deleteTabButton:SetScript("OnClick", function() TC.RequestDeleteTab(panel, selectedTab.key) end)
    restoreTabsButton:SetScript("OnClick", function() TC.RequestRestoreDefaultTabs(panel) end)

    local function layout()
        local width = math.min(540, UIParent:GetWidth() - 24)
        local height = math.min(560, UIParent:GetHeight() - 24)
        panel:SetSize(width, height)
        local buttonWidth = (width - 32) / 2
        for index, section in ipairs(sections) do
            local button = buttons[section.key]
            button:SetPoint("TOPLEFT", 13 + ((index - 1) % 2) * (buttonWidth + 6),
                -38 - math.floor((index - 1) / 2) * 25)
            button:SetWidth(buttonWidth)
            TC.FitSingleLine(button.label, section.title, buttonWidth - 8, 12)
        end
        child:SetWidth(width - 35)
        scroll.viewHeight = height - 106
        render()
    end

    panel:SetScript("OnShow", function()
        tree = filterTree()
        panel:RegisterEvent("CHANNEL_UI_UPDATE")
        panel:RegisterEvent("UPDATE_CHAT_COLOR")
        panel:RegisterEvent("UI_SCALE_CHANGED")
        panel:RegisterEvent("DISPLAY_SIZE_CHANGED")
        layout()
    end)
    panel:SetScript("OnHide", function() panel:UnregisterAllEvents() end)
    panel:SetScript("OnEvent", function(_, event)
        local scrollPosition = scroll.slider:GetValue()
        if event == "CHANNEL_UI_UPDATE" or event == "UPDATE_CHAT_COLOR" then
            tree = filterTree()
            if page.key == "filters" then render(scrollPosition) end
        else
            layout(scrollPosition)
        end
    end)
    panel.RefreshNavigationState = function()
        local key = selectedTab and selectedTab.key or TC.configSelectedTabKey
        selectedTab = TC.GetTab(key) or TC.GetTab(TC.activeTab) or TC.tabs[1]
        TC.configSelectedTabKey = selectedTab.key
        tree = filterTree()
        render(scroll.slider:GetValue())
    end
    return panel
end

function TC.ToggleConfiguration(owner)
    if not owner.configuration then
        owner.configuration = buildConfiguration(owner)
        owner.configuration:Hide()
    end
    owner.configuration:SetShown(not owner.configuration:IsShown())
end
