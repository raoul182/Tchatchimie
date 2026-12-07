local TC = TchatchimieUI

local chatDrafts = TC.chatDrafts or {}
TC.chatDrafts = chatDrafts
TC.draftEditors = TC.draftEditors or {}
TC.draftSyncing = TC.draftSyncing or setmetatable({}, { __mode = "k" })
local chosenDestinations, rejectedDrafts = {}, {}
local sentHistory = {}

function TC.SetChatDraft(key, text, origin)
    if not key then return end
    chatDrafts[key] = text ~= "" and text or nil
    for edit in pairs(TC.draftEditors[key] or {}) do
        if edit ~= origin and (type(edit.HasFocus) ~= "function" or not edit:HasFocus()) then
            TC.draftSyncing[edit] = true
            edit:SetText(chatDrafts[key] or "")
            TC.draftSyncing[edit] = nil
        end
    end
end

local function createComposer(parent, view, fixedThread, options)
    options = options or {}
    local permanentlyReadOnly = options.readOnly == true
    local compose = CreateFrame("Frame", nil, parent)
    compose:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 0, 0)
    compose:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)

    local edit = CreateFrame("EditBox", nil, compose)
    edit:SetAutoFocus(false)
    edit:SetMultiLine(false)
    edit:SetMaxLetters(0)
    if edit.SetHistoryLines and edit.AddHistoryLine then
        edit:SetHistoryLines(32)
        edit:SetAltArrowKeyMode(false)
        for _, line in ipairs(sentHistory) do edit:AddHistoryLine(line) end
    end
    edit:SetFontObject(GameFontHighlight)
    local editFont, _, editFlags = edit:GetFont()
    if editFont then edit:SetFont(editFont, 25, editFlags) end
    edit:SetTextInsets(7, 7, 2, 2)
    TC.ApplyBackdrop(edit, "Interface\\Buttons\\WHITE8X8", "Interface\\Tooltips\\UI-Tooltip-Border", 7)
    TC.SetPanelColor(edit, 0.09, 0.095, 0.105, 0.98)
    TC.SetPanelBorderColor(edit, 0.65, 0.66, 0.69, 1)

    local hint = TC.MakeText(edit, "GameFontDisable", "Écrire un message…", 24, { 0.70, 0.70, 0.73 })
    hint:SetPoint("LEFT", edit, "LEFT", 7, 0)

    local send = CreateFrame("Button", nil, compose)
    send:SetPoint("RIGHT", compose, "RIGHT", 0, 0)
    TC.ApplyBackdrop(send, "Interface\\Buttons\\WHITE8X8", "Interface\\Tooltips\\UI-Tooltip-Border", 7)
    TC.SetPanelColor(send, 0.23, 0.15, 0.035, 1)
    TC.SetPanelBorderColor(send, 1.0, 0.65, 0.12, 1)
    local sendIcon = send:CreateTexture(nil, "ARTWORK")
    sendIcon:SetPoint("LEFT", send, "LEFT", 5, 0)
    sendIcon:SetTexture("Interface\\AddOns\\Tchatchimie\\Textures\\SendPlane.tga")
    local sendText = TC.MakeText(send, "GameFontNormalLarge", "Envoyer", 24, { 0.97, 0.97, 0.98 })
    sendText:SetPoint("LEFT", sendIcon, "RIGHT", 5, 0)
    sendText:SetPoint("RIGHT", send, "RIGHT", -8, 0)
    sendText:SetJustifyH("CENTER")
    sendText:SetWordWrap(false)
    sendText:SetMaxLines(1)
    send:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Envoyer")
        GameTooltip:Show()
        TC.SetPanelColor(self, 0.36, 0.23, 0.05, 1)
    end)
    send:SetScript("OnLeave", function(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        TC.SetPanelColor(self, 0.23, 0.15, 0.035, 1)
    end)

    local selector = TC.MakeButton(compose, "", 44, 24)
    selector:SetPoint("LEFT", compose, "LEFT", 0, 0)
    local selectorIcon = selector:CreateTexture(nil, "ARTWORK")
    selectorIcon:SetSize(16, 16)
    selector.contextIcon = selectorIcon
    selector.label:ClearAllPoints()
    selector.label:SetPoint("LEFT", selector, "LEFT", 4, 0)
    selector.label:SetPoint("RIGHT", selector, "RIGHT", -4, 0)
    selector.label:SetWordWrap(false)
    selector.label:SetMaxLines(1)
    edit:SetPoint("LEFT", selector, "RIGHT", 4, 0)
    edit:SetPoint("RIGHT", send, "LEFT", -4, 0)

    local thread, draftKey, route
    local readOnly
    local function updateWriteAccess()
        local nextReadOnly = permanentlyReadOnly or TC.IsJournalReadOnly(view)
        if readOnly == nextReadOnly then return end
        readOnly = nextReadOnly
        edit:SetEnabled(not readOnly)
        if readOnly then edit:ClearFocus() end
        selector:SetShown(not readOnly)
        send:SetShown(not readOnly)
        edit:ClearAllPoints()
        if readOnly then
            edit:SetPoint("LEFT", compose, "LEFT", 0, 0)
            edit:SetPoint("RIGHT", compose, "RIGHT", 0, 0)
        else
            edit:SetPoint("LEFT", selector, "RIGHT", 4, 0)
            edit:SetPoint("RIGHT", send, "LEFT", -4, 0)
        end
    end
    local function refreshRoute(destinations)
        destinations = destinations or TC.GetChatDestinations(view)
        local selected = draftKey and chosenDestinations[draftKey]
        if selected then
            local valid = false
            for _, entry in ipairs(destinations) do if entry.key == selected then valid = true; break end end
            if not valid then chosenDestinations[draftKey], selected = nil, nil end
        end
        route = TC.ResolveChatDestination(view, thread, selected, destinations)
        local label, icon = TC.GetGroupRoutePresentation(view, route)
        selector.label:SetText(label)
        selectorIcon:SetShown(icon ~= nil)
        if icon then
            selectorIcon:SetTexture(icon)
            selector.label:ClearAllPoints()
            selector.label:SetPoint("LEFT", selectorIcon, "RIGHT", 3, 0)
            selectorIcon:ClearAllPoints()
            selectorIcon:SetPoint("LEFT", selector, "LEFT", 4, 0)
            selector.label:SetPoint("RIGHT", selector, "RIGHT", -4, 0)
        else
            selector.label:ClearAllPoints()
            selector.label:SetPoint("LEFT", selector, "LEFT", 4, 0)
            selector.label:SetPoint("RIGHT", selector, "RIGHT", -4, 0)
        end
    end
    local function report(reason)
        UIErrorsFrame:AddMessage(reason, 1, 0.35, 0.25, 1)
    end
    local function bindDraft(key)
        if draftKey and TC.draftEditors[draftKey] then TC.draftEditors[draftKey][edit] = nil end
        if not key then return end
        if not TC.draftEditors[key] then TC.draftEditors[key] = setmetatable({}, { __mode = "k" }) end
        TC.draftEditors[key][edit] = true
    end
    local function setEditorText(text)
        TC.draftSyncing[edit] = true
        edit:SetText(text or "")
        TC.draftSyncing[edit] = nil
    end
    function compose:SelectThread(item)
        thread = item
        local key = item and item.isWhisper and item.key or view.key .. ":" .. (item and item.key or "")
        if draftKey ~= key then
            bindDraft(nil)
            draftKey = key
            if not chatDrafts[key] and rejectedDrafts[key] then
                chatDrafts[key], rejectedDrafts[key] = rejectedDrafts[key], nil
            end
            bindDraft(key)
            setEditorText(chatDrafts[key] or "")
        elseif not edit:HasFocus() and edit:GetText() ~= (chatDrafts[key] or "") then
            setEditorText(chatDrafts[key] or "")
        end
        if not readOnly then refreshRoute() end
    end
    function compose:RefreshDestination()
        updateWriteAccess()
        if not readOnly and draftKey and self:IsVisible() then refreshRoute() end
    end
    function compose:ChooseWhisper(item)
        chosenDestinations[draftKey] = item.key
        refreshRoute()
        edit:SetFocus()
    end
    function compose:RestoreDraft(key, text)
        if not chatDrafts[key] or chatDrafts[key] == "" then
            TC.SetChatDraft(key, text, edit)
            if draftKey == key then setEditorText(text) end
        else
            rejectedDrafts[key] = text
        end
    end
    local function sendDraft()
        if readOnly or not draftKey then return end
        local text, key = edit:GetText(), draftKey
        refreshRoute()
        local whisper = route and route.kind == "WHISPER" and view.byKey[route.thread]
        local ok, reason = TC.SendChatDraft(text, route, function(errorText)
            if whisper and not whisper.view then return end
            if chatDrafts[key] ~= text then
                local active = TC.composeFrame
                if active then active:RestoreDraft(key, text) else rejectedDrafts[key] = text end
            end
            report(errorText)
        end)
        if not ok then report(reason); return end
        if edit.AddHistoryLine and sentHistory[#sentHistory] ~= text then
            sentHistory[#sentHistory + 1] = text
            if #sentHistory > 32 then table.remove(sentHistory, 1) end
            edit:AddHistoryLine(text)
        end
        edit:SetText("")
        edit:ClearFocus()
    end
    edit:SetScript("OnTextChanged", function(self)
        local text = self:GetText()
        if draftKey and not TC.draftSyncing[self] then TC.SetChatDraft(draftKey, text, self) end
        hint:SetShown(text == "")
    end)
    edit:SetScript("OnEnterPressed", sendDraft)
    edit:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
        if not options.detached then TC.Close() end
    end)
    edit:SetScript("OnHide", function(self) self:ClearFocus() end)
    send:SetScript("OnClick", sendDraft)
    selector:SetScript("OnClick", function(self)
        local destinations = TC.GetChatDestinations(view)
        refreshRoute(destinations)
        if #destinations == 0 then report("Aucune destination disponible dans cet onglet."); return end
        MenuUtil.CreateContextMenu(self, function(_, menu)
            for _, entry in ipairs(destinations) do
                local key, label = entry.key, entry.label
                menu:CreateRadio(label, function() return route and route.key == key end, function()
                    chosenDestinations[draftKey] = key
                    refreshRoute()
                end)
            end
        end)
    end)
    selector:SetScript("OnEnter", function(self)
        refreshRoute()
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        if route then
            local technical = ({ PARTY = "Groupe", RAID = "Raid", INSTANCE_CHAT = "Instance" })[route.kind]
            local contextual = view.role == "group" and TC.GetGroupBehavior().adaptName and TC.groupContext
            GameTooltip:SetText(contextual and ("Contexte : " .. contextual.label) or route.label)
            if technical then GameTooltip:AddLine("Canal réellement utilisé : " .. technical, 0.85, 0.85, 0.85, true) end
        else
            GameTooltip:SetText("Choisir une destination")
        end
        GameTooltip:Show()
    end)
    selector:SetScript("OnLeave", function(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    updateWriteAccess()
    hint:SetPoint("RIGHT", edit, "RIGHT", -7, 0)
    hint:SetJustifyH("LEFT")
    hint:SetWordWrap(false)
    function compose:Layout(width, height)
        local fontSize = TC.AppearanceValue("input")
        local selectorWidth = math.min(116, math.max(40, math.floor(width * 0.23)))
        local iconSize = math.min(19, height - 8)
        TC.SetFontSize(sendText, math.min(17, fontSize))
        local labelWidth = math.ceil(sendText:GetUnboundedStringWidth())
        local fullButtonWidth = iconSize + labelWidth + 18
        local compact = width - selectorWidth - fullButtonWidth - 8 < math.max(98, fontSize * 6)
        local buttonWidth = compact and 27 or fullButtonWidth
        self:SetHeight(height)
        selector:SetSize(selectorWidth, height - 4)
        send:SetSize(buttonWidth, height - 4)
        edit:SetHeight(height - 4)
        sendText:SetShown(not compact)
        sendIcon:ClearAllPoints()
        if compact then sendIcon:SetPoint("CENTER") else sendIcon:SetPoint("LEFT", send, "LEFT", 5, 0) end
        sendIcon:SetSize(iconSize, iconSize)
        TC.SetFontSize(edit, fontSize)
        TC.SetFontSize(hint, fontSize)
        TC.SetFontSize(selector.label, math.min(14, fontSize))
        local inputWidth = width - selectorWidth - buttonWidth - 8
        hint:SetText(readOnly and (options.readOnlyHint or "Journal en lecture seule")
            or (inputWidth < fontSize * 11 and "Écrire…" or "Écrire un message…"))
    end

    if not options.detached then TC.editBox = edit end
    if fixedThread then compose:SelectThread(fixedThread) end
    return compose
end

TC.CreateComposer = createComposer

local function discardFrame()
    if TC.ReleaseNotificationMedallions then
        TC.ReleaseNotificationMedallions(TC.medallion)
    elseif TC.medallion then
            TC.medallion:Hide()
            TC.medallion:SetParent(nil)
    end
    TC.medallion = nil
    if TC.frame then
        TC.frame:Hide()
        TC.frame:UnregisterAllEvents()
        TC.frame:SetParent(nil)
        TC.frame = nil
    end
end

function TC.PreserveConfigurationFrames(oldFrame, newFrame)
    if not oldFrame or not newFrame then return end
    local configuration = oldFrame and oldFrame.configuration
    local iconPicker = oldFrame and oldFrame.threadIconPicker
    local configurationWasShown = configuration and configuration:IsShown()
    local pickerWasShown = iconPicker and iconPicker:IsShown()
    if configuration then
        configuration:SetParent(newFrame)
        newFrame.configuration = configuration
        if configuration.RefreshNavigationState then configuration:RefreshNavigationState() end
        if configurationWasShown then configuration:Show() end
    end
    if iconPicker then
        iconPicker:SetParent(newFrame)
        newFrame.threadIconPicker = iconPicker
        if pickerWasShown then iconPicker:Show() end
    end
end

function TC.RebuildFrame(preserveUnread)
    local oldFrame = TC.frame
    discardFrame()
    TC.Open(preserveUnread)
    TC.PreserveConfigurationFrames(oldFrame, TC.frame)
end

function TC.FocusPlayerWhisper(name, guid)
    local item = TC.GetWhisperThread(name, guid)
    if not TC.IsThreadEnabled(item.view, item) then return false end
    local sameTab = TC.activeTab == item.view.key
    TC.activeTab = item.view.key
    TC.activeThread = TC.IsIndependent(item.view, item) and item.key or nil
    if sameTab then
        if not TC.Open() then return false end
        TC.SelectThread(item, true)
    else
        TC.RebuildFrame()
    end
    if not TC.ready then return false end
    TC.composeFrame:ChooseWhisper(item)
    return true
end

function TC.OnWhisperDeleted(view, item)
    TC.SetChatDraft(item.key, "")
    rejectedDrafts[item.key] = nil
    for key, destination in pairs(chosenDestinations) do
        if destination == item.key or key == item.key then chosenDestinations[key] = nil end
    end
    if TC.activeView == view and TC.frame then
        local shown = TC.frame:IsShown()
        if TC.activeThread == item.key then TC.activeThread = nil end
        if shown then
            TC.RebuildFrame(true)
        else
            TC.needsRebuild = true
        end
    elseif TC.RefreshUnread then
        TC.RefreshUnread(view)
    end
end

function TC.Build()
    if TC.needsRebuild then
        discardFrame()
        TC.needsRebuild = nil
    end
    if TC.frame then return end

    if type(TC.tabs) ~= "table" or #TC.tabs == 0 then
        error("Données de navigation indisponibles : TC.tabs n’a pas été chargé. Vérifiez ChatViews.lua, puis utilisez /reload et réessayez.")
    end
    if type(TC.views) ~= "table" then
        error("Données de navigation indisponibles : TC.views n’a pas été chargé. Vérifiez ChatViews.lua, puis utilisez /reload et réessayez.")
    end
    for index, tab in ipairs(TC.tabs) do
        if type(tab) ~= "table" or type(tab.key) ~= "string" or type(tab.title) ~= "string" then
            error("Données de navigation invalides : onglet " .. tostring(index) .. " incomplet dans ChatViews.lua.")
        end
        local tabView = TC.views[tab.key]
        if type(tabView) ~= "table" then
            error("Données de navigation incomplètes : vue manquante pour l’onglet '" .. tab.key .. "' dans ChatViews.lua.")
        end
        if type(tabView.threads) ~= "table" or type(tabView.messages) ~= "table" then
            error("Données de navigation incomplètes : fils ou messages absents pour l’onglet '" .. tab.key .. "' dans ChatViews.lua.")
        end
    end

    local activeTab
    for _, tab in ipairs(TC.tabs) do
        if tab.key == TC.activeTab then activeTab = tab; break end
    end
    activeTab = activeTab or TC.tabs[1]
    local view = TC.views[activeTab.key]
    if view.role ~= "journal" then TC.lastWritableTab = view.key end
    TC.activeView = view
    TC.activeTabColor = activeTab.color

    local frame = CreateFrame("Frame", nil, UIParent, "TooltipBackdropTemplate")
    TC.frame = frame
    frame:Hide()

    _G.TchatchimieEscapeFrame = frame
    if type(UISpecialFrames) == "table" then
        local registered = false
        for _, name in ipairs(UISpecialFrames) do
            if name == "TchatchimieEscapeFrame" then
                registered = true
                break
            end
        end
        if not registered then
            table.insert(UISpecialFrames, "TchatchimieEscapeFrame")
        end
    end

    frame:SetFrameStrata("DIALOG")
    frame:EnableMouse(true)
    frame:SetAlpha(1)
    local saved, fit = TC.SetupWindowGeometry(frame)
    local metrics = TC.GetWindowLayout(frame:GetWidth(), frame:GetHeight(), saved.split)
    local solid = frame:CreateTexture(nil, "BACKGROUND")
    solid:SetTexture("Interface\\Buttons\\WHITE8X8")
    solid:SetVertexColor(0.045, 0.051, 0.061, 1)
    solid:SetAllPoints(frame)

    local leftPaneBackground = frame:CreateTexture(nil, "BACKGROUND")
    leftPaneBackground:SetTexture("Interface\\Buttons\\WHITE8X8")
    leftPaneBackground:SetVertexColor(0.034, 0.041, 0.052, 1)

    local function frameEdge(startPoint, endPoint, startX, startY, endX, endY, vertical)
        local edge = frame:CreateTexture(nil, "BORDER")
        edge:SetColorTexture(0.68, 0.49, 0.23, 1)
        edge:SetPoint(startPoint, frame, startPoint, startX, startY)
        edge:SetPoint(endPoint, frame, endPoint, endX, endY)
        if vertical then edge:SetWidth(1) else edge:SetHeight(1) end
    end
    frameEdge("TOPLEFT", "TOPRIGHT", 2, -2, -2, -2)
    frameEdge("BOTTOMLEFT", "BOTTOMRIGHT", 2, 2, -2, 2)
    frameEdge("TOPLEFT", "BOTTOMLEFT", 2, -2, 2, 2, true)
    frameEdge("TOPRIGHT", "BOTTOMRIGHT", -2, -2, -2, 2, true)

    local header = CreateFrame("Frame", nil, frame)
    header:SetAllPoints(frame)
    local topRule = TC.MakeLine(header, { 0.52, 0.45, 0.35 }, 2)
    topRule:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -40)
    topRule:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -12, -40)

    local title = TC.MakeText(header, "GameFontNormal", "RÉCEPTION DU CHAT", 15, { 0.82, 0.63, 0.25 })

    local pin = TC.MakeButton(header, "", 28, 28)
    pin:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -48, -8)
    local pinHead = pin:CreateTexture(nil, "ARTWORK")
    pinHead:SetSize(12, 12)
    pinHead:SetPoint("TOP", pin, "TOP", 0, -6)
    pinHead:SetTexture("Interface\\Buttons\\WHITE8X8")
    pinHead:SetVertexColor(0.82, 0.83, 0.86, 1)
    pinHead:SetRotation(0.785)
    local pinStem = pin:CreateTexture(nil, "ARTWORK")
    pinStem:SetSize(3, 11)
    pinStem:SetPoint("TOP", pinHead, "BOTTOM", 0, 0)
    pinStem:SetTexture("Interface\\Buttons\\WHITE8X8")
    pinStem:SetVertexColor(0.82, 0.83, 0.86, 1)
    pinStem:SetRotation(0.52)
    local close = TC.MakeButton(header, "X", 28, 28, function() frame:Hide() end)
    close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -11, -8)
    close.label:SetTextColor(1, 0.25, 0.08)

    local dragBar = CreateFrame("Frame", nil, header)
    dragBar:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -9)
    dragBar:SetPoint("BOTTOMRIGHT", pin, "BOTTOMLEFT", -4, 0)

    title:SetPoint("LEFT", dragBar, "LEFT", 3, 0)
    title:SetPoint("RIGHT", dragBar, "RIGHT", -3, 0)
    title:SetJustifyH("CENTER")
    title:SetWordWrap(false)
    title:SetMaxLines(1)

    local left = CreateFrame("Frame", nil, frame)
    local sidebar = TC.BuildSidebar(left, metrics.left - 16, metrics.contentHeight, view)
    TC.sidebar = sidebar

    local divider = frame:CreateTexture(nil, "ARTWORK")
    divider:SetColorTexture(0.55, 0.33, 0.11, 1)
    divider:SetWidth(5)
    local dividerHighlight = frame:CreateTexture(nil, "OVERLAY")
    dividerHighlight:SetColorTexture(1.0, 0.76, 0.31, 0.95)
    dividerHighlight:SetWidth(1)
    dividerHighlight:SetPoint("TOP", divider, "TOP", 0, 0)
    dividerHighlight:SetPoint("BOTTOM", divider, "BOTTOM", 0, 0)
    local splitter = CreateFrame("Frame", nil, frame)
    splitter:SetWidth(18)
    splitter:SetPoint("TOP", divider, "TOP")
    splitter:SetPoint("BOTTOM", divider, "BOTTOM")
    local grip = splitter:CreateTexture(nil, "OVERLAY")
    grip:SetSize(30, 24)
    grip:SetPoint("CENTER")
    grip:SetTexture("Interface\\AddOns\\Tchatchimie\\Textures\\SplitterHandle.tga")

    local right = CreateFrame("Frame", nil, frame)

    local compose = createComposer(right, view)
    TC.composeFrame = compose
    local conversationWidth
    TC.SelectThread = function(thread, refresh)
        if not TC.IsIndependent(view, thread) or not TC.IsThreadEnabled(view, thread) then thread = nil end
        local key = thread and thread.key
        if not refresh and TC.activeThread == key then
            TC.messageScroll:Present(true)
            return
        end
        TC.activeThread = key
        compose:SelectThread(thread)
        for _, row in ipairs(TC.sidebarRows) do
            row.bg:SetColorTexture(0.58, 0.35, 0.06, row.key == key and 0.18 or 0)
        end
        for _, oldFrame in ipairs(TC.conversationFrames or {}) do
            oldFrame:Hide()
            oldFrame:SetParent(nil)
        end
        conversationWidth = metrics.rightWidth
        TC.messageScroll = TC.BuildConversation(right, conversationWidth, metrics.messageHeight, view, activeTab.color, thread)
        TC.messageScroll:ClearAllPoints()
        TC.messageScroll:SetPoint("TOPLEFT", right, "TOPLEFT", 0, -27)
        TC.messageScroll:SetPoint("BOTTOMRIGHT", compose, "TOPRIGHT", 0, 3)
        if frame:IsVisible() then TC.messageScroll:Present(true) end
    end
    TC.OnChatMessage = function(updatedView)
        if updatedView == view and frame:IsShown() then
            TC.sidebar:AppendThreads()
            TC.messageScroll:AppendMessages()
        end
    end

    local bar = TC.BuildBottomBar(frame)
    TC.OnFiltersChanged = function(changedView)
        if changedView and changedView ~= view then
            if frame:IsVisible() then bar:RefreshUnread(changedView) end
            return
        end
        sidebar:ResetThreads()
        TC.SelectThread(view.byKey[TC.activeThread], true)
        compose:RefreshDestination()
        compose:Layout(metrics.rightWidth, metrics.composer)
        bar:RefreshUnread()
    end
    TC.RefreshUnread = function(updatedView)
        if TC.RefreshNotificationMedallions then TC.RefreshNotificationMedallions() end
        if not frame:IsVisible() then return end
        if updatedView == view then sidebar:RefreshUnread() end
        bar:RefreshUnread(updatedView)
    end
    frame:SetScript("OnShow", function()
        bar:RefreshUnread()
        sidebar:AppendThreads()
        sidebar:RefreshUnread()
        if TC.RefreshNotificationMedallions then TC.RefreshNotificationMedallions() end
    end)
    frame:SetScript("OnHide", function()
        if TC.RefreshNotificationMedallions then TC.RefreshNotificationMedallions() end
    end)

    local logo = CreateFrame("Button", nil, UIParent)
    TC.medallion = logo
    logo:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 10)
    logo:SetFrameStrata("DIALOG")
    logo:SetFrameLevel(TC.bottomBar:GetFrameLevel() + 8)
    TC.AttachMedallionDrag(logo, frame, fit)
    local fill = logo:CreateTexture(nil, "BACKGROUND")
    fill:SetAllPoints(logo)
    fill:SetTexture("Interface\\AddOns\\Tchatchimie\\Textures\\MedallionTint.tga")
    fill:SetVertexColor(activeTab.color[1], activeTab.color[2], activeTab.color[3], 1)
    local relief = logo:CreateTexture(nil, "ARTWORK")
    relief:SetAllPoints(logo)
    relief:SetTexCoord(4/256, 252/256, 4/256, 252/256)
    relief:SetTexture("Interface\\AddOns\\Tchatchimie\\Textures\\MedallionDisc.tga")
    local emblem = logo:CreateTexture(nil, "OVERLAY")
    emblem:SetAllPoints(logo)
    emblem:SetTexCoord(4/256, 252/256, 4/256, 252/256)
    emblem:SetTexture("Interface\\AddOns\\Tchatchimie\\Textures\\MedallionLetter.tga")
    if TC.BindNotificationLogoArtwork then
        TC.BindNotificationLogoArtwork(logo, fill, relief, emblem)
    end

    local ribbon = CreateFrame("Frame", nil, frame)
    ribbon:SetPoint("BOTTOMLEFT", TC.bottomBar, "BOTTOMLEFT", 0, 0)
    ribbon:SetFrameLevel(logo:GetFrameLevel() - 1)
    ribbon:EnableMouse(false)
    local curveAccent = ribbon:CreateTexture(nil, "OVERLAY")
    curveAccent:SetPoint("BOTTOMLEFT", ribbon, "BOTTOMLEFT", 0, 0)
    curveAccent:SetTexture("Interface\\AddOns\\Tchatchimie\\Textures\\ActiveCurveAccent.tga")
    curveAccent:SetVertexColor(activeTab.color[1], activeTab.color[2], activeTab.color[3], 1)
    local glowLine = ribbon:CreateTexture(nil, "OVERLAY")
    glowLine:SetPoint("BOTTOMRIGHT", ribbon, "BOTTOMRIGHT", 0, 0)
    glowLine:SetTexture("Interface\\AddOns\\Tchatchimie\\Textures\\ActiveTabGlowLine.tga")
    glowLine:SetVertexColor(activeTab.color[1], activeTab.color[2], activeTab.color[3], 1)

    local lastWidth, lastHeight, lastSplit, lastLocked, lastAppearanceScale
    local function layout(reflow, inputChanged)
        local width, height = frame:GetWidth(), frame:GetHeight()
        local appearanceScale = TC.AppearanceScale and TC.AppearanceScale() or 1
        local scaleChanged = appearanceScale ~= lastAppearanceScale
        if inputChanged or width ~= lastWidth or height ~= lastHeight or saved.split ~= lastSplit
            or TC.locked ~= lastLocked or scaleChanged then
            lastWidth, lastHeight, lastSplit, lastLocked = width, height, saved.split, TC.locked
            lastAppearanceScale = appearanceScale
            header:SetShown(not TC.locked)
            metrics = TC.GetWindowLayout(width, height, saved.split)
            local leftWidth, bottom, top = metrics.left, metrics.bottom, metrics.top

            left:ClearAllPoints()
            left:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, -top)
            left:SetSize(leftWidth - 16, metrics.contentHeight)
            sidebar:Layout(leftWidth - 16, metrics.contentHeight, scaleChanged)
            leftPaneBackground:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, -top)
            leftPaneBackground:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", leftWidth, bottom)
            divider:ClearAllPoints()
            divider:SetPoint("TOP", frame, "TOPLEFT", leftWidth, -top)
            divider:SetPoint("BOTTOM", frame, "BOTTOMLEFT", leftWidth, bottom)

            right:SetPoint("TOPLEFT", frame, "TOPLEFT", leftWidth + 10, -top)
            right:SetSize(metrics.rightWidth, metrics.contentHeight)
            compose:Layout(metrics.rightWidth, metrics.composer)
            bar:Layout(metrics)

            local size = metrics.tabHeight
            logo:SetSize(size, size)
            if TC.SetNotificationMedallionSize then TC.SetNotificationMedallionSize(size) end
            ribbon:SetSize(leftWidth, size)
            local curveWidth = math.min(leftWidth, size * 2)
            curveAccent:SetSize(curveWidth, size * 2)
            curveAccent:SetTexCoord(0, curveWidth / (size * 2), 0, 1)
            glowLine:SetPoint("TOPLEFT", ribbon, "TOPLEFT", size * 2, 0)
            glowLine:SetShown(leftWidth > size * 2)

            if conversationWidth and TC.messageScroll then
                TC.messageScroll:Present()
            end
        end
        if not conversationWidth then
            TC.SelectThread(view.byKey[TC.activeThread], true)
        elseif reflow and conversationWidth ~= metrics.rightWidth then
            conversationWidth = metrics.rightWidth
            TC.messageScroll:Reflow(conversationWidth)
        elseif scaleChanged and TC.messageScroll then
            TC.messageScroll:Reflow(conversationWidth)
        end
    end

    TC.ApplyAppearance = function(key)
        if not key or key == "input" or key == "autoScale" then layout(true, true) end
        if not key or key == "autoScale" or key == "sidebar" or key == "sidebarGap" or key == "category" then
            sidebar:Layout(metrics.left - 16, metrics.contentHeight, true)
        end
        if not key or key == "autoScale" or key == "tab" or key == "counter" then
            bar:ApplyFonts()
            TC.SetFontSize(TC.messageScroll.title, math.min(20, TC.AppearanceValue("tab")))
        end
        if not key or key == "autoScale" or key == "message" or key == "identity" or key == "messageGap" or key == "characterGap"
            or key == "bubblePadding" or key == "bubblePaddingVertical" or key == "bubbleOpacity"
            or key == "bubbleBorder" or key == "boldNames" then
            TC.messageScroll:Reflow(conversationWidth)
        end
    end
    layout(true)
    if TC.SetupNotificationMedallions then TC.SetupNotificationMedallions(logo, metrics.tabHeight, fit) end
    TC.AttachWindowControls(frame, dragBar, splitter, saved, fit, layout, function() bar:UpdateLock() end)
    frame:Hide()
end


-- Observe world clicks without intercepting game input.
local worldClickListener = CreateFrame("Frame")
local worldClickSupported = pcall(
    worldClickListener.RegisterEvent,
    worldClickListener,
    "GLOBAL_MOUSE_DOWN"
)

if worldClickSupported then
    worldClickListener:SetScript("OnEvent", function(_, _, button)
        if not TC.ready or not TC.frame
            or not TC.frame:IsShown() then return end
        if TC.medallion and TC.medallion:IsMouseOver() then return end

        if button ~= "LeftButton" then return end

        if type(GetMouseFoci) == "function" then
            local ok, foci = pcall(GetMouseFoci)
            if ok and type(foci) == "table" then
                local focus = foci[1]
                if focus == WorldFrame or focus == nil then
                    TC.Close()
                end
            end
        elseif type(GetMouseFocus) == "function" then
            local ok, focus = pcall(GetMouseFocus)
            if ok and focus == WorldFrame then
                TC.Close()
            end
        end
    end)
end
