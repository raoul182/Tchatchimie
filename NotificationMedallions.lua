local TC = TchatchimieUI

local state = { buttons = {}, startKey = nil, size = 48 }
TC.notificationMedallionState = state

local function clamp(value, minimum, maximum)
    return math.max(minimum, math.min(value, maximum))
end

local function createArt(button, color)
    local fill = button:CreateTexture(nil, "BACKGROUND")
    fill:SetAllPoints(button)
    fill:SetTexture("Interface\\AddOns\\Tchatchimie\\Textures\\MedallionTint.tga")
    fill:SetVertexColor(color[1], color[2], color[3], 1)

    local disc = button:CreateTexture(nil, "ARTWORK")
    disc:SetAllPoints(button)
    disc:SetTexCoord(4/256, 252/256, 4/256, 252/256)
    disc:SetTexture("Interface\\AddOns\\Tchatchimie\\Textures\\MedallionDisc.tga")

    local icon = button:CreateTexture(nil, "OVERLAY")
    icon:SetPoint("TOP", button, "TOP", 0, -state.size * 0.12)
    icon:SetSize(state.size * 0.43, state.size * 0.43)

    local count = TC.MakeText(button, "GameFontNormalLarge", "", 16, { 1, 1, 1 })
    count:SetPoint("CENTER", button, "CENTER", 0, -state.size * 0.22)
    count:SetSize(state.size - 6, state.size * 0.48)
    count:SetJustifyH("CENTER")
    count:SetWordWrap(false)
    count:SetTextColor(1, 1, 1, 1)
    local fontPath = GameFontNormal and GameFontNormal.GetFont and GameFontNormal:GetFont()
    if fontPath then count:SetFont(fontPath, 16, "OUTLINE") end
    button.fill, button.icon, button.count = fill, icon, count
end

function TC.BindNotificationLogoArtwork(logo, fill, relief, emblem)
    logo.fill, logo.relief, logo.emblem = fill, relief, emblem
end

local function getTabIcon(tab)
    local icon = TC.GetTabIcon and TC.GetTabIcon(tab)
    if type(icon) == "number" and C_Texture and type(C_Texture.GetFilenameFromFileDataID) == "function" then
        local ok, filename = pcall(C_Texture.GetFilenameFromFileDataID, icon)
        if ok and type(filename) == "string" and filename ~= "" then
            icon = filename
        else
            icon = TC.GetDefaultTabIcon and TC.GetDefaultTabIcon(tab) or nil
        end
    end
    if type(icon) == "string" and icon ~= "" then return icon end
    if TC.GetDefaultTabIcon then return TC.GetDefaultTabIcon(tab) end
    return "Interface\\AddOns\\Tchatchimie\\Textures\\IconInfo.tga"
end

local function setTabIcon(texture, tab)
    local icon = getTabIcon(tab)
    texture:SetAlpha(1)
    texture:SetVertexColor(1, 1, 1, 1)
    if texture.SetDesaturated then texture:SetDesaturated(false) end
    if texture.SetTexCoord then texture:SetTexCoord(0, 1, 0, 1) end
    local ok, result = pcall(texture.SetTexture, texture, icon)
    if not ok or result == false then
        local fallback = TC.GetDefaultTabIcon and TC.GetDefaultTabIcon(tab)
            or "Interface\\AddOns\\Tchatchimie\\Textures\\IconInfo.tga"
        pcall(texture.SetTexture, texture, fallback)
    end
end

local function ensureRoot(logo)
    if state.root then return state.root end
    local root = CreateFrame("Frame", nil, UIParent)
    state.root = root
    root:SetFrameStrata("DIALOG")
    root:SetScale(1)
    root:SetFrameLevel(logo:GetFrameLevel() + 8)
    root:EnableMouse(false)
    for _, event in ipairs({ "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED" }) do
        pcall(root.RegisterEvent, root, event)
    end
    root:SetScript("OnEvent", function() TC.RefreshNotificationMedallions() end)
    root:Hide()

    local previous = CreateFrame("Button", nil, root)
    local nextButton = CreateFrame("Button", nil, root)
    state.previous, state.next = previous, nextButton
    for _, pair in ipairs({ { previous, "‹", -1 }, { nextButton, "›", 1 } }) do
        local button, label, delta = pair[1], pair[2], pair[3]
        button:SetSize(22, state.size)
        button.label = TC.MakeText(button, "GameFontNormalLarge", label, 19, TC.colors.goldBright)
        button.label:SetPoint("CENTER")
        button:SetScript("OnClick", function()
            state.pageDelta = (state.pageDelta or 0) + delta
            TC.RefreshNotificationMedallions()
        end)
        button:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(delta < 0 and "Onglets précédents" or "Onglets suivants")
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", function(self)
            if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end)
    end

    state.dragScript = function()
        local drag = state.drag
        if not drag then root:SetScript("OnUpdate", nil); return end
        if IsMouseButtonDown("LeftButton") then
            local x, y = GetCursorPosition()
            local scale = UIParent:GetEffectiveScale()
            local dx, dy = (x - drag.cursorX) / scale, (y - drag.cursorY) / scale
            if not drag.moved and dx * dx + dy * dy >= 36 then drag.moved = true end
            if drag.moved then
                local maxX = math.max(0, UIParent:GetWidth() - root:GetWidth())
                local maxY = math.max(0, UIParent:GetHeight() - state.size)
                root:ClearAllPoints()
                root:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT",
                    clamp(drag.left + dx, 0, maxX), clamp(drag.bottom + dy, 0, maxY))
            end
        else
            drag.button.suppressClick = drag.moved
            state.drag = nil
            root:SetScript("OnUpdate", nil)
            if drag.moved and TC.db then
                TC.db.notificationBar = TC.db.notificationBar or {}
                TC.db.notificationBar.x, TC.db.notificationBar.y = root:GetLeft(), root:GetBottom()
            end
        end
    end
    root:SetScript("OnUpdate", nil)
    return root
end

local function beginDrag(button, mouseButton)
    if mouseButton ~= "LeftButton" or state.drag then return end
    button.suppressClick = nil
    local root = state.root
    local x, y = GetCursorPosition()
    state.drag = { button = button, cursorX = x, cursorY = y,
        left = root:GetLeft(), bottom = root:GetBottom(), moved = false }
    root:SetScript("OnUpdate", state.dragScript)
end

local finishDrag, selectUnreadTab

local function ensureButton(tab)
    local button = state.buttons[tab.key]
    if button then return button end
    button = CreateFrame("Button", nil, state.root)
    state.buttons[tab.key] = button
    button:EnableMouse(true)
    createArt(button, tab.color)
    button:SetScript("OnMouseDown", beginDrag)
    button:SetScript("OnMouseUp", finishDrag)
    button:SetScript("OnClick", selectUnreadTab)
    button:SetScript("OnEnter", function(self)
        local tab = TC.GetTab(self.tabKey)
        if not tab then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(TC.GetTabTitle(tab), tab.color[1], tab.color[2], tab.color[3])
        local count = self.unread or 0
        GameTooltip:AddLine(tostring(count) .. (count == 1 and " message non lu" or " messages non lus"),
            0.85, 0.85, 0.85)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    return button
end

local function prepareLogoBadge(logo)
    if not logo.notificationIcon then
        local icon = logo:CreateTexture(nil, "OVERLAY")
        local count = TC.MakeText(logo, "GameFontNormalLarge", "", 16, { 1, 1, 1 })
        logo.notificationIcon, logo.notificationCount = icon, count
        logo.icon, logo.count = icon, count
    end
    logo.notificationIcon:SetSize(state.size * 0.43, state.size * 0.43)
    logo.notificationIcon:SetAlpha(1)
    logo.notificationIcon:SetVertexColor(1, 1, 1, 1)
    if logo.notificationIcon.SetDrawLayer then
        logo.notificationIcon:SetDrawLayer("OVERLAY", 7)
    end
    logo.notificationIcon:ClearAllPoints()
    logo.notificationIcon:SetPoint("TOP", logo, "TOP", 0, -state.size * 0.12)
    local count = logo.notificationCount
    count:ClearAllPoints()
    count:SetPoint("CENTER", logo, "CENTER", 0, -state.size * 0.22)
    count:SetSize(state.size - 6, state.size * 0.48)
    count:SetJustifyH("CENTER")
    count:SetWordWrap(false)
    count:SetTextColor(1, 1, 1, 1)
end

finishDrag = function(self, mouseButton)
    if mouseButton ~= "LeftButton" or not state.drag or state.drag.button ~= self
        or IsMouseButtonDown("LeftButton") then return end
    local drag = state.drag
    self.suppressClick = drag.moved
    state.drag = nil
    state.root:SetScript("OnUpdate", nil)
    if drag.moved and TC.db then
        TC.db.notificationBar = TC.db.notificationBar or {}
        TC.db.notificationBar.x, TC.db.notificationBar.y = state.root:GetLeft(), state.root:GetBottom()
    end
end

selectUnreadTab = function(self)
    if self.suppressClick then self.suppressClick = nil; return end
    local key = self.tabKey
    if not key or not TC.GetTab(key) then return end
    TC.activeTab, TC.activeThread = key, nil
    if TC.RebuildFrame then TC.RebuildFrame() else TC.Open() end
end

local function setLogoInteraction(mode, logo)
    if state.logoInteraction == mode then return end
    state.logoInteraction = mode
    if mode == "notifications" then
        logo:SetScript("OnMouseDown", beginDrag)
        logo:SetScript("OnMouseUp", finishDrag)
        logo:SetScript("OnClick", selectUnreadTab)
        logo:SetScript("OnEnter", function(self)
            local tab = TC.GetTab(self.tabKey)
            if not tab then return end
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(TC.GetTabTitle(tab), tab.color[1], tab.color[2], tab.color[3])
            local count = self.unread or 0
            GameTooltip:AddLine(tostring(count) .. (count == 1 and " message non lu" or " messages non lus"),
                0.85, 0.85, 0.85)
            GameTooltip:Show()
        end)
        logo:SetScript("OnLeave", function(self)
            if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end)
    else
        logo:SetScript("OnClick", nil)
        logo:SetScript("OnEnter", nil)
        logo:SetScript("OnLeave", nil)
        if TC.AttachMedallionDrag and TC.frame and state.fit then
            TC.AttachMedallionDrag(logo, TC.frame, state.fit)
        end
    end
end

local function showLogoArtwork(logo, tab)
    if logo.notificationIcon then logo.notificationIcon:Hide() end
    if logo.notificationCount then logo.notificationCount:Hide() end
    if logo.emblem then logo.emblem:Show() end
    if logo.relief then logo.relief:Show() end
    if logo.fill and tab and tab.color then
        logo.fill:SetVertexColor(tab.color[1], tab.color[2], tab.color[3], 1)
    end
end

local function showLogoBadge(logo, record)
    prepareLogoBadge(logo)
    if logo.emblem then logo.emblem:Hide() end
    if logo.relief then logo.relief:Show() end
    if logo.fill then logo.fill:SetVertexColor(record.tab.color[1], record.tab.color[2], record.tab.color[3], 1) end
    setTabIcon(logo.notificationIcon, record.tab)
    local text = tostring(record.count)
    local count = logo.notificationCount
    count:SetText(text)
    local fontPath = GameFontNormal and GameFontNormal.GetFont and GameFontNormal:GetFont()
    local fontSize = math.min(16, state.size * 0.42, (state.size - 8) / math.max(1, #text * 0.65))
    if fontPath then count:SetFont(fontPath, fontSize, "OUTLINE") else TC.SetFontSize(count, fontSize) end
    logo.notificationIcon:Show()
    count:Show()
end

function TC.SetupNotificationMedallions(logo, size, fit)
    local root = ensureRoot(logo)
    root:Hide()
    for _, button in pairs(state.buttons) do button:Hide() end
    if state.logo and state.logo ~= logo then
        state.logo:Hide()
        state.logo:SetAlpha(0)
    end
    state.logo = logo
    logo:SetScale(1)
    root:SetScale(1)
    state.size = logo:GetWidth() or size or state.size
    if type(size) == "number" and math.abs(state.size - size) > 0.5 then
        state.size = size
    end
    state.fit = fit
    if not logo.notificationOriginalFrameLevel then
        logo.notificationOriginalFrameLevel = logo:GetFrameLevel()
    end
    state.originalLogoLevel = logo.notificationOriginalFrameLevel
    state.logoInteraction = nil
    state.pendingAlignment = true
    local saved = TC.db and TC.db.notificationBar
    local x = type(saved) == "table" and saved.x or nil
    local y = type(saved) == "table" and saved.y or nil
    if type(x) ~= "number" or type(y) ~= "number" then
        x, y = logo:GetLeft(), logo:GetBottom()
        if type(TC.db) == "table" then
            TC.db.notificationBar = { x = x or 0, y = y or 0 }
        end
    end
    local maxX, maxY = math.max(0, UIParent:GetWidth() - state.size), math.max(0, UIParent:GetHeight() - state.size)
    root:ClearAllPoints()
    root:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", clamp(x, 0, maxX), clamp(y, 0, maxY))
    TC.RefreshNotificationMedallions()
end

local function attachLogo(root, logo)
    if logo:GetParent() ~= root then
        logo:SetParent(root)
        logo:ClearAllPoints()
        logo:SetPoint("BOTTOMLEFT", root, "BOTTOMLEFT", 0, 0)
    end
    logo:SetScale(1)
    logo:SetSize(state.size, state.size)
end

local function attachLogoToWindow(logo)
    if not UIParent or not TC.frame then return end
    if logo:GetParent() ~= UIParent then
        logo:SetParent(UIParent)
        logo:ClearAllPoints()
        logo:SetPoint("BOTTOMLEFT", TC.frame, "BOTTOMLEFT", 0, 10)
    end
    if state.originalLogoLevel then logo:SetFrameLevel(state.originalLogoLevel) end
    logo:SetScale(1)
    logo:SetSize(state.size, state.size)
end

function TC.ReleaseNotificationMedallions(logo)
    local root = state.root
    if root then
        root:Hide()
        root:SetScript("OnUpdate", nil)
    end
    state.drag = nil
    for _, button in pairs(state.buttons) do button:Hide() end
    logo = logo or state.logo
    if logo then
        logo:Hide()
        logo:SetAlpha(0)
    end
    state.logo, state.wasMainOpen, state.logoMode, state.logoInteraction, state.visibleButtons = nil, nil, nil, nil, {}
end

function TC.SetNotificationMedallionSize(size)
    if type(size) == "number" and size > 0 then state.size = size end
    TC.RefreshNotificationMedallions()
end

function TC.RefreshNotificationMedallions()
    local root, logo = state.root, state.logo
    if not root or not logo or type(TC.tabs) ~= "table" then return end
    local mainOpen = TC.frame and TC.frame.IsShown and TC.frame:IsShown()
    if mainOpen then
        state.wasMainOpen = true
        state.logoMode = "window"
        state.visibleButtons = {}
        root:Hide()
        attachLogoToWindow(logo)
        showLogoArtwork(logo, TC.GetTab and TC.GetTab(TC.activeTab))
        setLogoInteraction("window", logo)
        logo:SetAlpha(1)
        logo:Show()
        return
    end
    if state.wasMainOpen then
        local logoX, logoY = logo:GetLeft(), logo:GetBottom()
        if type(logoX) == "number" and type(logoY) == "number" then
            root:ClearAllPoints()
            root:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", logoX, logoY)
            if TC.db then
                TC.db.notificationBar = TC.db.notificationBar or {}
                TC.db.notificationBar.x, TC.db.notificationBar.y = logoX, logoY
            end
        end
        state.wasMainOpen = false
    end
    if state.pendingAlignment then
        local logoX, logoY = logo:GetLeft(), logo:GetBottom()
        if type(logoX) == "number" and type(logoY) == "number" then
            root:ClearAllPoints()
            root:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", logoX, logoY)
            if TC.db then
                TC.db.notificationBar = TC.db.notificationBar or {}
                TC.db.notificationBar.x, TC.db.notificationBar.y = logoX, logoY
            end
        end
        state.pendingAlignment = nil
    end
    local ranking = TC.RankTabs and TC.RankTabs(nil) or TC.tabs
    local unreadTabs = {}
    for _, tab in ipairs(ranking) do
        local count = TC.GetTabUnread and TC.GetTabUnread(TC.views[tab.key]) or 0
        if count > 0 then unreadTabs[#unreadTabs + 1] = { tab = tab, count = count } end
    end
    state.unreadOrder = {}
    for _, record in ipairs(unreadTabs) do state.unreadOrder[#state.unreadOrder + 1] = record.tab.key end
    state.visibleKeys = {}
    state.visibleButtons = {}
    TC.hasUnreadForAnyTab = #unreadTabs > 0
    if #unreadTabs == 0 then
        root:Hide()
        attachLogo(root, logo)
        root:ClearAllPoints()
        if TC.frame then root:SetPoint("BOTTOMLEFT", TC.frame, "BOTTOMLEFT", 0, 10)
        else root:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", logo:GetLeft() or 0, logo:GetBottom() or 0) end
        root:SetSize(state.size, state.size)
        root:SetFrameStrata("DIALOG")
        root:SetFrameLevel(math.max(0, (state.originalLogoLevel or logo:GetFrameLevel()) - 1))
        logo:SetFrameLevel(root:GetFrameLevel() + 1)
        showLogoArtwork(logo, TC.GetTab and TC.GetTab(TC.activeTab))
        setLogoInteraction("original", logo)
        logo:SetAlpha(1)
        for _, button in pairs(state.buttons) do button:Hide() end
        logo:Show()
        root:Show()
        state.logoMode = "original"
        return
    end

    -- The original logo button becomes the first notification medallion. This
    -- makes a T-under-badges composition structurally impossible.
    attachLogo(root, logo)
    logo:SetAlpha(1)

    local screenWidth = math.max(1, UIParent:GetWidth())
    local screenHeight = math.max(1, UIParent:GetHeight())
    local x, y = root:GetLeft() or 0, root:GetBottom() or 0
    local arrowWidth = math.min(22, state.size * 0.45)
    local available = math.max(state.size, screenWidth - x)
    local capacity = math.max(1, math.floor(available / state.size))
    local overflow = #unreadTabs > capacity
    local visibleCapacity = overflow and math.max(1, math.floor((available - 2 * arrowWidth) / state.size)) or capacity
    visibleCapacity = math.min(visibleCapacity, #unreadTabs)

    local first = 1
    if state.startKey then
        for index, record in ipairs(unreadTabs) do
            if record.tab.key == state.startKey then first = index; break end
        end
    end
    if state.pageDelta and state.pageDelta ~= 0 and #unreadTabs > 0 then
        first = ((first - 1 + state.pageDelta * visibleCapacity) % #unreadTabs) + 1
        state.pageDelta = 0
    end
    if first + visibleCapacity - 1 > #unreadTabs then first = math.max(1, #unreadTabs - visibleCapacity + 1) end
    state.startKey = unreadTabs[first].tab.key
    state.visibleKeys = {}
    local rowWidth = visibleCapacity * state.size + (overflow and 2 * arrowWidth or 0)
    local maxX = math.max(0, screenWidth - rowWidth)
    local maxY = math.max(0, screenHeight - state.size)
    local oldX, oldY = x, y
    x, y = clamp(x, 0, maxX), clamp(y, 0, maxY)
    if TC.db and (x ~= oldX or y ~= oldY) then
        TC.db.notificationBar = TC.db.notificationBar or {}
        TC.db.notificationBar.x, TC.db.notificationBar.y = x, y
    end
    root:ClearAllPoints()
    root:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
    root:SetSize(rowWidth, state.size)
    root:SetFrameStrata("DIALOG")
    root:SetFrameLevel(math.max(0, (state.originalLogoLevel or logo:GetFrameLevel()) - 1))
    logo:SetFrameLevel(root:GetFrameLevel() + 1)
    logo:SetSize(state.size, state.size)
    setLogoInteraction("notifications", logo)
    state.logoMode = "notifications"

    for key, button in pairs(state.buttons) do
        button:Hide()
        if not TC.GetTab(key) then state.buttons[key] = nil; button:SetParent(nil) end
    end
    for slot = 1, visibleCapacity do
        local index = ((first + slot - 2) % #unreadTabs) + 1
        local record = unreadTabs[index]
        state.visibleKeys[slot] = record.tab.key
        local button
        if slot == 1 then
            button = logo
            showLogoBadge(logo, record)
        else
            button = ensureButton(record.tab)
        end
        button.tabKey, button.unread = record.tab.key, record.count
        if slot > 1 then
            button.fill:SetVertexColor(record.tab.color[1], record.tab.color[2], record.tab.color[3], 1)
            setTabIcon(button.icon, record.tab)
            local countText = tostring(record.count)
            button.count:SetText(countText)
            button.count:SetTextColor(1, 1, 1, 1)
            local fontPath = GameFontNormal and GameFontNormal.GetFont and GameFontNormal:GetFont()
            local fontSize = math.min(16, state.size * 0.42, (state.size - 8) / math.max(1, #countText * 0.65))
            if fontPath then button.count:SetFont(fontPath, fontSize, "OUTLINE")
            else TC.SetFontSize(button.count, fontSize) end
            button.icon:SetSize(state.size * 0.43, state.size * 0.43)
            button.icon:ClearAllPoints()
            button.icon:SetPoint("TOP", button, "TOP", 0, -state.size * 0.12)
            button.count:ClearAllPoints()
            button.count:SetPoint("CENTER", button, "CENTER", 0, -state.size * 0.22)
            button.count:SetSize(state.size - 6, state.size * 0.48)
        end
        button:SetSize(state.size, state.size)
        button:ClearAllPoints()
        if slot == 1 then button:SetPoint("BOTTOMLEFT", root, "BOTTOMLEFT", 0, 0)
        else button:SetPoint("LEFT", root, "LEFT", (slot - 1) * state.size, 0) end
        button:Show()
        state.visibleButtons[slot] = button
    end
    state.previous:SetShown(overflow)
    state.next:SetShown(overflow)
    if overflow then
        state.previous:SetSize(arrowWidth, state.size)
        state.previous:ClearAllPoints()
        state.previous:SetPoint("LEFT", root, "LEFT", visibleCapacity * state.size, 0)
        state.next:SetSize(arrowWidth, state.size)
        state.next:ClearAllPoints()
        state.next:SetPoint("LEFT", state.previous, "RIGHT", 0, 0)
    end
    root:Show()
end

