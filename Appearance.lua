local TC = TchatchimieUI

local options = {
    { "message", "Texte des messages", 12 },
    { "identity", "Noms et heures", 10 },
    { "sidebar", "Éléments de gauche", 11 },
    { "category", "Titres des catégories", 10 },
    { "tab", "Noms des onglets", 11 },
    { "counter", "Compteurs", 16 },
    { "input", "Texte de saisie", 12 },
    { "characterGap", "Espacement entre personnages", 8, 0, 24 },
    { "messageGap", "Espacement entre messages du même personnage", 3, 0, 12 },
    { "bubblePadding", "Marge horizontale des bulles", 8, 0, 14 },
    { "bubblePaddingVertical", "Marge verticale des bulles", 4, 0, 14 },
    { "bubbleOpacity", "Opacité des bulles (%)", 80, 0, 100 },
    { "sidebarGap", "Espacement des éléments", 2, 0, 12 },
}

local definitions = {}
for _, option in ipairs(options) do definitions[option[1]] = option end
local flags = {
    { "bubbleBorder", "Afficher les bordures dorées des bulles", false },
    { "boldNames", "Afficher les noms en gras", true },
}
for _, option in ipairs(flags) do definitions[option[1]] = option end

local minimumFontSizes = {
    message = 11, identity = 10, sidebar = 10, category = 10,
    tab = 10, counter = 12, input = 11,
}

local function settingValue(option, value)
    if type(option[3]) == "boolean" then
        if type(value) == "boolean" then return value end
        return option[3]
    end
    if type(value) ~= "number" or value ~= value then return option[3] end
    return math.max(option[4] or 8, math.min(option[5] or 24, math.floor(value + 0.5)))
end

function TC.AppearanceValue(key)
    local value = TC.AppearanceReferenceValue(key)
    if type(value) ~= "number" then return value end
    if key == "bubbleOpacity" then return value end
    local scaled = value * TC.AppearanceScale()
    if minimumFontSizes[key] then
        return math.max(minimumFontSizes[key], math.floor(scaled + 0.5))
    end
    return value == 0 and 0 or math.max(0, math.floor(scaled + 0.5))
end

function TC.AppearanceReferenceValue(key)
    local settings = TC.db and TC.db.appearance
    if key == "autoScale" then return type(settings) ~= "table" or settings.autoScale ~= false end
    local value
    if type(settings) == "table" then
        value = settings[key]
        if key == "characterGap" and value == nil and type(settings.messageGap) == "number" then
            value = settings.messageGap * 2 + 1
        end
    end
    return settingValue(definitions[key], value)
end

function TC.AppearanceScale()
    if not TC.AppearanceValue or TC.AppearanceReferenceValue("autoScale") == false then return 1 end
    local frame = TC.frame
    local width = frame and frame.GetWidth and frame:GetWidth() or 720
    local height = frame and frame.GetHeight and frame:GetHeight() or 460
    local ratio = math.min(width / 720, height / 460)
    return math.max(0.90, math.min(1.20, ratio))
end

function TC.SetAppearanceValue(key, value)
    if key == "autoScale" then value = value == true else value = settingValue(definitions[key], value) end
    if value == TC.AppearanceReferenceValue(key) then return end
    if type(TC.db.appearance) ~= "table" then TC.db.appearance = {} end
    TC.db.appearance[key] = value
    if TC.ApplyAppearance then TC.ApplyAppearance(key) end
    if TC.ReflowDetachedWindows then TC.ReflowDetachedWindows(key) end
end

function TC.BuildAppearance(panel)
    local sliders, checks = {}, {}
    local syncing = false
    local autoScale = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    autoScale:SetSize(22, 22)
    autoScale:SetPoint("TOPLEFT", 12, -5)
    autoScale:SetChecked(TC.AppearanceValue("autoScale"))
    local autoScaleLabel = TC.MakeText(panel, "GameFontHighlight", "Adapter automatiquement la taille de l’interface", 13)
    autoScaleLabel:SetPoint("LEFT", autoScale, "RIGHT", 3, 0)
    autoScale:SetScript("OnClick", function(self) TC.SetAppearanceValue("autoScale", self:GetChecked() == true) end)
    for index, option in ipairs(options) do
        local key, label = option[1], option[2]
        local y = -34 - (index - 1) * 31
        local text = TC.MakeText(panel, "GameFontHighlight", label, 13)
        text:SetPoint("TOPLEFT", 13, y)
        local value = TC.MakeText(panel, "GameFontHighlight", tostring(TC.AppearanceReferenceValue(key)), 13)
        value:SetPoint("TOPRIGHT", -13, y)
        local slider = CreateFrame("Slider", nil, panel)
        slider:SetOrientation("HORIZONTAL")
        slider:SetPoint("TOPLEFT", 14, y - 16)
        slider:SetPoint("TOPRIGHT", -14, y - 16)
        slider:SetHeight(10)
        slider:SetMinMaxValues(option[4] or 8, option[5] or 24)
        slider:SetValueStep(1)
        slider:SetObeyStepOnDrag(true)
        local track = slider:CreateTexture(nil, "BACKGROUND")
        track:SetColorTexture(0.20, 0.21, 0.23, 1)
        track:SetHeight(3)
        track:SetPoint("LEFT")
        track:SetPoint("RIGHT")
        slider:SetThumbTexture("Interface\\Buttons\\WHITE8X8")
        local thumb = slider:GetThumbTexture()
        if thumb then
            thumb:SetSize(10, 10)
            thumb:SetVertexColor(0.76, 0.60, 0.32, 1)
        end
        slider:SetValue(TC.AppearanceReferenceValue(key))
        slider:SetScript("OnValueChanged", function(_, current)
            current = settingValue(option, current)
            value:SetText(tostring(current))
            if not syncing then TC.SetAppearanceValue(key, current) end
        end)
        sliders[key] = slider
    end
    for index, option in ipairs(flags) do
        local key = option[1]
        local check = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
        check:SetSize(22, 22)
        check:SetPoint("TOPLEFT", 12, -34 - #options * 31 - (index - 1) * 25 - 6)
        check:SetChecked(TC.AppearanceValue(key))
        local caption = TC.MakeText(panel, "GameFontHighlight", option[2], 13)
        caption:SetPoint("LEFT", check, "RIGHT", 3, 0)
        check:SetScript("OnClick", function(self) TC.SetAppearanceValue(key, self:GetChecked() == true) end)
        checks[key] = check
    end
    local reset = TC.MakeButton(panel, "Rétablir l’apparence par défaut", 254, 24, function()
        TC.db.appearance = nil
        syncing = true
        autoScale:SetChecked(TC.AppearanceValue("autoScale"))
        for key, slider in pairs(sliders) do slider:SetValue(TC.AppearanceReferenceValue(key)) end
        for key, check in pairs(checks) do check:SetChecked(TC.AppearanceValue(key)) end
        syncing = false
        if TC.ApplyAppearance then TC.ApplyAppearance() end
        if TC.ReflowDetachedWindows then TC.ReflowDetachedWindows() end
    end)
    reset:SetPoint("TOPLEFT", 13, -34 - #options * 31 - #flags * 25 - 8)
    reset:SetPoint("RIGHT", panel, "RIGHT", -13, 0)
    return 34 + #options * 31 + #flags * 25 + 42
end

function TC.BuildBehavior(panel)
    local blizzard = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    blizzard:SetSize(22, 22)
    blizzard:SetPoint("TOPLEFT", 12, -8)
    blizzard:SetChecked(TC.db.showBlizzardChat ~= false)
    local blizzardLabel = TC.MakeText(panel, "GameFontHighlight", "Afficher le chat Blizzard", 13)
    blizzardLabel:SetPoint("LEFT", blizzard, "RIGHT", 3, 0)
    local groupTitle = TC.MakeText(panel, "GameFontNormal", "Groupe, Instance et Raid", 14, TC.colors.goldBright)
    groupTitle:SetPoint("TOPLEFT", 13, -48)
    local groupOptions = {
        { "detectContext", "Détecter automatiquement le contexte du groupe",
            "Distingue un groupe en extérieur, un groupe dans un donjon et un raid en instance." },
        { "adaptName", "Adapter le nom et l’icône au contexte",
            "Change la présentation du sélecteur. Le canal technique réel reste indiqué au survol." },
        { "autoSelectChannel", "Sélectionner automatiquement le canal disponible",
            "Choisit Instance, puis Raid, puis Groupe parmi les destinations autorisées." },
    }
    local groupChecks = {}
    for index, option in ipairs(groupOptions) do
        local key, labelText, tooltip = option[1], option[2], option[3]
        local check = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
        check:SetSize(22, 22)
        check:SetPoint("TOPLEFT", 12, -68 - (index - 1) * 27)
        local caption = TC.MakeText(panel, "GameFontHighlight", labelText, 13)
        caption:SetPoint("LEFT", check, "RIGHT", 3, 0)
        check:SetScript("OnClick", function(self) TC.SetGroupBehavior(key, self:GetChecked() == true) end)
        local function showTooltip(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(tooltip, 0.88, 0.88, 0.90, true)
            GameTooltip:Show()
        end
        local function hideTooltip()
            if GameTooltip:IsOwned(check) then GameTooltip:Hide() end
        end
        check:SetScript("OnEnter", showTooltip)
        check:SetScript("OnLeave", hideTooltip)
        groupChecks[key] = check
    end
    local function refreshChecks()
        local settings = TC.GetGroupBehavior()
        for key, check in pairs(groupChecks) do check:SetChecked(settings[key] == true) end
    end

    local whisperTitle = TC.MakeText(panel, "GameFontNormal", "Chuchotements", 14, TC.colors.goldBright)
    whisperTitle:SetPoint("TOPLEFT", 13, -164)
    local autoReroute = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    autoReroute:SetSize(22, 22)
    autoReroute:SetPoint("TOPLEFT", 12, -184)
    local autoRerouteLabel = TC.MakeText(panel, "GameFontHighlight",
        "Déplacer automatiquement les conversations selon le contexte", 12)
    autoRerouteLabel:SetPoint("LEFT", autoReroute, "RIGHT", 3, 0)
    autoRerouteLabel:SetPoint("RIGHT", panel, "RIGHT", -8, 0)
    autoRerouteLabel:SetJustifyH("LEFT")
    local whisperHint = TC.MakeText(panel, "GameFontDisableSmall",
        "Destinations filtrées par priorité ; les déplacements manuels restent prioritaires.", 11, TC.colors.muted)
    whisperHint:SetPoint("TOPLEFT", 17, -210)
    whisperHint:SetPoint("RIGHT", panel, "RIGHT", -8, 0)
    whisperHint:SetJustifyH("LEFT")

    local routeRows = {}
    local categoryOrder = { "group", "nearby", "guild", "other" }
    local categoryLabels = {
        group = "Membre du groupe, instance ou raid",
        nearby = "Personnage proche identifié",
        guild = "Membre de guilde ou ami",
        other = "Autre personnage",
    }
    local function refreshWhisperRoutes()
        local settings = TC.GetWhisperRoutingSettings()
        autoReroute:SetChecked(settings.autoRerouteExisting == true)
        for index, row in ipairs(routeRows) do
            local key = settings.priority[index]
            row.category = key
            row.label:SetText(index .. ". " .. categoryLabels[key])
            local destination = settings.destinations[key]
            if not destination or not TC.IsWhisperTab(destination) then
                local definition = TC.WhisperRouteCategories[key]
                local roleTab = definition and TC.GetTabByRole(definition.role)
                destination = roleTab and TC.IsWhisperTab(roleTab.key) and roleTab.key
                    or (TC.GetWhisperTabs("WHISPER")[1] and TC.GetWhisperTabs("WHISPER")[1].key)
            end
            local destinationTitle = destination and TC.GetTabTitle(TC.GetTab(destination)) or "Récupération"
            row.destination.label:SetText(destinationTitle)
            TC.FitSingleLine(row.destination.label, destinationTitle,
                math.max(1, row.destination:GetWidth() - 12), TC.AppearanceValue("sidebar"))
            row.destination:SetEnabled(#TC.GetWhisperTabs("WHISPER") > 0)
            row.up:SetEnabled(index > 1)
            row.down:SetEnabled(index < #settings.priority)
        end
    end
    local function movePriority(row, delta)
        local settings = TC.GetWhisperRoutingSettings()
        local index
        for position, key in ipairs(settings.priority) do if key == row.category then index = position; break end end
        local target = index and index + delta
        if not target or target < 1 or target > #settings.priority then return end
        settings.priority[index], settings.priority[target] = settings.priority[target], settings.priority[index]
        refreshWhisperRoutes()
        if TC.RerouteWhispers then TC.RerouteWhispers() end
    end
    for index = 1, 4 do
        local row = {}
        local y = -236 - (index - 1) * 32
        row.label = TC.MakeText(panel, "GameFontHighlight", "", 11, TC.colors.text)
        row.label:SetPoint("TOPLEFT", 17, y)
        row.label:SetWidth(195)
        row.label:SetJustifyH("LEFT")
        row.destination = TC.MakeButton(panel, "", 130, 23, function(self)
            local current = row.category
            MenuUtil.CreateContextMenu(self, function(_, menu)
                local eligible = TC.GetWhisperTabs("WHISPER")
                if #eligible == 0 then
                    menu:CreateTitle("Aucun onglet ne reçoit les chuchotements")
                    return
                end
                for _, tab in ipairs(eligible) do
                    local key = tab.key
                    menu:CreateRadio(TC.GetTabTitle(tab),
                        function() return TC.GetWhisperRoutingSettings().destinations[current] == key end,
                        function()
                            TC.GetWhisperRoutingSettings().destinations[current] = key
                            refreshWhisperRoutes()
                            if TC.RerouteWhispers then TC.RerouteWhispers() end
                        end)
                end
            end)
        end)
        row.destination:SetPoint("TOPLEFT", panel, "TOPLEFT", 214, y + 3)
        row.destination.label:ClearAllPoints()
        row.destination.label:SetPoint("LEFT", row.destination, "LEFT", 5, 0)
        row.destination.label:SetPoint("RIGHT", row.destination, "RIGHT", -5, 0)
        row.destination.label:SetJustifyH("CENTER")
        row.up = TC.MakeButton(panel, "↑", 22, 23, function() movePriority(row, -1) end)
        row.up:SetPoint("LEFT", row.destination, "RIGHT", 4, 0)
        row.down = TC.MakeButton(panel, "↓", 22, 23, function() movePriority(row, 1) end)
        row.down:SetPoint("LEFT", row.up, "RIGHT", 2, 0)
        routeRows[index] = row
    end
    autoReroute:SetScript("OnClick", function(self)
        local settings = TC.GetWhisperRoutingSettings()
        settings.autoRerouteExisting = self:GetChecked() == true
        if settings.autoRerouteExisting and TC.RerouteWhispers then TC.RerouteWhispers() end
    end)
    local battleNetTitle = TC.MakeText(panel, "GameFontNormal", "Messages Blizzard", 14, TC.colors.goldBright)
    battleNetTitle:SetPoint("TOPLEFT", 13, -374)
    local battleNetHint = TC.MakeText(panel, "GameFontDisableSmall",
        "Destination des nouveaux contacts. Les conversations existantes gardent leur onglet.", 11, TC.colors.muted)
    battleNetHint:SetPoint("TOPLEFT", 17, -394)
    battleNetHint:SetPoint("RIGHT", panel, "RIGHT", -8, 0)
    battleNetHint:SetJustifyH("LEFT")
    local battleNetDestination = TC.MakeButton(panel, "", 224, 24)
    battleNetDestination:SetPoint("TOPLEFT", panel, "TOPLEFT", 13, -415)
    battleNetDestination.label:ClearAllPoints()
    battleNetDestination.label:SetPoint("LEFT", battleNetDestination, "LEFT", 6, 0)
    battleNetDestination.label:SetPoint("RIGHT", battleNetDestination, "RIGHT", -6, 0)
    battleNetDestination.label:SetJustifyH("CENTER")
    local function refreshBattleNetDestination()
        local settings = TC.GetBattleNetRoutingSettings()
        local tab = settings.destination and TC.GetTab(settings.destination)
        if not tab or not TC.IsWhisperTab(tab.key, { isBattleNet = true }) then
            local guild = TC.GetTabByRole("guild")
            tab = guild and TC.IsWhisperTab(guild.key, { isBattleNet = true }) and guild
                or TC.GetWhisperTabs("BN_WHISPER")[1]
        end
        local title = tab and TC.GetTabTitle(tab) or "File de récupération"
        battleNetDestination.label:SetText(title)
        TC.FitSingleLine(battleNetDestination.label, title,
            math.max(1, battleNetDestination:GetWidth() - 12), TC.AppearanceValue("sidebar"))
        battleNetDestination:SetEnabled(#TC.GetWhisperTabs("BN_WHISPER") > 0)
    end
    battleNetDestination:SetScript("OnClick", function(self)
        MenuUtil.CreateContextMenu(self, function(_, menu)
            local eligible = TC.GetWhisperTabs("BN_WHISPER")
            if #eligible == 0 then
                menu:CreateTitle("Aucun onglet ne reçoit les messages Blizzard")
                return
            end
            for _, tab in ipairs(eligible) do
                local key = tab.key
                menu:CreateRadio(TC.GetTabTitle(tab),
                    function() return TC.GetBattleNetRoutingSettings().destination == key end,
                    function()
                        TC.GetBattleNetRoutingSettings().destination = key
                        refreshBattleNetDestination()
                    end)
            end
        end)
    end)
    panel:SetScript("OnShow", function()
        blizzard:SetChecked(TC.db.showBlizzardChat ~= false)
        refreshChecks()
        refreshWhisperRoutes()
        refreshBattleNetDestination()
    end)
    blizzard:SetScript("OnClick", function(self)
        if not TC.ShowBlizzardChat(self:GetChecked() == true) then
            TC.ShowBlizzardChat(true)
            self:SetChecked(true)
        end
    end)
    refreshChecks()
    refreshWhisperRoutes()
    refreshBattleNetDestination()
    return 448
end
