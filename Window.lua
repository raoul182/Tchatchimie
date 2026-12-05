local TC = TchatchimieUI

local function createComposer(parent)
    local compose = CreateFrame("Frame", nil, parent)
    compose:SetHeight(88)
    compose:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 0, 0)
    compose:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)

    local edit = CreateFrame("EditBox", nil, compose)
    edit:SetAutoFocus(false)
    edit:SetMultiLine(false)
    edit:SetMaxLetters(255)
    edit:SetHeight(70)
    edit:SetPoint("LEFT", compose, "LEFT", 0, 0)
    edit:SetPoint("RIGHT", compose, "RIGHT", -178, 0)
    edit:SetFontObject(GameFontHighlight)
    local editFont, _, editFlags = edit:GetFont()
    if editFont then edit:SetFont(editFont, 25, editFlags) end
    edit:SetTextInsets(18, 16, 8, 8)
    TC.ApplyBackdrop(edit, "Interface\\Buttons\\WHITE8X8", "Interface\\Tooltips\\UI-Tooltip-Border", 13)
    TC.SetPanelColor(edit, 0.09, 0.095, 0.105, 0.98)
    TC.SetPanelBorderColor(edit, 0.65, 0.66, 0.69, 1)

    local hint = TC.MakeText(edit, "GameFontDisable", "Écrire un message…", 24, { 0.70, 0.70, 0.73 })
    hint:SetPoint("LEFT", edit, "LEFT", 18, 0)
    edit:SetScript("OnTextChanged", function(self)
        hint:SetShown(self:GetText() == "")
    end)

    local send = CreateFrame("Button", nil, compose)
    send:SetSize(170, 76)
    send:SetPoint("RIGHT", compose, "RIGHT", 0, 0)
    TC.ApplyBackdrop(send, "Interface\\Buttons\\WHITE8X8", "Interface\\Tooltips\\UI-Tooltip-Border", 14)
    TC.SetPanelColor(send, 0.23, 0.15, 0.035, 1)
    TC.SetPanelBorderColor(send, 1.0, 0.65, 0.12, 1)
    local sendIcon = send:CreateTexture(nil, "ARTWORK")
    sendIcon:SetSize(42, 42)
    sendIcon:SetPoint("LEFT", send, "LEFT", 11, 0)
    sendIcon:SetTexture("Interface\\AddOns\\Tchatchimie\\Textures\\SendPlane.tga")
    local sendText = TC.MakeText(send, "GameFontNormalLarge", "Envoyer", 24, { 0.97, 0.97, 0.98 })
    sendText:SetPoint("LEFT", sendIcon, "RIGHT", 5, 0)
    sendText:SetPoint("RIGHT", send, "RIGHT", -8, 0)
    sendText:SetJustifyH("CENTER")
    send:SetScript("OnClick", function()
        TC.demoNotice:SetText("Aperçu uniquement — aucun message n’est envoyé.")
    end)
    send:SetScript("OnEnter", function(self)
        TC.SetPanelColor(self, 0.36, 0.23, 0.05, 1)
    end)
    send:SetScript("OnLeave", function(self)
        TC.SetPanelColor(self, 0.23, 0.15, 0.035, 1)
    end)

    TC.editBox = edit
    return compose
end

function TC.RebuildFrame()
    if TC.frame then
        TC.frame:Hide()
        TC.frame:SetParent(nil)
        TC.frame = nil
    end
    TC.Build()
    TC.frame:Show()
end

function TC.Build()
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
    TC.activeView = view
    TC.activeTabColor = activeTab.color

    local frame = CreateFrame("Frame", "TchatchimieRefonteFrame", UIParent, "TooltipBackdropTemplate")
    TC.frame = frame
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self) if not TC.locked then self:StartMoving() end end)
    frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    frame:SetAlpha(1)
    frame:SetSize(UIParent:GetWidth() * 0.86, UIParent:GetHeight() * 0.88)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    TC.ApplyBackdrop(frame, "Interface\\DialogFrame\\UI-DialogBox-Background", "Interface\\DialogFrame\\UI-DialogBox-Border", 34, { left = 12, right = 12, top = 12, bottom = 12 })
    TC.SetPanelColor(frame, 0.045, 0.051, 0.061, 1)
    TC.SetPanelBorderColor(frame, 1.0, 0.69, 0.20, 1)

    local innerTop = TC.MakeLine(frame, { 0.68, 0.47, 0.19 }, 2)
    innerTop:SetPoint("TOPLEFT", frame, "TOPLEFT", 20, -8)
    innerTop:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -20, -8)
    local innerBottom = TC.MakeLine(frame, { 0.68, 0.47, 0.19 }, 2)
    innerBottom:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 20, 8)
    innerBottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -20, 8)
    local innerLeft = TC.MakeLine(frame, { 0.48, 0.33, 0.14 }, 2)
    innerLeft:SetPoint("TOPLEFT", innerTop, "BOTTOMLEFT", 0, 0)
    innerLeft:SetPoint("BOTTOMLEFT", innerBottom, "TOPLEFT", 0, 0)
    local innerRight = TC.MakeLine(frame, { 0.48, 0.33, 0.14 }, 2)
    innerRight:SetPoint("TOPRIGHT", innerTop, "BOTTOMRIGHT", 0, 0)
    innerRight:SetPoint("BOTTOMRIGHT", innerBottom, "TOPRIGHT", 0, 0)

    local solid = frame:CreateTexture(nil, "BACKGROUND")
    solid:SetTexture("Interface\\Buttons\\WHITE8X8")
    solid:SetVertexColor(0.045, 0.051, 0.061, 1)
    solid:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -17)
    solid:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -18, 17)

    local leftPaneBackground = frame:CreateTexture(nil, "BACKGROUND")
    leftPaneBackground:SetTexture("Interface\\Buttons\\WHITE8X8")
    leftPaneBackground:SetVertexColor(0.034, 0.041, 0.052, 1)
    leftPaneBackground:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -50)
    leftPaneBackground:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", frame:GetWidth() * 0.285 + 11, 92)

    local cornerPaths = {
        { "TL", "TOPLEFT", 5, -5 }, { "TR", "TOPRIGHT", -5, -5 },
        { "BL", "BOTTOMLEFT", 5, 5 }, { "BR", "BOTTOMRIGHT", -5, 5 },
    }
    for _, corner in ipairs(cornerPaths) do
        local art = frame:CreateTexture(nil, "BORDER")
        art:SetSize(48, 48)
        art:SetPoint(corner[2], frame, corner[2], corner[3], corner[4])
        art:SetTexture("Interface\\AddOns\\Tchatchimie\\Textures\\FrameCorner-" .. corner[1] .. ".tga")
    end

    local topRule = TC.MakeLine(frame, { 0.52, 0.45, 0.35 }, 2)
    topRule:SetPoint("TOPLEFT", frame, "TOPLEFT", 28, -56)
    topRule:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -28, -56)

    local demo = TC.MakeText(frame, "GameFontNormal", "RÉCEPTION DU CHAT", 15, { 0.82, 0.63, 0.25 })
    demo:SetPoint("TOP", frame, "TOP", 0, -29)

    local pin = TC.MakeButton(frame, "", 40, 36, function()
        TC.demoNotice:SetText("Aperçu graphique — épinglage à venir.")
    end)
    pin:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -82, -12)
    local pinHead = pin:CreateTexture(nil, "ARTWORK")
    pinHead:SetSize(12, 12)
    pinHead:SetPoint("TOP", pin, "TOP", 0, -6)
    pinHead:SetTexture("Interface\\Buttons\\WHITE8X8")
    pinHead:SetVertexColor(0.82, 0.83, 0.86, 1)
    pinHead:SetRotation(0.785)
    local pinStem = pin:CreateTexture(nil, "ARTWORK")
    pinStem:SetSize(4, 17)
    pinStem:SetPoint("TOP", pinHead, "BOTTOM", 0, 0)
    pinStem:SetTexture("Interface\\Buttons\\WHITE8X8")
    pinStem:SetVertexColor(0.82, 0.83, 0.86, 1)
    pinStem:SetRotation(0.52)
    local close = TC.MakeButton(frame, "X", 42, 42, function() frame:Hide() end)
    close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -13, -10)
    close.label:SetTextColor(1, 0.25, 0.08)

    local fullWidth = frame:GetWidth() - 8
    local leftWidth = fullWidth * 0.285
    local topOffset = -64
    local bottomOffset = 93
    local contentHeight = frame:GetHeight() + topOffset - bottomOffset

    local left = CreateFrame("Frame", nil, frame)
    left:SetPoint("TOPLEFT", frame, "TOPLEFT", 25, topOffset)
    left:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 25, bottomOffset)
    left:SetWidth(leftWidth - 25)
    TC.sidebar = TC.BuildSidebar(left, leftWidth - 10, contentHeight, view.threads)

    local divider = frame:CreateTexture(nil, "ARTWORK")
    divider:SetColorTexture(0.55, 0.33, 0.11, 1)
    divider:SetWidth(5)
    divider:SetPoint("TOP", frame, "TOPLEFT", leftWidth, topOffset - 2)
    divider:SetPoint("BOTTOM", frame, "BOTTOMLEFT", leftWidth, bottomOffset + 3)
    local dividerHighlight = frame:CreateTexture(nil, "OVERLAY")
    dividerHighlight:SetColorTexture(1.0, 0.76, 0.31, 0.95)
    dividerHighlight:SetWidth(1)
    dividerHighlight:SetPoint("TOP", divider, "TOP", 0, 0)
    dividerHighlight:SetPoint("BOTTOM", divider, "BOTTOM", 0, 0)
    local splitter = frame:CreateTexture(nil, "OVERLAY")
    splitter:SetSize(72, 36)
    splitter:SetPoint("CENTER", divider, "CENTER", 0, 0)
    splitter:SetTexture("Interface\\AddOns\\Tchatchimie\\Textures\\SplitterHandle.tga")

    local right = CreateFrame("Frame", nil, frame)
    right:SetPoint("TOPLEFT", frame, "TOPLEFT", leftWidth + 25, topOffset)
    right:SetSize(frame:GetWidth() - leftWidth - 66, contentHeight)

    local compose = createComposer(right)
    TC.composeFrame = compose
    TC.RefreshConversation = function(thread)
        for _, oldFrame in ipairs(TC.conversationFrames or {}) do
            oldFrame:Hide()
            oldFrame:SetParent(nil)
        end
        local conversationView = {
            title = thread and thread.title or view.title,
            messages = thread and thread.messages or view.messages,
        }
        TC.messageScroll = TC.BuildConversation(right, right:GetWidth(), contentHeight - 98, conversationView, activeTab.color)
        TC.messageScroll:ClearAllPoints()
        TC.messageScroll:SetPoint("TOPLEFT", right, "TOPLEFT", 0, -54)
        TC.messageScroll:SetPoint("BOTTOMRIGHT", compose, "TOPRIGHT", 0, 7)
    end
    local selectedThread
    for _, item in ipairs(view.threads) do
        if item.key == TC.activeThread then selectedThread = item; break end
    end
    TC.RefreshConversation(selectedThread)
    TC.OnChatMessage = function(updatedView)
        if updatedView == view and frame:IsShown() then
            TC.messageScroll:AppendMessages()
        end
    end

    TC.demoNotice = TC.MakeText(frame, "GameFontDisableSmall", "", 12, TC.colors.muted)
    TC.demoNotice:SetPoint("BOTTOM", frame, "BOTTOM", 0, 85)

    -- Keep this width tied to the selected bottom tab's left edge.
    TC.leftColumnWidth = leftWidth
    TC.BuildBottomBar(frame, leftWidth, fullWidth)

    local logo = CreateFrame("Frame", nil, frame)
    local medallionSize = TC.medallionSize or TC.tabHeight or 78
    logo:SetSize(medallionSize, medallionSize)
    logo:SetPoint("BOTTOMLEFT", TC.bottomBar, "BOTTOMLEFT", 0, 0)
    logo:SetFrameLevel(TC.bottomBar:GetFrameLevel() + 8)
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

    local ribbon = CreateFrame("Frame", nil, frame)
    ribbon:SetPoint("BOTTOMLEFT", TC.bottomBar, "BOTTOMLEFT", 0, 0)
    ribbon:SetSize(TC.leftColumnWidth or leftWidth, medallionSize)
    ribbon:SetFrameLevel(logo:GetFrameLevel() - 1)
    ribbon:EnableMouse(false)
    local curveAccent = ribbon:CreateTexture(nil, "OVERLAY")
    local curveWidth = math.min(leftWidth, medallionSize * 2)
    curveAccent:SetSize(curveWidth, medallionSize * 2)
    curveAccent:SetTexCoord(0, curveWidth / (medallionSize * 2), 0, 1)
    curveAccent:SetPoint("BOTTOMLEFT", ribbon, "BOTTOMLEFT", 0, 0)
    curveAccent:SetTexture("Interface\\AddOns\\Tchatchimie\\Textures\\ActiveCurveAccent.tga")
    curveAccent:SetVertexColor(activeTab.color[1], activeTab.color[2], activeTab.color[3], 1)
    if leftWidth > medallionSize * 2 then
        local glowLine = ribbon:CreateTexture(nil, "OVERLAY")
        glowLine:SetPoint("TOPLEFT", ribbon, "TOPLEFT", medallionSize * 2, 0)
        glowLine:SetPoint("BOTTOMRIGHT", ribbon, "BOTTOMRIGHT", 0, 0)
        glowLine:SetTexture("Interface\\AddOns\\Tchatchimie\\Textures\\ActiveTabGlowLine.tga")
        glowLine:SetVertexColor(activeTab.color[1], activeTab.color[2], activeTab.color[3], 1)
    end

    frame:Hide()
end
