local TC = TchatchimieUI

local defaults = {
    SYSTEM = "INV_Misc_Note_01", CHANNEL = "INV_Misc_Note_01",
    TARGETICONS = "Ability_Hunter_SniperShot", COMBAT_XP_GAIN = "INV_Misc_Book_09",
    LOOT = "INV_Misc_Bag_10", MONEY = "INV_Misc_Coin_01", CURRENCY = "INV_Misc_Coin_02",
    SKILL = "INV_Misc_Book_11", TRADESKILLS = "Trade_Engineering",
    OPENING = "INV_Misc_Key_03", PET_INFO = "Ability_Hunter_BeastCall",
    COMBAT_HONOR_GAIN = "Ability_Warrior_BattleShout",
    COMBAT_FACTION_CHANGE = "INV_Misc_TabardPVP_01",
}

local channelDefaults = {
    general = "INV_Misc_Horn_01",
    commerce = "INV_Misc_Coin_01",
    ["local-defense"] = "INV_Shield_05",
    ["local-trade"] = "INV_Misc_Bag_10",
    ["guild-recruit"] = "INV_Misc_TabardPVP_01",
    lfg = "Ability_Warrior_BattleShout",
    roleplay = "INV_Misc_Book_11",
}

local tabIconDefaults = {
    general = "IconGeneral", group = "IconGroup", azeroth = "IconSay",
    guild = "IconGuild", journal = "IconInfo",
}
local TAB_ICON_ITEM_KEY = "__tab_icon__"

function TC.GetDefaultTabIcon(tab)
    if type(tab) ~= "table" then return "Interface\\Icons\\INV_Misc_Note_01" end
    local texture = tabIconDefaults[tab.role or tab.key] or "IconGeneral"
    return "Interface\\AddOns\\Tchatchimie\\Textures\\" .. texture .. ".tga"
end

function TC.GetTabIcon(tab)
    if type(tab) ~= "table" then return TC.GetDefaultTabIcon() end
    local view = TC.views and TC.views[tab.key]
    local icon = view and TC.GetCustomThreadIcon(view, { key = TAB_ICON_ITEM_KEY })
    if icon ~= nil then return icon end
    return TC.GetDefaultTabIcon(tab)
end

function TC.OpenTabIconPicker(owner, tab, onChanged)
    if not tab or not TC.views or not TC.views[tab.key] then return end
    local item = { key = TAB_ICON_ITEM_KEY, title = TC.GetTabTitle(tab),
        icon = TC.GetTabIcon(tab), defaultIcon = TC.GetDefaultTabIcon(tab) }
    TC.OpenThreadIconPicker(TC.views[tab.key], item, function()
        if TC.RefreshNotificationMedallions then TC.RefreshNotificationMedallions() end
        if onChanged then onChanged(tab) end
    end)
end

-- Item keys, rather than visible labels or channel IDs, own the saved icon.
function TC.CanChooseThreadIcon(item)
    return type(item) == "table" and type(item.key) == "string" and item.key ~= ""
end

local function iconForItem(item)
    if item.defaultIcon then return item.defaultIcon end
    local filter = item.filter
    local path
    if item.group == "Canaux" or (filter and filter.channelName) then
        path = channelDefaults[item.key] or "INV_Misc_Horn_01"
    elseif item.group == "Informations" then
        path = (filter and defaults[filter.chatType]) or "INV_Misc_Note_01"
    end
    if path then return "Interface\\Icons\\" .. path end
    return item.icon
end

function TC.GetCustomThreadIcon(view, item)
    local icons = TC.db and TC.db.threadIcons
    local tab = type(icons) == "table" and icons[view.key]
    local custom = type(tab) == "table" and tab[item.key]
    if type(custom) == "string" or type(custom) == "number" then return custom end
end

function TC.GetThreadIcon(view, item)
    local custom = TC.GetCustomThreadIcon(view, item)
    if custom ~= nil then return custom, iconForItem(item) end
    return iconForItem(item), "Interface\\Icons\\INV_Misc_QuestionMark"
end

function TC.SetThreadIcon(view, item, icon)
    if not TC.db or not view or not TC.CanChooseThreadIcon(item) then return end
    local icons = TC.db.threadIcons
    if type(icons) ~= "table" then
        if icon == nil then return end
        icons = {}
        TC.db.threadIcons = icons
    end
    local tab = icons[view.key]
    if type(tab) ~= "table" then
        if icon == nil then return end
        tab = {}
        icons[view.key] = tab
    end
    if type(icon) == "string" or type(icon) == "number" then
        tab[item.key] = icon
    else
        tab[item.key] = nil
        if next(tab) == nil then icons[view.key] = nil end
    end
    if TC.ReflowDetachedWindows then TC.ReflowDetachedWindows() end
end

function TC.MoveThreadIcon(item, source, destination)
    if not TC.db or not item or not source or not destination or source == destination then return end
    local icon = TC.GetCustomThreadIcon(source, item)
    TC.SetThreadIcon(source, item, nil)
    TC.SetThreadIcon(destination, item, icon)
end

function TC.RemoveThreadIcons(item)
    local icons = TC.db and TC.db.threadIcons
    if type(icons) ~= "table" or not item then return end
    for key, tab in pairs(icons) do
        if type(tab) == "table" then
            tab[item.key] = nil
            if item.legacyKey then tab[item.legacyKey] = nil end
            if next(tab) == nil then icons[key] = nil end
        end
    end
end

function TC.ApplyThreadIcon(texture, view, item)
    local icon, fallback = TC.GetThreadIcon(view, item)
    if type(icon) == "number" and C_Texture and type(C_Texture.GetFilenameFromFileDataID) == "function" then
        local ok, filename = pcall(C_Texture.GetFilenameFromFileDataID, icon)
        if not ok or type(filename) ~= "string" or filename == "" then icon = fallback end
    end
    local ok, result = pcall(texture.SetTexture, texture, icon)
    if (not ok or result == false) and fallback then
        pcall(texture.SetTexture, texture, fallback)
    end
end

local function iconSearchKey(icon)
    if type(icon) == "number" then return tostring(icon) end
    if type(icon) ~= "string" then return "" end
    local key = icon:lower():gsub("\\", "/")
    key = key:gsub("^interface/icons/", "")
    return key
end

local function iconEqual(left, right)
    if type(left) == "number" and type(right) == "number" then return left == right end
    if type(left) == "string" and type(right) == "string" then
        return left:lower():gsub("\\", "/") == right:lower():gsub("\\", "/")
    end
    return false
end

local function buildPicker(owner)
    local panel = CreateFrame("Frame", nil, owner, "TooltipBackdropTemplate")
    panel:Hide()
    panel:SetPoint("CENTER", UIParent, "CENTER")
    panel:SetFrameStrata("FULLSCREEN_DIALOG")
    local foregroundLevel = owner.configuration and owner.configuration:GetFrameLevel() or owner:GetFrameLevel()
    panel:SetFrameLevel(foregroundLevel + 50)
    panel:SetClampedToScreen(true)
    panel:SetSize(450, 490)
    panel:EnableMouse(true)
    TC.ApplyBackdrop(panel, "Interface\\Buttons\\WHITE8X8", "Interface\\Tooltips\\UI-Tooltip-Border", 12)
    TC.SetPanelColor(panel, 0.045, 0.051, 0.061, 1)
    TC.SetPanelBorderColor(panel, 0.72, 0.52, 0.22, 1)

    local title = TC.MakeText(panel, "GameFontNormal", "", 16, TC.colors.goldBright)
    title:SetPoint("TOPLEFT", 12, -12)
    local close = TC.MakeButton(panel, "X", 25, 23, function() panel:Hide() end)
    close:SetPoint("TOPRIGHT", -8, -8)
    title:SetPoint("RIGHT", close, "LEFT", -5, 0)
    title:SetJustifyH("LEFT")

    local currentIcon = panel:CreateTexture(nil, "ARTWORK")
    currentIcon:SetSize(34, 34)
    currentIcon:SetPoint("TOPLEFT", 14, -42)
    local currentLabel = TC.MakeText(panel, "GameFontHighlight", "Icône actuelle", 13, TC.colors.muted)
    currentLabel:SetPoint("LEFT", currentIcon, "RIGHT", 7, 0)
    currentLabel:SetWidth(135)
    currentLabel:SetJustifyH("LEFT")
    local previewIcon = panel:CreateTexture(nil, "ARTWORK")
    previewIcon:SetSize(34, 34)
    previewIcon:SetPoint("TOPLEFT", 220, -42)
    local previewLabel = TC.MakeText(panel, "GameFontHighlight", "Sélection", 13, TC.colors.text)
    previewLabel:SetPoint("LEFT", previewIcon, "RIGHT", 7, 0)
    previewLabel:SetWidth(155)
    previewLabel:SetJustifyH("LEFT")

    local search = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
    search:SetAutoFocus(false)
    search:SetSize(420, 24)
    search:SetPoint("TOPLEFT", 14, -83)
    search:SetTextInsets(5, 5, 2, 2)
    search:SetMaxLetters(80)
    local searchHint = TC.MakeText(panel, "GameFontDisableSmall", "Recherche dans les chemins et identifiants natifs", 12, TC.colors.muted)
    searchHint:SetPoint("TOPLEFT", search, "BOTTOMLEFT", 3, -3)
    local status = TC.MakeText(panel, "GameFontHighlightSmall", "", 12, TC.colors.muted)
    status:SetPoint("TOPRIGHT", -14, -110)
    status:SetJustifyH("RIGHT")

    local scroll = TC.MakeScrollPane(panel, nil, 420, 300)
    scroll:SetPoint("TOPLEFT", 14, -130)
    scroll.child:SetWidth(405)

    local columns, cellWidth, cellHeight = 8, 42, 42
    local visibleRows = math.ceil(scroll.viewHeight / cellHeight) + 2
    local buttons = {}
    local records, matches = nil, {}
    local current, pending = nil, nil
    local pendingDefault = false
    local generation, provider = 0, nil
    local viewRef, itemRef, changedCallback
    local DEFAULT_SENTINEL = {}

    local function previewTexture(icon)
        previewIcon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
        if icon then previewLabel:SetText("Sélection actuelle") else previewLabel:SetText("Par défaut") end
    end

    local function updateVisible()
        local firstRow = math.floor((scroll.slider:GetValue() or 0) / cellHeight)
        local firstIndex = firstRow * columns + 1
        for offset, button in ipairs(buttons) do
            local matchIndex = firstIndex + offset - 1
            local recordIndex = matches[matchIndex]
            local record = recordIndex and records[recordIndex]
            if record then
                local row = math.floor((matchIndex - 1) / columns)
                local column = (matchIndex - 1) % columns
                button:ClearAllPoints()
                button:SetPoint("TOPLEFT", scroll.child, "TOPLEFT", column * cellWidth + 2, -row * cellHeight - 2)
                button.icon:SetTexture(record.icon)
                button.record = record
                button:SetShown(true)
                if iconEqual(record.icon, pendingDefault and iconForItem(itemRef) or pending) then
                    button.marker:SetText("✓")
                    button.marker:Show()
                else
                    button.marker:Hide()
                end
            else
                button.record = nil
                button:Hide()
            end
        end
    end

    local function refreshMatches()
        if not records then return end
        local query = search:GetText():lower():gsub("^%s+", ""):gsub("%s+$", "")
        matches = {}
        for index, record in ipairs(records) do
            if query == "" or record.search:find(query, 1, true) then
                matches[#matches + 1] = index
            end
        end
        status:SetText(string.format("%d icône(s)", #matches))
        TC.SetScrollContent(scroll, math.ceil(#matches / columns) * cellHeight, 0)
        updateVisible()
    end

    local function beginIndex()
        generation = generation + 1
        local ownGeneration = generation
        if provider then provider:Release(); provider = nil end
        records, matches = nil, {}
        status:SetText("Chargement du catalogue Blizzard…")
        for _, button in ipairs(buttons) do button:Hide() end
        if not (IconDataProviderMixin and IconDataProviderExtraType and CreateAndInitFromMixin) then
            status:SetText("Catalogue natif indisponible")
            return false
        end
        local ok, native = pcall(CreateAndInitFromMixin, IconDataProviderMixin, IconDataProviderExtraType.Spellbook)
        if not ok or not native or type(native.GetNumIcons) ~= "function"
            or type(native.GetIconByIndex) ~= "function" or type(native.Release) ~= "function" then
            status:SetText("Catalogue natif indisponible")
            return false
        end
        provider = native
        local total = native:GetNumIcons()
        if type(total) ~= "number" or total < 1 then
            native:Release(); provider = nil
            status:SetText("Aucune icône native disponible")
            return false
        end
        records = {}
        local index, batchSize = 1, 350
        local function scanBatch()
            if ownGeneration ~= generation or provider ~= native then return end
            local stop = math.min(total, index + batchSize - 1)
            while index <= stop do
                local icon = native:GetIconByIndex(index)
                if type(icon) == "number" or type(icon) == "string" then
                    records[#records + 1] = { icon = icon, search = iconSearchKey(icon) }
                end
                index = index + 1
            end
            if index <= total then
                status:SetText(string.format("Catalogue Blizzard : %d / %d", index - 1, total))
                C_Timer.After(0.01, scanBatch)
            else
                native:Release()
                provider = nil
                refreshMatches()
            end
        end
        if C_Timer and type(C_Timer.After) == "function" then
            C_Timer.After(0, scanBatch)
        else
            while index <= total do
                local stop = math.min(total, index + batchSize - 1)
                while index <= stop do
                    local icon = native:GetIconByIndex(index)
                    if type(icon) == "number" or type(icon) == "string" then
                        records[#records + 1] = { icon = icon, search = iconSearchKey(icon) }
                    end
                    index = index + 1
                end
            end
            native:Release()
            provider = nil
            refreshMatches()
        end
        return true
    end

    local cancel = TC.MakeButton(panel, "Annuler", 112, 30, function() panel:Hide() end)
    cancel:SetPoint("BOTTOMLEFT", 12, 12)
    local setDefault = TC.MakeButton(panel, "Par défaut", 128, 30, function()
        pending, pendingDefault = DEFAULT_SENTINEL, true
        previewTexture(iconForItem(itemRef))
        updateVisible()
    end)
    setDefault:SetPoint("BOTTOM", panel, "BOTTOM", 0, 12)
    local validate = TC.MakeButton(panel, "Valider", 112, 30, function()
        if pendingDefault then
            TC.SetThreadIcon(viewRef, itemRef, nil)
        elseif pending ~= nil then
            TC.SetThreadIcon(viewRef, itemRef, pending)
        end
        if changedCallback then changedCallback() end
        panel:Hide()
    end)
    validate:SetPoint("BOTTOMRIGHT", -12, 12)

    for index = 1, columns * visibleRows do
        local button = CreateFrame("Button", nil, scroll.child)
        button:SetSize(36, 36)
        button.icon = button:CreateTexture(nil, "ARTWORK")
        button.icon:SetAllPoints()
        button.marker = TC.MakeText(button, "GameFontNormal", "✓", 14, TC.colors.goldBright)
        button.marker:SetPoint("BOTTOMRIGHT", 1, -2)
        button.marker:Hide()
        button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
        button:SetScript("OnClick", function(self)
            if not self.record then return end
            pending, pendingDefault = self.record.icon, false
            previewTexture(pending)
            updateVisible()
        end)
        button:SetScript("OnEnter", function(self)
            if not self.record then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(type(self.record.icon) == "number" and ("Texture " .. self.record.icon) or self.record.icon)
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", function(self)
            if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end)
        buttons[index] = button
    end

    scroll.slider:SetScript("OnValueChanged", function(self, value)
        scroll:SetVerticalScroll(value)
        updateVisible()
    end)
    search:SetScript("OnTextChanged", refreshMatches)
    search:SetScript("OnEscapePressed", function() panel:Hide() end)
    search:SetScript("OnEnterPressed", function() search:ClearFocus() end)
    panel:SetScript("OnHide", function()
        generation = generation + 1
        if provider then provider:Release(); provider = nil end
        search:ClearFocus()
        viewRef, itemRef, changedCallback = nil, nil, nil
        records, matches = nil, {}
    end)

    function panel:Pick(view, item, onChanged)
        if self:IsShown() then self:Hide() end
        viewRef, itemRef, changedCallback = view, item, onChanged
        current = TC.GetCustomThreadIcon(view, item)
        pending, pendingDefault = current, false
        local effective = current or iconForItem(item) or "Interface\\Icons\\INV_Misc_QuestionMark"
        currentIcon:SetTexture(effective)
        currentLabel:SetText(current and "Icône personnalisée" or "Icône par défaut")
        previewTexture(effective)
        title:SetText("Icône — " .. item.title)
        TC.FitSingleLine(title, "Icône — " .. item.title, 376, 16)
        search:SetText("")
        self:Show()
        return beginIndex()
    end
    return panel
end

function TC.OpenThreadIconPicker(view, item, onChanged)
    local owner = TC.frame
    if not owner or not TC.CanChooseThreadIcon(item) then return end
    if not owner.threadIconPicker then owner.threadIconPicker = buildPicker(owner) end
    if not owner.threadIconPicker:Pick(view, item, onChanged) then
        UIErrorsFrame:AddMessage("Le catalogue d’icônes de Blizzard est indisponible.", 1, 0.35, 0.25, 1)
    end
end
