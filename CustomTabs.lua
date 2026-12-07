local TC = TchatchimieUI

local function copy(value, seen)
    if type(value) ~= "table" then return value end
    seen = seen or {}
    if seen[value] then return seen[value] end
    local result = {}
    seen[value] = result
    for key, child in pairs(value) do result[copy(key, seen)] = copy(child, seen) end
    return result
end

local function validName(name)
    if type(name) ~= "string" then return nil end
    name = name:match("^%s*(.-)%s*$")
    if name == "" or #name > 40 or name:find("[|%c]") then return nil end
    for _, tab in ipairs(TC.tabs or {}) do
        if TC.GetTabTitle(tab):lower() == name:lower() then return nil, "duplicate" end
    end
    return name
end

local function newKey()
    local db = TC.db
    db.nextCustomTabID = (tonumber(db.nextCustomTabID) or 0) + 1
    local key = "custom-" .. tostring(db.nextCustomTabID)
    while db.customTabs[key] or TC.GetTab(key) do
        db.nextCustomTabID = db.nextCustomTabID + 1
        key = "custom-" .. tostring(db.nextCustomTabID)
    end
    return key
end

local function copyTabSettings(sourceKey, destinationKey, copyIcons)
    local db = TC.db
    db.configuration = type(db.configuration) == "table" and db.configuration or {}
    db.configuration.tabs = type(db.configuration.tabs) == "table" and db.configuration.tabs or {}
    local source = db.configuration.tabs[sourceKey]
    if type(source) == "table" then db.configuration.tabs[destinationKey] = copy(source) end

    db.threadSettings = type(db.threadSettings) == "table" and db.threadSettings or {}
    local settings = db.threadSettings[sourceKey]
    if type(settings) == "table" then
        local duplicate = {}
        for key, value in pairs(settings) do
            if type(key) ~= "string" or not key:match("^whisper:") and not key:match("^bnet:") then
                duplicate[key] = copy(value)
            end
        end
        if next(duplicate) then db.threadSettings[destinationKey] = duplicate end
    end

    if copyIcons then
        db.threadIcons = type(db.threadIcons) == "table" and db.threadIcons or {}
        local icons = db.threadIcons[sourceKey]
        if type(icons) == "table" then
            local duplicate = {}
            for key, value in pairs(icons) do
                if type(key) ~= "string" or not key:match("^whisper:") and not key:match("^bnet:") then
                    duplicate[key] = copy(value)
                end
            end
            if next(duplicate) then db.threadIcons[destinationKey] = duplicate end
        end
    end
end

function TC.RebuildTabNavigation()
    TC.InitializeTabs()
    if TC.RefreshFilterRouting then TC.RefreshFilterRouting() end
    if TC.frame then
        local wasShown = TC.frame:IsShown()
        TC.needsRebuild = true
        if wasShown then
            TC.RebuildFrame(true)
        end
    else
        TC.needsRebuild = true
    end
end

function TC.CreateCustomTab(name, color, sourceKey)
    name = validName(name)
    if not name or type(TC.db) ~= "table" then return nil end
    local db = TC.db
    db.customTabs = type(db.customTabs) == "table" and db.customTabs or {}
    db.tabOrder = type(db.tabOrder) == "table" and db.tabOrder or {}
    local key = newKey()
    db.customTabs[key] = { title = name, defaultTitle = name, color = copy(color or { 0.72, 0.58, 0.34 }) }
    db.tabOrder[#db.tabOrder + 1] = key
    if sourceKey and TC.GetTab(sourceKey) then copyTabSettings(sourceKey, key, true) end
    TC.RebuildTabNavigation()
    return TC.GetTab(key)
end

function TC.DuplicateTab(sourceKey, name)
    local source = TC.GetTab(sourceKey)
    if not source then return nil end
    return TC.CreateCustomTab(name, source.color, source.key)
end

local function viewWhispers(view)
    local result = {}
    for _, item in ipairs(view and view.threads or {}) do
        if item.isWhisper then result[#result + 1] = item end
    end
    return result
end

function TC.GetTabWhispers(key)
    return viewWhispers(TC.views and TC.views[key])
end

local function archiveTab(tab, view)
    local db = TC.db
    db.archivedTabs = type(db.archivedTabs) == "table" and db.archivedTabs or {}
    db.archivedTabs[tab.key] = {
        definition = { key = tab.key, title = TC.GetTabTitle(tab), color = copy(tab.color), role = tab.role },
        messages = copy(view and view.messages or {}),
        filters = copy(db.configuration and db.configuration.tabs and db.configuration.tabs[tab.key]),
        settings = copy(db.threadSettings and db.threadSettings[tab.key]),
        icons = copy(db.threadIcons and db.threadIcons[tab.key]),
        nameOverride = db.tabNames and db.tabNames[tab.key],
    }
end

local function removeTabData(key)
    local db = TC.db
    local collections = { db.tabNames, db.tabColors, db.threadSettings, db.threadIcons }
    if db.configuration and db.configuration.tabs then collections[#collections + 1] = db.configuration.tabs end
    for _, collection in ipairs(collections) do
        if type(collection) == "table" then collection[key] = nil end
    end
    db.customTabs[key] = nil
    for index = #db.tabOrder, 1, -1 do if db.tabOrder[index] == key then table.remove(db.tabOrder, index) end end
end

function TC.DeleteCustomizableTab(key, whisperDestination)
    local tab, view = TC.GetTab(key), TC.views and TC.views[key]
    if not tab or not view or #TC.tabs <= 1 then return false, "invalid" end
    local whispers = viewWhispers(view)
    if #whispers > 0 then
        if not whisperDestination or not TC.IsWhisperTab(whisperDestination) or whisperDestination == key then
            return false, "destination"
        end
        for _, item in ipairs(whispers) do
            if not TC.IsWhisperTab(whisperDestination, item) then return false, "destination" end
        end
        for _, item in ipairs(whispers) do
            if not TC.MoveWhisper(item, whisperDestination, true) then return false, "move" end
        end
    end
    archiveTab(tab, view)
    local oldIndex = 1
    for index, entry in ipairs(TC.tabs) do if entry.key == key then oldIndex = index; break end end
    removeTabData(key)
    if TC.activeTab == key then
        local candidate = TC.tabs[math.min(oldIndex, #TC.tabs)]
        TC.activeTab = candidate and candidate.key or TC.tabs[1].key
        TC.activeThread = nil
    end
    if TC.configSelectedTabKey == key then TC.configSelectedTabKey = TC.activeTab end
    TC.RebuildTabNavigation()
    return true
end

function TC.RestoreDefaultTabs(whisperDestinations)
    if type(TC.db) ~= "table" then return false end
    local defaults = {}
    for _, key in ipairs(TC.defaultTabOrder) do defaults[key] = true end
    local customKeys = {}
    for _, tab in ipairs(TC.tabs) do if not defaults[tab.key] then customKeys[#customKeys + 1] = tab.key end end

    -- Validate every private-message destination before changing saved order or views.
    -- This keeps a failed restore atomic and avoids partially moving conversations.
    for _, key in ipairs(customKeys) do
        local whispers = viewWhispers(TC.views[key])
        if #whispers > 0 then
            local destination = whisperDestinations and whisperDestinations[key]
            if not destination or not defaults[destination] or destination == key then
                return false, "destination", key
            end
            local existing = TC.views[destination]
            if existing then
                for _, item in ipairs(whispers) do
                    if not TC.IsWhisperTab(destination, item) then return false, "destination", key end
                end
            elseif TC.defaultTabs[destination].role == "journal" then
                return false, "destination", key
            end
        end
    end

    local preparing = {}
    for _, key in ipairs(TC.defaultTabOrder) do preparing[#preparing + 1] = key end
    for _, key in ipairs(customKeys) do preparing[#preparing + 1] = key end
    TC.db.tabOrder = preparing
    TC.InitializeTabs()
    if TC.RefreshFilterRouting then TC.RefreshFilterRouting() end
    for _, tab in ipairs(TC.tabs) do
        if not defaults[tab.key] then
            local whispers = viewWhispers(TC.views[tab.key])
            if #whispers > 0 then
                local destination = whisperDestinations and whisperDestinations[tab.key]
                if not destination or not defaults[destination] or not TC.IsWhisperTab(destination, whispers[1]) then
                    return false, "destination", tab.key
                end
                for _, item in ipairs(whispers) do
                    if not TC.IsWhisperTab(destination, item) then return false, "destination", tab.key end
                end
                for _, item in ipairs(whispers) do
                    if not TC.MoveWhisper(item, destination, true) then return false, "move", tab.key end
                end
            end
            archiveTab(tab, TC.views[tab.key])
            removeTabData(tab.key)
        end
    end
    local order = {}
    for _, key in ipairs(TC.defaultTabOrder) do
        TC.db.tabNames[key], TC.db.tabColors[key] = nil, nil
        order[#order + 1] = key
    end
    TC.db.tabOrder = order
    for _, key in ipairs(TC.defaultTabOrder) do
        if TC.db.configuration and TC.db.configuration.tabs and not TC.views[key] then
            TC.db.configuration.tabs[key] = nil
        end
    end
    if TC.db.configuration then TC.db.configuration.version = 0 end
    TC.activeTab = defaults[TC.activeTab] and TC.activeTab or "general"
    TC.activeThread = nil
    TC.RebuildTabNavigation()
    return true
end

function TC.GetArchivedTabCount()
    local count = 0
    for _ in pairs(TC.db and TC.db.archivedTabs or {}) do count = count + 1 end
    return count
end

TC.RefreshTabs = function()
    TC.RebuildTabNavigation()
end

local function showNotice(message)
    if UIErrorsFrame and UIErrorsFrame.AddMessage then
        UIErrorsFrame:AddMessage(message, 1, 0.35, 0.22, 1)
    end
end

local function openColorPicker(owner, current, onChange)
    if ColorPickerFrame and type(ColorPickerFrame.SetupColorPickerAndShow) == "function" then
        local color = copy(current)
        local info = { r = color[1], g = color[2], b = color[3], hasOpacity = false }
        info.swatchFunc = function()
            local r, g, b = ColorPickerFrame:GetColorRGB()
            color = { r, g, b }
            onChange(color)
        end
        info.cancelFunc = function(previous)
            if type(previous) == "table" and type(previous.r) == "number" then
                color = { previous.r, previous.g, previous.b }
            end
            onChange(color)
        end
        ColorPickerFrame:SetupColorPickerAndShow(info)
        return true
    end
    if not MenuUtil or type(MenuUtil.CreateContextMenu) ~= "function" then return false end
    MenuUtil.CreateContextMenu(owner, function(_, menu)
        for _, tab in ipairs(TC.tabs) do
            local candidate = copy(tab.color)
            menu:CreateButton(TC.GetTabTitle(tab), function() onChange(candidate) end)
        end
    end)
    return true
end

function TC.OpenTabColorPicker(owner, tab, onComplete)
    if not tab then return false end
    return openColorPicker(owner, tab.color, function(color)
        TC.SetTabColor(tab, color)
        if onComplete then onComplete(tab) end
    end)
end

function TC.OpenTabEditor(owner, sourceKey, defaultName)
    if not owner then return end
    local source = sourceKey and TC.GetTab(sourceKey)
    local color = copy(source and source.color or { 0.72, 0.58, 0.34 })
    local copyFrom = source and source.key or nil
    local panel = CreateFrame("Frame", nil, UIParent, "TooltipBackdropTemplate")
    panel:SetFrameStrata("FULLSCREEN_DIALOG")
    panel:SetClampedToScreen(true)
    panel:SetSize(360, 238)
    panel:SetPoint("CENTER", owner, "CENTER")
    panel:EnableMouse(true)
    panel:EnableKeyboard(true)
    TC.ApplyBackdrop(panel, "Interface\\Buttons\\WHITE8X8", "Interface\\Tooltips\\UI-Tooltip-Border", 12)
    TC.SetPanelColor(panel, 0.045, 0.051, 0.061, 1)
    TC.SetPanelBorderColor(panel, 0.72, 0.52, 0.22, 1)

    local title = TC.MakeText(panel, "GameFontNormalLarge", source and "Dupliquer un onglet" or "Créer un onglet", 17, TC.colors.goldBright)
    title:SetPoint("TOPLEFT", 13, -12)
    local name = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
    name:SetAutoFocus(true)
    name:SetMaxLetters(40)
    name:SetHeight(26)
    name:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -48)
    name:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -16, -48)
    name:SetText(defaultName or (source and (TC.GetTabTitle(source) .. " (copie)") or ""))
    name:SetScript("OnEscapePressed", function() panel:Hide() end)

    local sourceButton = TC.MakeButton(panel, "Configuration vide", 220, 25)
    sourceButton:SetPoint("TOPLEFT", name, "BOTTOMLEFT", -2, -15)
    local updatePreview
    local function refreshSourceLabel()
        local selected = copyFrom and TC.GetTab(copyFrom)
        sourceButton.label:SetText(selected and ("Copier depuis : " .. TC.GetTabTitle(selected)) or "Configuration vide")
    end
    refreshSourceLabel()
    sourceButton:SetScript("OnClick", function(self)
        MenuUtil.CreateContextMenu(self, function(_, menu)
            menu:CreateRadio("Configuration vide", function() return copyFrom == nil end, function()
                copyFrom = nil; refreshSourceLabel()
            end)
            for _, tab in ipairs(TC.tabs) do
                local key = tab.key
                menu:CreateRadio(TC.GetTabTitle(tab), function() return copyFrom == key end, function()
                    copyFrom = key; color = copy(tab.color); refreshSourceLabel(); updatePreview()
                end)
            end
        end)
    end)

    local preview = panel:CreateTexture(nil, "ARTWORK")
    preview:SetSize(32, 32)
    preview:SetPoint("LEFT", sourceButton, "RIGHT", 12, 0)
    local colorButton = TC.MakeButton(panel, "Couleur…", 90, 25)
    colorButton:SetPoint("LEFT", preview, "RIGHT", 8, 0)
    updatePreview = function()
        preview:SetColorTexture(color[1], color[2], color[3], 1)
    end
    updatePreview()
    colorButton:SetScript("OnClick", function(self)
        if not openColorPicker(self, color, function(nextColor)
            color = copy(nextColor); updatePreview()
        end) then showNotice("Le sélecteur de couleur natif n’est pas disponible.") end
    end)

    local hint = TC.MakeText(panel, "GameFontHighlightSmall",
        "Nom unique, 40 caractères maximum. Les filtres peuvent être vides ou copiés depuis un autre onglet.", 12, TC.colors.muted)
    hint:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -139)
    hint:SetWidth(328)
    hint:SetJustifyH("LEFT")
    hint:SetWordWrap(true)
    local confirm = TC.MakeButton(panel, "Valider", 92, 26, function()
        local clean = validName(name:GetText())
        if not clean then
            showNotice("Ce nom est vide, déjà utilisé ou contient un caractère interdit.")
            name:SetFocus(); name:HighlightText()
            return
        end
        local created = TC.CreateCustomTab(clean, color, copyFrom)
        if not created then
            showNotice("Impossible de créer cet onglet.")
            return
        end
        TC.configSelectedTabKey = created.key
        panel:Hide()
    end)
    confirm:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -16, 13)
    local cancel = TC.MakeButton(panel, "Annuler", 92, 26, function() panel:Hide() end)
    cancel:SetPoint("RIGHT", confirm, "LEFT", -8, 0)
    panel:SetScript("OnShow", function() name:SetFocus(); name:HighlightText() end)
    panel:SetScript("OnKeyDown", function(_, key)
        if key == "ESCAPE" then panel:Hide() end
    end)
    panel:Show()
    return panel
end

StaticPopupDialogs.TCHATCHIMIE_DELETE_TAB = {
    text = "Supprimer l’onglet « %s » ?",
    button1 = ACCEPT, button2 = CANCEL, timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
    OnAccept = function(_, data)
        local ok = TC.DeleteCustomizableTab(data.key, data.destination)
        if not ok then showNotice("La suppression a été annulée : choisis une destination compatible pour les chuchotements.") end
    end,
}

local function confirmDelete(owner, tab, destination)
    StaticPopup_Show("TCHATCHIMIE_DELETE_TAB", TC.GetTabTitle(tab), nil,
        { key = tab.key, destination = destination })
end

function TC.RequestDeleteTab(owner, key)
    local tab = TC.GetTab(key)
    if not tab or #TC.tabs <= 1 then
        showNotice("Le dernier onglet disponible ne peut pas être supprimé.")
        return false
    end
    local whispers = viewWhispers(TC.views[key])
    if #whispers == 0 then confirmDelete(owner, tab, nil); return true end
    local candidates = {}
    for _, destination in ipairs(TC.tabs) do
        if destination.key ~= key then
            local compatible = true
            for _, item in ipairs(whispers) do
                if not TC.IsWhisperTab(destination.key, item) then compatible = false; break end
            end
            if compatible then candidates[#candidates + 1] = destination end
        end
    end
    if #candidates == 0 then
        showNotice("Aucun onglet de destination n’autorise tous ces chuchotements. Active le filtre Chuchotements, puis réessaie.")
        return false
    end
    MenuUtil.CreateContextMenu(owner, function(_, menu)
        menu:CreateTitle("Déplacer les conversations privées avant suppression")
        for _, destination in ipairs(candidates) do
            local target = destination
            menu:CreateButton(TC.GetTabTitle(target), function() confirmDelete(owner, tab, target.key) end)
        end
    end)
    return true
end

local function finishRestore(owner, destinations)
    StaticPopup_Show("TCHATCHIMIE_RESTORE_DEFAULT_TABS", nil, nil, { destinations = destinations })
end

function TC.RequestRestoreDefaultTabs(owner)
    local custom = {}
    for _, tab in ipairs(TC.tabs) do
        local isDefault = TC.defaultTabs[tab.key] ~= nil
        local whispers = not isDefault and viewWhispers(TC.views[tab.key]) or {}
        if #whispers > 0 then custom[#custom + 1] = { tab = tab, items = whispers } end
    end
    if #custom == 0 then finishRestore(owner, {}); return true end
    local defaults = {}
    for _, key in ipairs(TC.defaultTabOrder) do
        local tab = TC.GetTab(key)
        if tab and TC.IsWhisperTab(key) then defaults[#defaults + 1] = tab
        elseif not tab and TC.defaultTabs[key].role ~= "journal" then defaults[#defaults + 1] = TC.defaultTabs[key] end
    end
    if #defaults == 0 then
        showNotice("Aucun onglet par défaut disponible n’accepte les chuchotements. Active d’abord un filtre Chuchotements compatible.")
        return false
    end
    local destinations, index = {}, 1
    local function chooseNext()
        local entry = custom[index]
        if not entry then finishRestore(owner, destinations); return end
        local eligible = {}
        for _, destination in ipairs(defaults) do
            local existing = TC.GetTab(destination.key)
            local compatible = destination.role ~= "journal"
            if existing then
                for _, item in ipairs(entry.items) do
                    if not TC.IsWhisperTab(existing.key, item) then compatible = false; break end
                end
            end
            if compatible then eligible[#eligible + 1] = destination end
        end
        if #eligible == 0 then
            showNotice("Aucun onglet par défaut ne peut recevoir les conversations de « " .. TC.GetTabTitle(entry.tab) .. " ». Aucun filtre n’a été modifié.")
            return
        end
        MenuUtil.CreateContextMenu(owner, function(_, menu)
            menu:CreateTitle("Destination des chuchotements de « " .. TC.GetTabTitle(entry.tab) .. " »")
            for _, destination in ipairs(eligible) do
                local target = destination
                menu:CreateButton(TC.GetTabTitle(target), function()
                    destinations[entry.tab.key] = target.key
                    index = index + 1
                    chooseNext()
                end)
            end
        end)
    end
    chooseNext()
    return true
end

StaticPopupDialogs.TCHATCHIMIE_RESTORE_DEFAULT_TABS = {
    text = "Restaurer les cinq onglets par défaut ? Les onglets personnalisés seront archivés ; leurs historiques et réglages seront conservés. Les conversations privées seront déplacées vers les destinations choisies.",
    button1 = ACCEPT, button2 = CANCEL, timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
    OnAccept = function(_, data)
        local ok = TC.RestoreDefaultTabs(data and data.destinations or {})
        if not ok then showNotice("Restauration annulée : une conversation privée n’a pas de destination compatible.") end
    end,
}

