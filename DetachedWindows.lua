local TC = TchatchimieUI

local kinds = {
    whisper = { label = "Chuchotement", color = { 1.00, 0.502, 1.00 }, icon = "Interface\\AddOns\\Tchatchimie\\Textures\\IconWhisper.tga" },
    battlenet = { label = "Contact Blizzard", color = { 0.00, 1.00, 0.965 }, icon = "Interface\\AddOns\\Tchatchimie\\Textures\\IconInfo.tga" },
    emote = { label = "Emote", color = { 1.00, 0.502, 0.251 }, icon = "Interface\\AddOns\\Tchatchimie\\Textures\\IconEmote.tga" },
}
local soundChoices = {
    { key = "IG_MAINMENU_OPEN", label = "Ouverture du menu" },
    { key = "IG_CHARACTER_INFO_TAB", label = "Changement d’onglet" },
    { key = "IG_ABILITY_PAGE_TURN", label = "Page de grimoire" },
}
local defaultSounds = { whisper = soundChoices[1].key, battlenet = soundChoices[2].key, emote = soundChoices[3].key }
local MIN_WIDTH, MIN_HEIGHT, MINI_HEIGHT = 320, 220, 38
local WINDOW_GAP, SCREEN_MARGIN, WINDOW_BOTTOM_MARGIN = 4, 8, 48

local function playSound(key)
    local sound = SOUNDKIT and SOUNDKIT[key]
    if type(sound) ~= "number" or type(PlaySound) ~= "function" then return false end
    return pcall(PlaySound, sound, "Master")
end

TC.detachedWindows = TC.detachedWindows or {}
TC.detachedWindowsById = TC.detachedWindows

local function safe(value, expected)
    if type(issecretvalue) == "function" then
        local ok, secret = pcall(issecretvalue, value)
        if not ok or secret then return nil end
    end
    if type(value) == expected then return value end
end

local function normalizeKind(kind, item)
    if kind == "private" then kind = "whisper" end
    if kind == "battleNet" or kind == "BN_WHISPER" then kind = "battlenet" end
    if kind == "targetedEmote" then kind = "emote" end
    if not kind then
        if item and item.isBattleNet then kind = "battlenet"
        elseif item and item.isWhisper then kind = "whisper" end
    end
    return kinds[kind] and kind or nil
end

local function identity(kind, item)
    if kind == "emote" then
        local guid = safe(item.guid, "string")
        if guid and guid ~= "" then return "guid:" .. guid end
    end
    local key = safe(item.key, "string")
    if key and key ~= "" then return "thread:" .. key end
    if kind == "battlenet" then
        local account = safe(item.accountID, "number")
        if account and account > 0 then return "account:" .. tostring(account) end
    end
    local guid = safe(item.guid, "string")
    if guid and guid ~= "" then return "guid:" .. guid end
    local peer = safe(item.target, "string") or safe(item.title, "string")
    if peer and peer ~= "" then return "peer:" .. peer:lower() end
end

function TC.GetDetachedWindowID(kind, item)
    kind = normalizeKind(kind, item)
    if not kind or type(item) ~= "table" then return nil end
    local peer = identity(kind, item)
    if not peer then return nil end
    return kind .. ":" .. #peer .. ":" .. peer
end

function TC.GetDetachedSettings(kind)
    kind = normalizeKind(kind)
    if not kind then return nil end
    if type(TC.db.detachedInteractions) ~= "table" then TC.db.detachedInteractions = {} end
    local settings = TC.db.detachedInteractions[kind]
    if type(settings) ~= "table" then settings = {}; TC.db.detachedInteractions[kind] = settings end
    if type(settings.openAutomatically) ~= "boolean" then settings.openAutomatically = true end
    if type(settings.allowInCombat) ~= "boolean" then settings.allowInCombat = true end
    if type(settings.notifySound) ~= "boolean" then settings.notifySound = true end
    if type(settings.startReduced) ~= "boolean" then settings.startReduced = true end
    if type(settings.soundKey) ~= "string" then settings.soundKey = defaultSounds[kind] end
    return settings
end

function TC.PreviewDetachedSound(kind)
    local settings = TC.GetDetachedSettings(kind)
    if not settings or not settings.soundKey then return false end
    return playSound(settings.soundKey)
end

local function getViewAndItem(kind, item, view, options)
    if type(item) ~= "table" then return end
    view = view or item.view
    if type(view) ~= "table" or type(view.messages) ~= "table" or type(view.byKey) ~= "table"
        or view.byKey[item.key] ~= item then return end
    if options and options.simulation and view.isDetachedSimulation ~= true then return end
    if not options or not options.simulation then
        if kind == "whisper" and (not item.isWhisper or item.isBattleNet) then return end
        if kind == "battlenet" and (not item.isBattleNet) then return end
        if kind == "emote" and item.isWhisper then return end
    end
    return view, item
end

local function getColor(kind, item, view)
    local configured = item.detachedColor
    local tabColors = TC.db and type(TC.db.tabColors) == "table" and TC.db.tabColors
    configured = type(configured) == "table" and configured or (view and tabColors and tabColors[view.key])
    local color = type(configured) == "table" and configured or kinds[kind].color
    local r, g, b = safe(color[1], "number"), safe(color[2], "number"), safe(color[3], "number")
    if not r or not g or not b then return kinds[kind].color end
    return { math.max(0, math.min(1, r)), math.max(0, math.min(1, g)), math.max(0, math.min(1, b)) }
end

local function screenSize()
    local width = UIParent and type(UIParent.GetWidth) == "function" and UIParent:GetWidth() or 1024
    local height = UIParent and type(UIParent.GetHeight) == "function" and UIParent:GetHeight() or 768
    return math.max(1, width or 1024), math.max(1, height or 768)
end

local function persistentGeometry(id, simulation)
    if simulation then return { width = 420, height = 330, positionManaged = true } end
    if type(TC.db.detachedWindows) ~= "table" then TC.db.detachedWindows = {} end
    if type(TC.db.detachedWindows.geometry) ~= "table" then TC.db.detachedWindows.geometry = {} end
    local saved = TC.db.detachedWindows.geometry[id]
    if type(saved) ~= "table" then
        saved = { width = 420, height = 330 }
        TC.db.detachedWindows.geometry[id] = saved
        saved.positionManaged = true
    elseif saved.positionManaged == nil then
        -- Alpha11 geometry without a placement marker is treated as user placed.
        saved.positionManaged = not (type(saved.x) == "number" and type(saved.y) == "number")
    end
    return saved
end

local function clampPosition(record)
    local width, height = screenSize()
    local saved = record.geometry
    local frame = record.frame
    local fw = math.max(math.min(MIN_WIDTH, width), math.min(saved.width or 420, width))
    local fh = math.max(math.min(MIN_HEIGHT, height), math.min(saved.height or 330, height))
    if frame.SetResizeBounds then
        frame:SetResizeBounds(math.min(MIN_WIDTH, width), math.min(MIN_HEIGHT, height), width, height)
    end
    local x = safe(saved.x, "number")
    local y = safe(saved.y, "number")
    if not x or not y or x + fw < 24 or x > width - 24 or y + MINI_HEIGHT < 12 or y > height - 12 then
        x, y = math.max(8, width - fw - 36), math.max(48, height - fh - 120)
    end
    x = math.max(0, math.min(x, width - fw))
    y = math.max(0, math.min(y, height - MINI_HEIGHT))
    saved.x, saved.y = x, y
    if not record.movingOrSizing and frame:GetWidth() ~= fw then frame:SetWidth(fw) end
    if not record.movingOrSizing and record.state == "expanded" and frame:GetHeight() ~= fh then frame:SetHeight(fh) end
    frame:ClearAllPoints()
    frame:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
    saved.width, saved.height = fw, fh
end

local function rectFor(record, state)
    local geometry = record.geometry
    local width = record.frame and record.frame:GetWidth() or geometry.width or 420
    local height = state == "reduced" and MINI_HEIGHT
        or (record.frame and record.frame:GetHeight() or geometry.height or 330)
    local left = record.frame and record.frame:GetLeft() or geometry.x
    local bottom = record.frame and record.frame:GetBottom() or geometry.y
    return { x = left, y = bottom, width = width, height = height }
end

local function rectanglesOverlap(x, y, width, height, other)
    return x < other.x + other.width + WINDOW_GAP
        and x + width + WINDOW_GAP > other.x
        and y < other.y + other.height + WINDOW_GAP
        and y + height + WINDOW_GAP > other.y
end

local function findFreePosition(record, state, preferredX, preferredY, occupiedOverride)
    local screenWidth, screenHeight = screenSize()
    local geometry = record.geometry
    local width = math.max(math.min(MIN_WIDTH, screenWidth), math.min(geometry.width or 420, screenWidth))
    local height = state == "reduced" and MINI_HEIGHT
        or math.max(math.min(MIN_HEIGHT, screenHeight), math.min(geometry.height or 330, screenHeight))
    local occupied, xValues, yValues, seenX, seenY = {}, {}, {}, {}, {}

    if occupiedOverride then
        for _, rect in ipairs(occupiedOverride) do occupied[#occupied + 1] = rect end
    else
        for _, other in pairs(TC.detachedWindows) do
            if other ~= record and other.state ~= "closed" and other.frame and other.frame:IsShown() then
                local rect = rectFor(other, other.state)
                if type(rect.x) == "number" and type(rect.y) == "number" then occupied[#occupied + 1] = rect end
            end
        end
    end

    local function addX(value)
        if type(value) ~= "number" then return end
        value = math.max(0, math.min(value, screenWidth - width))
        local key = math.floor(value * 10 + 0.5)
        if not seenX[key] then seenX[key] = true; xValues[#xValues + 1] = value end
    end
    local function addY(value)
        if type(value) ~= "number" then return end
        value = math.max(WINDOW_BOTTOM_MARGIN, math.min(value, screenHeight - height - SCREEN_MARGIN))
        local key = math.floor(value * 10 + 0.5)
        if not seenY[key] then seenY[key] = true; yValues[#yValues + 1] = value end
    end

    addX(preferredX)
    addX(screenWidth - width - SCREEN_MARGIN)
    for _, rect in ipairs(occupied) do
        addX(rect.x - width - WINDOW_GAP)
        addX(rect.x + rect.width + WINDOW_GAP)
    end
    local columnStep = width + WINDOW_GAP
    local columnX = screenWidth - width - SCREEN_MARGIN
    while columnX >= 0 do addX(columnX); columnX = columnX - columnStep end
    addX(0)

    for _, x in ipairs(xValues) do
        yValues, seenY = {}, {}
        addY(preferredY)
        addY(WINDOW_BOTTOM_MARGIN)
        for _, rect in ipairs(occupied) do
            if x < rect.x + rect.width + WINDOW_GAP and x + width + WINDOW_GAP > rect.x then
                addY(rect.y + rect.height + WINDOW_GAP)
                addY(rect.y - height - WINDOW_GAP)
            end
        end
        table.sort(yValues)
        for _, y in ipairs(yValues) do
            local clear = y + height <= screenHeight - SCREEN_MARGIN
            if clear then
                for _, rect in ipairs(occupied) do
                    if rectanglesOverlap(x, y, width, height, rect) then clear = false; break end
                end
            end
            if clear then return x, y, width, height end
        end
    end
end

local function reflowManagedWindows(target, targetState)
    local fixed, moving = {}, {}
    for _, record in pairs(TC.detachedWindows) do
        if record ~= target and record.state ~= "closed" and record.frame and record.frame:IsShown() then
            if record.geometry.positionManaged then moving[#moving + 1] = record
            else fixed[#fixed + 1] = rectFor(record, record.state) end
        end
    end
    if target.geometry.positionManaged then moving[#moving + 1] = target
    else fixed[#fixed + 1] = rectFor(target, targetState) end
    table.sort(moving, function(a, b) return (a.placementOrder or 0) < (b.placementOrder or 0) end)

    local planned, placements = {}, {}
    for _, record in ipairs(moving) do
        local state = record == target and targetState or record.state
        local x, y, width, height = findFreePosition(record, state, nil, nil, fixed)
        if not x then return false end
        local rect = { x = x, y = y, width = width, height = height }
        planned[#planned + 1], placements[#placements + 1] = rect, { record = record, rect = rect }
        fixed[#fixed + 1] = rect
    end
    for _, placement in ipairs(placements) do
        local record, rect = placement.record, placement.rect
        record.runtimePlacement = false
        record.geometry.x, record.geometry.y = rect.x, rect.y
        record.frame:ClearAllPoints()
        record.frame:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", rect.x, rect.y)
    end
    return true
end

local function positionForState(record, state, allowReflow)
    local geometry = record.geometry
    local preferredX, preferredY = geometry.x, geometry.y
    local x, y, width, height = findFreePosition(record, state, preferredX, preferredY)
    if not x and allowReflow and geometry.positionManaged and reflowManagedWindows(record, state) then
        x, y, width, height = findFreePosition(record, state, geometry.x, geometry.y)
    end
    if not x then return false end

    record.runtimePlacement = not geometry.positionManaged
        and (x ~= preferredX or y ~= preferredY) or false
    if not record.runtimePlacement then
        geometry.x, geometry.y = x, y
        if geometry.positionManaged == nil then geometry.positionManaged = true end
    end
    if record.frame:GetWidth() ~= width then record.frame:SetWidth(width) end
    if record.frame:GetHeight() ~= height then record.frame:SetHeight(height) end
    record.frame:ClearAllPoints()
    record.frame:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
    return true
end

local function createWindow(record)
    local frame = CreateFrame("Frame", nil, UIParent, "TooltipBackdropTemplate")
    record.frame = frame
    frame:SetFrameStrata("DIALOG")
    frame:EnableMouse(true)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:SetResizable(true)
    frame:SetDontSavePosition(true)
    local screenWidth, screenHeight = screenSize()
    frame:SetResizeBounds(math.min(MIN_WIDTH, screenWidth), math.min(MIN_HEIGHT, screenHeight), screenWidth, screenHeight)

    local color = record.color
    TC.ApplyBackdrop(frame, "Interface\\Buttons\\WHITE8X8", "Interface\\Tooltips\\UI-Tooltip-Border", 12)
    TC.SetPanelColor(frame, 0.035, 0.040, 0.048, 0.98)
    TC.SetPanelBorderColor(frame, color[1], color[2], color[3], 1)

    local header = CreateFrame("Frame", nil, frame)
    header:SetPoint("TOPLEFT", frame, "TOPLEFT", 7, -6)
    header:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -7, -6)
    header:SetHeight(30)
    record.header = header
    local rule = TC.MakeLine(header, color, 1)
    rule:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 2, 0)
    rule:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", -2, 0)
    record.rule = rule

    local title = TC.MakeText(header, "GameFontNormal", record.item.title or kinds[record.kind].label,
        TC.AppearanceValue("tab"), color)
    title:SetPoint("LEFT", header, "LEFT", 8, 0)
    title:SetPoint("RIGHT", header, "RIGHT", -103, 0)
    title:SetJustifyH("LEFT")
    title:SetWordWrap(false)
    title:SetMaxLines(1)
    record.title = title
    header:EnableMouse(true)

    local drag = CreateFrame("Frame", nil, header)
    drag:SetPoint("TOPLEFT", header, "TOPLEFT", 3, -2)
    drag:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", -101, 2)
    drag:EnableMouse(true)
    drag:SetScript("OnMouseDown", function(_, button)
        if button == "LeftButton" then record.movingOrSizing = true; frame:StartMoving() end
    end)
    drag:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" then
            frame:StopMovingOrSizing(); record.movingOrSizing = false
            clampPosition(record)
            record.geometry.positionManaged = false
            record.runtimePlacement = false
            record:SetGeometry()
        end
    end)

    local gear = TC.MakeButton(header, "", 25, 24)
    record.gear = gear
    gear:SetPoint("RIGHT", header, "RIGHT", -54, 0)
    gear.icon = gear:CreateTexture(nil, "ARTWORK")
    gear.icon:SetTexture("Interface\\Buttons\\UI-OptionsButton")
    gear.icon:SetSize(18, 18)
    gear.icon:SetPoint("CENTER")
    gear.label:Hide()

    local minimize = TC.MakeButton(header, "–", 25, 24, function() TC.SetDetachedWindowState(record.id, "reduced") end)
    record.minimizeButton = minimize
    minimize:SetPoint("RIGHT", header, "RIGHT", -27, 0)
    local close = TC.MakeButton(header, "X", 24, 24, function() TC.SetDetachedWindowState(record.id, "closed") end)
    record.closeButton = close
    close:SetPoint("RIGHT", header, "RIGHT", 0, 0)
    close.label:SetTextColor(1, 0.32, 0.16)

    local content = CreateFrame("Frame", nil, frame)
    record.content = content
    local compose = TC.CreateComposer(frame, record.view, record.item, {
        detached = true, readOnly = record.kind == "emote" or record.simulation,
        readOnlyHint = record.simulation and "Simulation — envoi désactivé"
            or "Réponse désactivée pour les emotes",
    })
    record.compose = compose
    local scroll = TC.BuildConversation(content, 390, 230, record.view, color, record.item, {
        detached = true, hideTitleLine = true,
        onRead = function(view, item) TC.MarkThreadRead(view, item); record:Refresh() end,
    })
    record.scroll = scroll

    local mini = CreateFrame("Frame", nil, frame)
    record.mini = mini
    mini:SetAllPoints(frame)
    local miniIcon = mini:CreateTexture(nil, "ARTWORK")
    miniIcon:SetSize(25, 25)
    miniIcon:SetPoint("LEFT", mini, "LEFT", 7, 0)
    miniIcon:SetTexture(TC.GetCustomThreadIcon and TC.GetCustomThreadIcon(record.view, record.item)
        or record.item.icon or kinds[record.kind].icon)
    record.miniIcon = miniIcon
    local miniTitle = TC.MakeText(mini, "GameFontNormal", record.item.title or kinds[record.kind].label,
        TC.AppearanceValue("identity"), color)
    miniTitle:SetPoint("LEFT", miniIcon, "RIGHT", 7, 0)
    miniTitle:SetPoint("RIGHT", mini, "RIGHT", -82, 0)
    miniTitle:SetJustifyH("LEFT")
    miniTitle:SetWordWrap(false)
    miniTitle:SetMaxLines(1)
    record.miniTitle = miniTitle
    local unread = TC.MakeText(mini, "GameFontNormal", "", TC.AppearanceValue("counter"), color)
    unread:SetPoint("RIGHT", mini, "RIGHT", -54, 0)
    record.unread = unread
    local expand = TC.MakeButton(mini, "+", 24, 25, function() TC.SetDetachedWindowState(record.id, "expanded") end)
    record.expandButton = expand
    expand:SetPoint("RIGHT", mini, "RIGHT", -27, 0)
    local miniClose = TC.MakeButton(mini, "X", 24, 25, function() TC.SetDetachedWindowState(record.id, "closed") end)
    record.miniCloseButton = miniClose
    miniClose:SetPoint("RIGHT", mini, "RIGHT", 0, 0)
    miniClose.label:SetTextColor(1, 0.32, 0.16)
    local miniDrag = CreateFrame("Frame", nil, mini)
    miniDrag:SetPoint("TOPLEFT", mini, "TOPLEFT", 2, -2)
    miniDrag:SetPoint("BOTTOMRIGHT", unread, "BOTTOMLEFT", -4, 2)
    miniDrag:EnableMouse(true)
    miniDrag:SetScript("OnMouseDown", function(_, button)
        if button == "LeftButton" then record.movingOrSizing = true; frame:StartMoving() end
    end)
    miniDrag:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" then
            frame:StopMovingOrSizing(); record.movingOrSizing = false
            clampPosition(record)
            record.geometry.positionManaged = false
            record.runtimePlacement = false
            record:SetGeometry()
        end
    end)

    local resize = CreateFrame("Button", nil, frame)
    record.resize = resize
    resize:SetSize(16, 16)
    resize:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -4, 4)
    resize:EnableMouse(true)
    local grip = resize:CreateTexture(nil, "OVERLAY")
    grip:SetColorTexture(color[1], color[2], color[3], 0.85)
    record.grip = grip
    grip:SetSize(8, 1); grip:SetPoint("BOTTOMRIGHT", resize, "BOTTOMRIGHT", -1, 2); grip:SetRotation(-0.75)
    resize:SetScript("OnMouseDown", function(_, button)
        if button == "LeftButton" and record.state == "expanded" then record.movingOrSizing = true; frame:StartSizing("BOTTOMRIGHT") end
    end)
    resize:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" then
            frame:StopMovingOrSizing(); record.movingOrSizing = false
            clampPosition(record); if record.Layout then record.Layout() end
        end
    end)

    gear:SetScript("OnClick", function(self)
        if not MenuUtil or type(MenuUtil.CreateContextMenu) ~= "function" then return end
        local settings = TC.GetDetachedSettings(record.kind)
        MenuUtil.CreateContextMenu(self, function(_, menu)
            menu:CreateTitle("Comportement — " .. kinds[record.kind].label)
            menu:CreateCheckbox("Ouvrir à chaque réception", function() return settings.openAutomatically end,
                function(value) settings.openAutomatically = value == true end)
            menu:CreateCheckbox("Ouverture autorisée en combat", function() return settings.allowInCombat end,
                function(value) settings.allowInCombat = value == true end)
            menu:CreateCheckbox("Notification sonore", function() return settings.notifySound end,
                function(value) settings.notifySound = value == true end)
            menu:CreateCheckbox("Ouvrir sous forme réduite", function() return settings.startReduced end,
                function(value) settings.startReduced = value == true end)
            menu:CreateTitle("Son natif")
            for _, choice in ipairs(soundChoices) do
                if SOUNDKIT and type(SOUNDKIT[choice.key]) == "number" then
                    local key, label = choice.key, choice.label
                    menu:CreateRadio(label, function() return settings.soundKey == key end,
                        function() settings.soundKey = key end)
                end
            end
            menu:CreateButton("Préécouter le son sélectionné", function()
                TC.PreviewDetachedSound(record.kind)
            end)
        end)
    end)

    local function layout()
        local composer, conversation = record.compose, record.scroll
        if record.state == "expanded" then
            local width, height = frame:GetWidth(), frame:GetHeight()
            header:Show(); mini:Hide(); content:Show(); composer:Show(); resize:Show()
            content:ClearAllPoints()
            content:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -42)
            composer:ClearAllPoints()
            content:SetPoint("BOTTOMRIGHT", composer, "TOPRIGHT", -10, 4)
            composer:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 12, 10)
            composer:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 10)
            composer:Layout(width - 24, 38)
            conversation:Reflow(math.max(160, width - 44))
            if not record.simulation then
                record.geometry.width, record.geometry.height = width, height
            end
        else
            header:Hide(); content:Hide(); composer:Hide(); resize:Hide(); mini:Show()
            if frame:GetHeight() ~= MINI_HEIGHT then
                record.stateSizing = true
                frame:SetHeight(MINI_HEIGHT)
                record.stateSizing = nil
            end
        end
    end
    record.Layout = layout
    record.Refresh = function(self)
        local titleText = self.item.title or kinds[self.kind].label
        title:SetText(titleText); miniTitle:SetText(titleText)
        title:SetTextColor(self.color[1], self.color[2], self.color[3])
        miniTitle:SetTextColor(self.color[1], self.color[2], self.color[3])
        unread:SetTextColor(self.color[1], self.color[2], self.color[3])
        rule:SetColorTexture(self.color[1], self.color[2], self.color[3], 1)
        local iconPath = TC.GetCustomThreadIcon and TC.GetCustomThreadIcon(self.view, self.item)
            or self.item.icon or kinds[self.kind].icon
        miniIcon:SetTexture(iconPath)
        local count = tonumber(self.item.unread) or 0
        unread:SetText(count > 0 and tostring(count) or "")
        if self.state == "expanded" then self.scroll:AppendMessages() end
    end
    record.SetGeometry = function(self)
        if self.simulation then return end
        local x, y = frame:GetLeft(), frame:GetBottom()
        if not self.runtimePlacement and type(x) == "number" and type(y) == "number" then
            self.geometry.x, self.geometry.y = x, y
        end
        if self.state == "expanded" then self.geometry.width, self.geometry.height = frame:GetWidth(), frame:GetHeight() end
    end
    record.RebindView = function(self, nextView)
        if not nextView or nextView == self.view then return true end
        self.scroll:RememberPosition()
        self.scroll:Hide(); self.scroll:SetParent(nil)
        self.compose:Hide(); self.compose:SetParent(nil)
        self.view = nextView
        self.color = getColor(self.kind, self.item, self.view)
        self.compose = TC.CreateComposer(frame, nextView, self.item, {
            detached = true, readOnly = self.kind == "emote" or self.simulation,
            readOnlyHint = self.simulation and "Simulation — envoi désactivé"
                or "Réponse désactivée pour les emotes",
        })
        self.scroll = TC.BuildConversation(content, math.max(160, frame:GetWidth() - 44),
            math.max(100, frame:GetHeight() - 100), nextView, self.color, self.item, {
                detached = true, hideTitleLine = true,
                onRead = function(view, item) TC.MarkThreadRead(view, item); self:Refresh() end,
            })
        self.Layout()
        self:Refresh()
        if self.state == "expanded" then self.scroll:Present() end
        return true
    end
    frame:SetScript("OnSizeChanged", function()
        if record.stateSizing or record.movingOrSizing then return end
        if record.state == "expanded" then record.SetGeometry(record); layout() end
    end)
    frame:RegisterEvent("DISPLAY_SIZE_CHANGED")
    pcall(frame.RegisterEvent, frame, "UI_SCALE_CHANGED")
    frame:SetScript("OnEvent", function()
        if record.state ~= "closed" then
            if not positionForState(record, record.state) then clampPosition(record) end
        else clampPosition(record) end
        layout()
    end)
    frame:SetScript("OnHide", function()
        record.state = "closed"
        if record.scroll then record.scroll:RememberPosition() end
    end)

    gear:SetFrameLevel(frame:GetFrameLevel() + 10)
    minimize:SetFrameLevel(frame:GetFrameLevel() + 10)
    close:SetFrameLevel(frame:GetFrameLevel() + 10)
    expand:SetFrameLevel(frame:GetFrameLevel() + 10)
    miniClose:SetFrameLevel(frame:GetFrameLevel() + 10)
    resize:SetFrameLevel(frame:GetFrameLevel() + 10)
    frame:Hide()
end

function TC.GetDetachedWindow(kind, item)
    local id = type(kind) == "string" and item == nil and kind or TC.GetDetachedWindowID(kind, item)
    return id and TC.detachedWindows[id] or nil
end

function TC.SetDetachedWindowState(id, state)
    local record = TC.detachedWindows[id]
    if not record or (state ~= "closed" and state ~= "reduced" and state ~= "expanded") then return false end
    if state == "closed" then
        record:SetGeometry()
        record.state = "closed"
        record.frame:Hide()
        return true
    end
    local wasClosed = record.state == "closed"
    local previousState = record.state
    if not wasClosed then record:SetGeometry() end
    record.state = state
    if not positionForState(record, state, previousState == "reduced" and state == "expanded") then
        record.state = previousState
        if previousState == "reduced" then record.frame:SetHeight(MINI_HEIGHT)
        elseif previousState == "expanded" then record.frame:SetHeight(record.geometry.height or 330) end
        if wasClosed then record.state = "closed" end
        if UIErrorsFrame and type(UIErrorsFrame.AddMessage) == "function" then
            UIErrorsFrame:AddMessage("Tchatchimie : aucune place libre à l’écran pour cette fenêtre.", 1, 0.55, 0.2, 1)
        end
        return false
    end
    if wasClosed then record.frame:Show() end
    record.Layout()
    if state == "expanded" then
        record.scroll:AppendMessages()
        record.scroll:Present(true)
    end
    record:Refresh()
    return true
end

function TC.OpenDetachedWindow(kind, item, view, options)
    options = options or {}
    kind = normalizeKind(kind, item)
    view, item = getViewAndItem(kind, item, view, options)
    if not kind or not view or not item then return nil end
    local id = TC.GetDetachedWindowID(kind, item)
    if not id then return nil end
    local record = TC.detachedWindows[id]
    local settings = TC.GetDetachedSettings(kind)
    local wantedState = options.state or (settings.startReduced and "reduced" or "expanded")
    if not record then
        local geometry = persistentGeometry(id, options.simulation == true)
        record = {
            id = id, kind = kind, item = item, view = view,
            geometry = geometry, simulation = options.simulation == true,
            color = getColor(kind, item, view), state = "closed",
        }
        TC.detachedWindowSequence = (TC.detachedWindowSequence or 0) + 1
        record.placementOrder = TC.detachedWindowSequence
        TC.detachedWindows[id] = record
        createWindow(record)
    elseif record.item ~= item then
        return nil
    elseif record.view ~= view then
        record:RebindView(view)
    end
    -- Reusing an already visible window for an incoming message must not move or resize it.
    if record.state == "closed" then TC.SetDetachedWindowState(id, wantedState) end
    return record
end

function TC.CloseDetachedForThread(item, removeGeometry)
    for id, record in pairs(TC.detachedWindows) do
        if record.item == item then
            record:SetGeometry()
            record.state = "closed"
            record.frame:Hide()
            TC.detachedWindows[id] = nil
            if removeGeometry and not record.simulation and TC.db.detachedWindows
                and TC.db.detachedWindows.geometry then TC.db.detachedWindows.geometry[id] = nil end
        end
    end
end

function TC.ReflowDetachedWindows()
    for _, record in pairs(TC.detachedWindows) do
        record.color = getColor(record.kind, record.item, record.view)
        TC.SetPanelBorderColor(record.frame, record.color[1], record.color[2], record.color[3], 1)
        record.grip:SetColorTexture(record.color[1], record.color[2], record.color[3], 0.85)
        TC.SetFontSize(record.title, TC.AppearanceValue("tab"))
        TC.SetFontSize(record.miniTitle, TC.AppearanceValue("identity"))
        TC.SetFontSize(record.unread, TC.AppearanceValue("counter"))
        record:Refresh()
        if record.state == "expanded" then record.scroll:Reflow(math.max(160, record.frame:GetWidth() - 44)) end
    end
end

TC.OnDetachedConversationUpdated = function(view, item)
    if not item then return end
    for _, record in pairs(TC.detachedWindows) do
        if record.item == item and record.view == view then
            record:Refresh()
        end
    end
end

TC.OnDetachedConversationMoved = function(item, _, destination)
    for _, record in pairs(TC.detachedWindows) do
        if record.item == item then record:RebindView(destination) end
    end
end

TC.OnDetachedUnreadChanged = function(view, item)
    for _, record in pairs(TC.detachedWindows) do
        if record.view == view and (not item or record.item == item) then record:Refresh() end
    end
end

local notified = setmetatable({}, { __mode = "k" })
function TC.NotifyDetachedMessage(kind, item, message, options)
    options = options or {}
    kind = normalizeKind(kind, item)
    if not kind or type(item) ~= "table" or type(message) ~= "table" then return nil end
    local record = TC.GetDetachedWindow(TC.GetDetachedWindowID(kind, item))
    local token = message.sequence or message
    if record then
        if record.lastNotice == token then return record end
        record.lastNotice = token
    else
        local prior = notified[item]
        if prior == token then return nil end
        notified[item] = token
    end
    local settings = TC.GetDetachedSettings(kind)
    if settings.notifySound then TC.PreviewDetachedSound(kind) end
    local inCombat = type(InCombatLockdown) == "function" and InCombatLockdown() == true
    if not settings.openAutomatically or (inCombat and not settings.allowInCombat) then return record end
    if record and record.state == "expanded" then
        return record
    end
    local wantedState = record and record.state == "reduced" and "reduced"
        or (settings.startReduced and "reduced" or "expanded")
    return TC.OpenDetachedWindow(kind, item, item.view, {
        state = wantedState, simulation = options.simulation == true,
    })
end

TC.DetachedWindowTypes = kinds

SLASH_TCHATCHIMIEDETACHEDTEST1 = "/tcdetachedtest"
SlashCmdList.TCHATCHIMIEDETACHEDTEST = function(argument)
    TC.detachedSimulationViews = TC.detachedSimulationViews or {}
    local count = tonumber(argument)
    if count ~= 3 and count ~= 5 and count ~= 10 then count = 3 end
    local demos = {
        { kind = "whisper", key = "demo:whisper", title = "Démo — chuchotement", filter = "type:WHISPER" },
        { kind = "battlenet", key = "demo:battlenet", title = "Démo — contact Blizzard", filter = "type:BN_WHISPER" },
        { kind = "emote", key = "demo:emote", title = "Démo — emote ciblée", filter = "type:TEXT_EMOTE" },
    }
    for index = 4, count do
        demos[index] = { kind = "whisper", key = "demo:pile:" .. index,
            title = ("Démo — interlocuteur %02d"):format(index), filter = "type:WHISPER" }
    end
    for id, record in pairs(TC.detachedWindows) do
        local itemKey = record.simulation and record.item and record.item.key
        local pileIndex = type(itemKey) == "string" and tonumber(itemKey:match("^demo:pile:(%d+)$"))
        if pileIndex and pileIndex > count then TC.SetDetachedWindowState(id, "closed") end
    end
    for index, demo in ipairs(demos) do
        local viewKey = index <= 3 and demo.kind or ("pile:" .. index)
        local view = TC.detachedSimulationViews[viewKey]
        local item
        if not view then
            view = { key = "detached-demo-" .. viewKey, role = nil, title = demo.title,
                color = { kinds[demo.kind].color[1], kinds[demo.kind].color[2], kinds[demo.kind].color[3] },
                filters = { [demo.filter] = true }, messages = {}, threads = {}, byKey = {}, isDetachedSimulation = true }
            item = { key = demo.key, title = demo.title, target = demo.title, view = view,
                isWhisper = demo.kind ~= "emote", isBattleNet = demo.kind == "battlenet", filterKey = demo.filter,
                icon = kinds[demo.kind].icon, unread = 2 }
            view.threads[1], view.byKey[item.key] = item, item
            for messageIndex = 1, 3 do
                view.messages[#view.messages + 1] = {
                    sequence = messageIndex, threadKey = item.key, conversation = item.key,
                    text = (messageIndex == 1 and "Ceci est une conversation de démonstration isolée." or "Elle ne modifie aucun historique réel."),
                    author = demo.title, authorGUID = "Simulation-" .. viewKey, class = nil,
                    classColor = nil, portrait = nil, portraitAtlas = nil, own = messageIndex == 3,
                    system = false, chatType = demo.kind == "emote" and "TEXT_EMOTE" or "WHISPER", time = "--:--",
                }
            end
            TC.detachedSimulationViews[viewKey] = view
        else
            item = view.byKey[demo.key]
        end
        local initialState = index <= math.ceil(count / 2) and "reduced" or "expanded"
        local record = TC.OpenDetachedWindow(demo.kind, item, view,
            { simulation = true, state = initialState })
        if record then TC.SetDetachedWindowState(record.id, initialState) end
    end
    if UIErrorsFrame and UIErrorsFrame.AddMessage then
        UIErrorsFrame:AddMessage("Tchatchimie : " .. count
            .. " fenêtres de démonstration isolées (/tcdetachedtest 3, 5 ou 10).", 0.3, 0.9, 0.9, 1)
    end
end
