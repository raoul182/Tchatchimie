local TC = TchatchimieUI

local deleteDialog = "TCHATCHIMIE_DELETE_WHISPER"
StaticPopupDialogs[deleteDialog] = {
    text = "Supprimer la conversation avec %s et effacer son historique, son brouillon et ses réglages ?",
    button1 = "Supprimer",
    button2 = CANCEL,
    timeout = 0,
    hideOnEscape = true,
    OnAccept = function(_, item) TC.DeleteWhisper(item) end,
}

local function makeChevron(parent, expanded)
    local tex = parent:CreateTexture(nil, "ARTWORK")
    tex:SetSize(22, 22)
    tex:SetTexture(expanded and "Interface\\AddOns\\Tchatchimie\\Textures\\ChevronDown.tga" or "Interface\\AddOns\\Tchatchimie\\Textures\\ChevronRight.tga")
    return tex
end

function TC.BuildSidebar(parent, leftWidth, height, view)
    local scroll = TC.MakeScrollPane(parent, nil, leftWidth - 2, height)
    scroll:ClearAllPoints()
    scroll:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    scroll:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -2, 0)
    local child = scroll.child
    local y = -2
    local items = {}
    local regions = {}
    local cachedRows, cachedHeadings, cachedDividers = {}, {}, {}
    local layoutWidth = leftWidth
    local compact = leftWidth < 145
    local commonFontSize = TC.AppearanceValue("sidebar")
    local sharedRowHeight = 24
    local commonIconSize = 22
    TC.sidebarRows = {}

    local function position(region, height)
        region:SetPoint("TOPLEFT", child, "TOPLEFT", 0, y)
        region:SetPoint("TOPRIGHT", child, "TOPRIGHT", 0, y)
        y = y - height
    end

    local function fitRow(row)
        local fontSize = commonFontSize
        local iconSize = commonIconSize
        local gearWidth = 22
        local count = row.item.unread
        row.unread:SetShown(count ~= nil and count > 0)
        row.unread:SetText(count or "")
        TC.SetFontSize(row.unread, TC.AppearanceValue("counter"))
        local unreadWidth = count and math.ceil(row.unread:GetUnboundedStringWidth()) + 4 or 0
        local textWidth = math.max(1,
            layoutWidth - 11 - iconSize - 5 - gearWidth - 7 - unreadWidth)

        row.label:ClearAllPoints()
        row.label:SetWordWrap(true)
        row.label:SetNonSpaceWrap(true)
        row.label:SetMaxLines(0)
        TC.SetFontSize(row.label, fontSize)
        local textHeight = TC.LayoutWrappedText(row.label, row.displayTitle or row.item.title, textWidth, fontSize)
        local height = math.max(sharedRowHeight, textHeight + 4, iconSize + 2)
        row.label:SetPoint("TOPLEFT", row, "TOPLEFT", 11 + iconSize + 5,
            -math.max(0, math.floor((height - textHeight) / 2)))
        row.label:SetSize(textWidth, textHeight)
        row:SetHeight(height)
        row.icon:SetSize(iconSize, iconSize)
        row.icon:ClearAllPoints()
        row.icon:SetPoint("LEFT", row, "LEFT", 2, 0)
        row.gear:SetSize(gearWidth, height)
        row.gear.icon:SetSize(16, 16)
        row.unread:SetPoint("RIGHT", row.gear, "LEFT", -3, 0)
        row.unread:SetHeight(height)
        row.unread:SetJustifyV("MIDDLE")
        position(row, height + TC.AppearanceValue("sidebarGap"))
    end

    local function updateCommonRowMetrics()
        local preferred = TC.AppearanceValue("sidebar")
        commonIconSize = math.max(18, math.min(26, math.floor(preferred * 2 + 0.5)))
        commonFontSize = preferred
        local gearWidth = 22
        sharedRowHeight = commonIconSize + 4
        for _, row in ipairs(TC.sidebarRows or {}) do
            if row:IsShown() then
                local count = row.item.unread
                local unreadWidth = count and math.ceil(row.unread:GetUnboundedStringWidth()) + 4 or 0
                local available = math.max(1, layoutWidth - 11 - commonIconSize - 5 - gearWidth - 7 - unreadWidth)
                TC.SetFontSize(row.label, commonFontSize)
                local textHeight = TC.LayoutWrappedText(row.label, row.displayTitle or row.item.title, available, commonFontSize)
                row.requiredHeight = math.max(commonIconSize + 2, textHeight + 4)
                sharedRowHeight = math.max(sharedRowHeight, row.requiredHeight)
            end
        end
    end

    local function addHeading(label)
        local cached = cachedHeadings[label]
        if cached then
            cached.region:Show()
            regions[#regions + 1] = cached.region
            items[#items + 1] = cached.place
            cached.place()
            return
        end
        local h = CreateFrame("Frame", nil, child)
        regions[#regions + 1] = h
        local chevron = makeChevron(h, true)
        chevron:SetPoint("TOPLEFT", h, "TOPLEFT", 0, -3)
        chevron:SetSize(12, 12)
        local title = TC.MakeText(h, "GameFontNormalLarge", label:upper(), TC.AppearanceValue("category"), { 0.72, 0.73, 0.76 })
        title:SetPoint("TOPLEFT", h, "TOPLEFT", 17, -2)
        title:SetJustifyH("LEFT")
        h:EnableMouse(true)
        h:SetScript("OnEnter", function(self)
            if title:IsTruncated() then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText(label)
                GameTooltip:Show()
            end
        end)
        h:SetScript("OnLeave", function(self)
            if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end)
        local fullTitle = label:upper()
        local function place()
            local size = TC.AppearanceValue("category")
            title:SetWordWrap(true)
            title:SetNonSpaceWrap(true)
            title:SetMaxLines(0)
            local textHeight = TC.LayoutWrappedText(title, fullTitle, layoutWidth - 30, size)
            local height = math.max(size + 4, textHeight + 4)
            title:ClearAllPoints()
            title:SetPoint("TOPLEFT", h, "TOPLEFT", 17, -2)
            title:SetWidth(layoutWidth - 30)
            h:SetHeight(height)
            position(h, height + 2)
        end
        items[#items + 1] = place
        cachedHeadings[label] = { region = h, place = place }
        place()
    end

    local function addRow(item)
        local cached = cachedRows[item]
        if cached then
            cached:Show()
            cached.bg:SetColorTexture(0.58, 0.35, 0.06, item.key == TC.activeThread and 0.18 or 0)
            regions[#regions + 1] = cached
            TC.sidebarRows[#TC.sidebarRows + 1] = cached
            items[#items + 1] = function() cached:RefreshPresentation() end
            cached:RefreshPresentation()
            return
        end
        local row = CreateFrame("Button", nil, child)
        cachedRows[item] = row
        regions[#regions + 1] = row
        row:EnableMouse(true)
        row:SetClipsChildren(true)
        row.bg = row:CreateTexture(nil, "BACKGROUND")
        row.bg:SetAllPoints()
        row.bg:SetColorTexture(0.58, 0.35, 0.06, 0)

        local icon = row:CreateTexture(nil, "ARTWORK")
        icon:SetSize(36, 36)
        icon:SetPoint("LEFT", row, "LEFT", 2, 0)
        TC.ApplyThreadIcon(icon, view, item)
        row.icon = icon

        local label = TC.MakeText(row, "GameFontHighlight", item.title, 23,
            item.isWhisper and { 1, 0.42, 0.86 } or TC.colors.text)
        label:SetPoint("LEFT", icon, "RIGHT", 3, 0)
        label:SetJustifyH("LEFT")
        label:SetJustifyV("MIDDLE")
        row.label = label
        row.item = item
        function row:RefreshPresentation()
            local displayTitle, contextualIcon, tooltip = TC.GetGroupThreadPresentation(view, item)
            self.displayTitle, self.presentationTooltip = displayTitle or item.title, tooltip
            self.label:SetText(self.displayTitle)
            if contextualIcon then self.icon:SetTexture(contextualIcon)
            else TC.ApplyThreadIcon(self.icon, view, item) end
            fitRow(self)
        end

        row.unread = TC.MakeText(row, "GameFontNormalLarge", "", 16,
            item.isWhisper and { 1, 0.42, 0.86 } or TC.activeTabColor)

        local gearButton = CreateFrame("Button", nil, row)
        gearButton:SetSize(36, 40)
        gearButton:SetPoint("RIGHT", row, "RIGHT", -2, 0)
        local gear = gearButton:CreateTexture(nil, "ARTWORK")
        gear:SetSize(33, 33)
        gear:SetPoint("CENTER")
        gear:SetTexture("Interface\\AddOns\\Tchatchimie\\Textures\\Gear.tga")
        gearButton.icon = gear
        gearButton:SetScript("OnClick", function(self)
            MenuUtil.CreateContextMenu(self, function(_, menu)
                local function countsUnread() return TC.CountsUnreadInTab(view, item) end
                menu:CreateCheckbox("Comptabilisés pour le total des messages non lus de l’onglet.",
                    countsUnread, function()
                        TC.SetThreadSetting(view, item, "countUnread", not countsUnread())
                    end)
                local function independent()
                    return TC.IsIndependent(view, item)
                end
                menu:CreateCheckbox("Utilise une boîte de dialogue indépendante au sein du même onglet.",
                    independent, function()
                        TC.SetThreadSetting(view, item, "independent", not independent())
                        if not TC.activeThread or TC.activeThread == item.key then
                            TC.SelectThread(view.byKey[TC.activeThread], true)
                        end
                    end)
                if TC.CanChooseThreadIcon(item) then
                    menu:CreateButton("Modifier l’icône…", function()
                        TC.OpenThreadIconPicker(view, item, function()
                            TC.ApplyThreadIcon(icon, view, item)
                        end)
                    end)
                    menu:CreateButton("Rétablir l’icône par défaut", function()
                        TC.SetThreadIcon(view, item, nil)
                        TC.ApplyThreadIcon(icon, view, item)
                    end)
                end
                if item.isWhisper then
                    menu:CreateButton("Ouvrir la fenêtre détachée", function()
                        if not TC.OpenDetachedWindow then return end
                        local kind = item.isBattleNet and "battlenet" or "whisper"
                        local id = TC.GetDetachedWindowID(kind, item)
                        local existing = id and TC.GetDetachedWindow(id)
                        if existing then TC.SetDetachedWindowState(id, "expanded")
                        else TC.OpenDetachedWindow(kind, item, item.view, { state = "expanded" }) end
                    end)
                    local move = menu:CreateButton("Déplacer la conversation vers")
                    for _, tab in ipairs(TC.tabs) do
                        if TC.IsWhisperTab(tab.key, item) then
                            local destination = tab.key
                            move:CreateRadio(TC.GetTabTitle(tab), function() return item.view.key == destination end, function()
                                if TC.MoveWhisper(item, destination, true, true) then
                                    if TC.activeThread == item.key then TC.activeThread = nil end
                                    TC.RebuildFrame()
                                end
                            end)
                        end
                    end
                    if not item.isBattleNet and item.manualWhisperRoute then
                        menu:CreateButton("Rétablir le routage automatique", function()
                            TC.MoveWhisper(item, TC.GetWhisperRouteDestination(
                                item.whisperRouteCategory or "other"), false, false)
                            TC.RerouteWhisper(item)
                            TC.RebuildTabNavigation()
                            if TC.activeThread == item.key then TC.RebuildFrame() end
                        end)
                    end
                    menu:CreateButton("|TInterface\\Buttons\\UI-GroupLoot-Pass-Up:14:14|t |cffff5050Supprimer la conversation|r",
                        function() StaticPopup_Show(deleteDialog, item.title, nil, item) end)
                end
            end)
        end)
        row.gear = gearButton

        row:SetScript("OnEnter", function(self)
            self.bg:SetColorTexture(0.58, 0.35, 0.06, 0.22)
            if label:IsTruncated() or self.presentationTooltip then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText(self.displayTitle or item.title)
                if self.presentationTooltip then
                    GameTooltip:AddLine(self.presentationTooltip, 0.85, 0.85, 0.85, true)
                end
                GameTooltip:Show()
            end
        end)
        row:SetScript("OnLeave", function(self)
            self.bg:SetColorTexture(0.58, 0.35, 0.06, item.key == TC.activeThread and 0.18 or 0)
            if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end)
        row:SetScript("OnClick", function()
            TC.SelectThread(item)
        end)
        row.key = item.key
        row.bg:SetColorTexture(0.58, 0.35, 0.06, item.key == TC.activeThread and 0.18 or 0)
        TC.sidebarRows = TC.sidebarRows or {}
        table.insert(TC.sidebarRows, row)
        local function place() row:RefreshPresentation() end
        items[#items + 1] = place
        place()
    end

    local previousGroup
    local rendered = 0
    function scroll:AppendThreads()
        if rendered == #view.threads then return end
        for index = rendered + 1, #view.threads do
            local item = view.threads[index]
            if TC.IsThreadEnabled(view, item) then
                if item.group ~= previousGroup then
                    if previousGroup then
                        local divider = cachedDividers[item.group]
                        if not divider then
                            divider = TC.MakeLine(child, { 0.35, 0.35, 0.38 }, 1)
                            cachedDividers[item.group] = divider
                        end
                        divider:Show()
                        regions[#regions + 1] = divider
                        local function place()
                            y = y - 2
                            position(divider, 4)
                        end
                        items[#items + 1] = place
                        place()
                    end
                    addHeading(item.group)
                    previousGroup = item.group
                end
                addRow(item)
            end
        end
        rendered = #view.threads
        if self.viewHeight then self:Layout(layoutWidth, self.viewHeight, true)
        else TC.SetScrollContent(self, -y + 6) end
    end

    function scroll:ResetThreads()
        for _, region in ipairs(regions) do
            region:Hide()
            region:ClearAllPoints()
        end
        regions, items, TC.sidebarRows = {}, {}, {}
        previousGroup, rendered, y = nil, 0, -2
        self:AppendThreads()
    end

    function scroll:Layout(width, viewHeight, appearanceChanged)
        local narrow = width < 145
        if width ~= layoutWidth or appearanceChanged then
            compact = narrow
            layoutWidth = width
            y = -2
            updateCommonRowMetrics()
            for _, place in ipairs(items) do place() end
        end
        child:SetWidth(width - 11)
        self.viewHeight = viewHeight
        TC.SetScrollContent(self, -y + 2)
    end
    function scroll:RefreshUnread()
        self:Layout(layoutWidth, self.viewHeight, true)
    end
    scroll:AppendThreads()
    return scroll
end

function TC.RefreshGroupSidebar()
    for _, row in ipairs(TC.sidebarRows or {}) do
        if row.RefreshPresentation then row:RefreshPresentation() end
    end
    if TC.sidebar and TC.sidebar.RefreshUnread then TC.sidebar:RefreshUnread() end
end
