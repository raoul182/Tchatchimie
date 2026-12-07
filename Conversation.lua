local TC = TchatchimieUI

local function rgbHex(color)
    return string.format("%02x%02x%02x",
        math.floor(color[1] * 255 + 0.5),
        math.floor(color[2] * 255 + 0.5),
        math.floor(color[3] * 255 + 0.5))
end

local function messageColor(message)
    if message.direct then return unpack(message.color) end
    if C_ChatInfo and type(C_ChatInfo.GetColorForChatType) == "function" then
        local ok, color = pcall(C_ChatInfo.GetColorForChatType, message.chatType)
        if ok and color then return color.r, color.g, color.b end
    end
    local info = type(ChatTypeInfo) == "table" and ChatTypeInfo[message.chatType or "SYSTEM"]
    if type(info) == "table" and type(info.r) == "number" and type(info.g) == "number" and type(info.b) == "number" then
        return info.r, info.g, info.b
    end
    local color = message.color or { 0.85, 0.85, 0.85 }
    return color[1], color[2], color[3]
end

function TC.GetBubbleHorizontalPadding(contentWidth, requested, fontSize)
    local maximum = math.max(1, math.floor((contentWidth - 1) / 2))
    local minimum = math.min(maximum, math.max(3, math.ceil(fontSize * 0.35)))
    return math.min(maximum, math.max(minimum, requested or 8))
end

function TC.GetBubbleWidth(contentWidth, naturalTextWidth, paddingX, minimumTextWidth)
    local minimum = math.min(contentWidth, 2 * paddingX + math.max(1, minimumTextWidth or 1))
    local natural = math.ceil(naturalTextWidth or 0) + 2 * paddingX
    return math.min(contentWidth, math.max(minimum, natural))
end

function TC.GetBubbleBorderAlpha(enabled, opacity)
    return enabled and opacity or 0
end

function TC.GetBubbleStackLayout(heights, paddingY, gap)
    local positions, y = {}, paddingY
    for index, height in ipairs(heights or {}) do
        positions[index] = y
        y = y + height
        if index < #heights then y = y + gap end
    end
    return y + paddingY, positions
end

local function makePortrait(parent, path, atlas)
    local holder = CreateFrame("Frame", nil, parent, "TooltipBackdropTemplate")
    holder:SetFrameLevel(parent:GetFrameLevel() + 6)
    TC.ApplyBackdrop(holder, "Interface\\Buttons\\WHITE8X8", "Interface\\Tooltips\\UI-Tooltip-Border", 5)
    TC.SetPanelColor(holder, 0.035, 0.035, 0.04, 1)
    TC.SetPanelBorderColor(holder, 0.88, 0.62, 0.20, 1)
    local icon = holder:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", holder, "TOPLEFT", 3, -3)
    icon:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", -3, 3)
    if atlas then icon:SetAtlas(atlas, false) else icon:SetTexture(path) end
    return holder
end

local function createSystemMessage(parent, message)
    local row = CreateFrame("Frame", nil, parent)
    local text = TC.MakeText(row, "GameFontNormal", message.text)
    TC.EnableMessageLinks(row, message.text)
    text:SetPoint("TOPLEFT", row, "TOPLEFT", 5, -2)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(true)
    text:SetNonSpaceWrap(true)
    text:SetTextColor(messageColor(message))
    row.bottomText = text
    row.bottomInset = 5
    row.bottomPadding = 3
    function row:Measure(width, style)
        self:SetWidth(width)
        local height = TC.LayoutWrappedText(text, message.text, width - 10, style.message) + 2 + self.bottomPadding
        self:SetHeight(height)
        return height
    end
    return row
end

local function createIntervention(parent, message, tabColor, view, thread)
    if message.system then
        local row = createSystemMessage(parent, message)
        TC.AttachCopyMenu(row, view, thread, message)
        return row
    end

    local own = message.own == true
    local row = CreateFrame("Frame", nil, parent)
    local bubble = CreateFrame("Frame", nil, row, "TooltipBackdropTemplate")
    TC.ApplyBackdrop(bubble, "Interface\\Tooltips\\UI-Tooltip-Background",
        "Interface\\Tooltips\\UI-Tooltip-Border", 7, { left = 2, right = 2, top = 2, bottom = 2 })
    TC.SetPanelColor(bubble, 0, 0, 0, 0)
    tabColor = tabColor or { 1, 0.75, 0.75 }
    local tint = own and { tabColor[1] * 0.18, tabColor[2] * 0.085, tabColor[3] * 0.10 }
        or { 0.13, 0.135, 0.145 }
    local header = CreateFrame("Frame", nil, row)
    local label = TC.PlayerNameLink(message, "|cff" .. rgbHex(message.classColor or { 0.72, 0.75, 0.79 })
        .. message.author .. "|r")
    local author = TC.MakeText(header, "GameFontNormal", label)
    author:SetJustifyH(own and "RIGHT" or "LEFT")
    TC.EnableMessageLinks(header, label, message)
    local time = TC.MakeText(row, "GameFontHighlight", message.time or "", nil, { 0.67, 0.67, 0.67 })
    local portrait
    if message.portrait or message.portraitAtlas then portrait = makePortrait(row, message.portrait, message.portraitAtlas) end
    local paragraphs = {}

    function row:AddMessage(line)
        local part = CreateFrame("Frame", nil, bubble)
        local text = TC.MakeText(part, "GameFontHighlight", line.text, nil, { 0.97, 0.97, 0.98 })
        text:SetPoint("TOPLEFT")
        text:SetJustifyH(own and "RIGHT" or "LEFT")
        TC.EnableMessageLinks(part, line.text)
        TC.AttachCopyMenu(part, view, thread, line)
        paragraphs[#paragraphs + 1] = { frame = part, text = text, value = line.text }
    end
    row:AddMessage(message)

    function row:Measure(width, style)
        self:SetWidth(width)
        local portraitSize = portrait and math.max(1, math.min(style.line, math.floor(width * 0.21))) or 0
        local reserve = portrait and portraitSize + 8 or 0
        local contentWidth = math.max(12, width - reserve - 4)
        local left = own and 2 or reserve + 2
        local right = left + contentWidth
        TC.SetFontSize(time, style.identity)
        time:ClearAllPoints()
        time:SetPoint(own and "TOPLEFT" or "TOPRIGHT", self, "TOPLEFT", own and left or right, 0)
        local clockWidth = time:GetUnboundedStringWidth() or 0
        local nameWidth = math.max(10, contentWidth - clockWidth - 8)
        header:ClearAllPoints()
        header:SetPoint(own and "TOPRIGHT" or "TOPLEFT", self, "TOPLEFT", own and right or left, 0)
        author:ClearAllPoints()
        author:SetPoint(own and "TOPRIGHT" or "TOPLEFT", header)
        local font = author:GetFont()
        if font then author:SetFont(font, style.identity, style.boldNames and "OUTLINE" or "") end
        local headerHeight = TC.LayoutWrappedText(author, label, nameWidth, style.identity)
        header:SetSize(nameWidth, headerHeight)

        local paddingX = TC.GetBubbleHorizontalPadding(contentWidth, style.paddingX, style.message)
        local paddingY = math.max(style.paddingY or 4, math.max(2, math.ceil(style.message * 0.25)))
        local naturalTextWidth = 0
        for _, paragraph in ipairs(paragraphs) do
            TC.SetFontSize(paragraph.text, style.message)
            paragraph.text:SetWordWrap(false)
            paragraph.text:SetNonSpaceWrap(false)
            paragraph.text:SetWidth(contentWidth)
            paragraph.text:SetHeight(0)
            paragraph.text:SetText(paragraph.value)
            naturalTextWidth = math.max(naturalTextWidth,
                math.ceil(paragraph.text:GetUnboundedStringWidth() or 0))
        end
        local bubbleWidth = TC.GetBubbleWidth(contentWidth, naturalTextWidth, paddingX, style.message)
        local textWidth = math.max(1, bubbleWidth - 2 * paddingX)
        local paragraphHeights = {}
        for index, paragraph in ipairs(paragraphs) do
            local paragraphHeight = TC.LayoutWrappedText(paragraph.text, paragraph.value, textWidth, style.message)
            paragraph.frame:SetSize(textWidth, paragraphHeight)
            paragraphHeights[index] = paragraphHeight
        end
        local bubbleHeight, paragraphOffsets = TC.GetBubbleStackLayout(
            paragraphHeights, paddingY, style.messageGap)
        for index, paragraph in ipairs(paragraphs) do
            paragraph.frame:ClearAllPoints()
            paragraph.frame:SetPoint("TOPLEFT", bubble, "TOPLEFT", paddingX, -paragraphOffsets[index])
        end
        bubble:SetPoint(own and "TOPRIGHT" or "TOPLEFT", self, "TOPLEFT", own and right or left, -headerHeight - 3)
        bubble:SetSize(bubbleWidth, bubbleHeight)
        TC.SetPanelColor(bubble, tint[1], tint[2], tint[3], style.opacity)
        if bubble._tcBorderState ~= (style.border == true) then
            if TC.SetBubbleBorder then TC.SetBubbleBorder(bubble, style.border == true) end
            bubble._tcBorderState = style.border == true
        end
        TC.SetPanelBorderColor(bubble, 0.52, 0.48, 0.40,
            TC.GetBubbleBorderAlpha(style.border, style.opacity))
        if portrait then
            portrait:SetSize(portraitSize, portraitSize)
            portrait:SetPoint("TOPLEFT", self, "TOPLEFT", own and width - portraitSize - 1 or 1,
                -headerHeight - 3 - paddingY)
        end
        local height = headerHeight + 3 + math.max(bubbleHeight, portraitSize)
        self:SetHeight(height)
        return height
    end
    return row
end
function TC.BuildConversation(parent, width, height, view, tabColor, thread, options)
    options = options or {}
    local titleLine = CreateFrame("Frame", nil, parent)
    titleLine:SetHeight(options.hideTitleLine and 0 or 25)
    titleLine:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    titleLine:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, 0)
    local conversationTitle = TC.MakeText(titleLine, "GameFontNormalLarge", thread and thread.title or TC.GetTabTitle(view), math.min(20, TC.AppearanceValue("tab")), tabColor)
    conversationTitle:SetPoint("LEFT", titleLine, "LEFT", 0, -2)
    conversationTitle:SetPoint("RIGHT", titleLine, "RIGHT", -4, -2)
    conversationTitle:SetWordWrap(true)
    conversationTitle:SetMaxLines(1)
    conversationTitle:SetJustifyH("LEFT")
    if not options.detached then TC.conversationTitle = conversationTitle end
    titleLine:EnableMouse(true)
    TC.AttachCopyMenu(titleLine, view, thread)
    titleLine:SetScript("OnEnter", function(self)
        if conversationTitle:IsTruncated() then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(thread and thread.title or TC.GetTabTitle(view))
            GameTooltip:Show()
        end
    end)
    titleLine:SetScript("OnLeave", function(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    local rule = TC.MakeLine(titleLine, { 0.42, 0.36, 0.27 }, 2)
    rule:SetPoint("BOTTOMLEFT", titleLine, "BOTTOMLEFT", 0, 0)
    rule:SetPoint("BOTTOMRIGHT", titleLine, "BOTTOMRIGHT", 0, 0)
    if options.hideTitleLine then titleLine:Hide() end

    local scroll = TC.MakeScrollPane(parent, nil, width, height)
    scroll:SetPoint("TOPLEFT", titleLine, "BOTTOMLEFT", 0, -10)
    scroll:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
    local child = scroll.child
    local lineMeasure = TC.MakeText(scroll, "GameFontHighlight", "Ag", TC.AppearanceValue("message"))
    lineMeasure:Hide()
    local style, rows, contentHeight = {}, {}, 2
    local queued, presented, committing
    local positionKey = thread and thread.key or ""
    view.readPositions = view.readPositions or {}
    local requested = view.readPositions[positionKey]
    if requested == nil then requested = true end
    local previous, rendered = nil, 0

    local function readStyle()
        style.message = TC.AppearanceValue("message")
        style.identity = TC.AppearanceValue("identity")
        style.messageGap = TC.AppearanceValue("messageGap")
        style.characterGap = TC.AppearanceValue("characterGap")
        style.paddingX = TC.AppearanceValue("bubblePadding")
        style.paddingY = TC.AppearanceValue("bubblePaddingVertical")
        style.opacity = TC.AppearanceValue("bubbleOpacity") / 100
        style.border = TC.AppearanceValue("bubbleBorder")
        style.boldNames = TC.AppearanceValue("boldNames")
        TC.SetFontSize(lineMeasure, style.message)
        style.line = math.max(style.message, math.ceil(lineMeasure:GetLineHeight() or style.message))
    end
    readStyle()

    local function place(entry)
        local row = entry.row
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -contentHeight)
        entry.height = row:Measure(width - 12, style) + style.characterGap
        contentHeight = contentHeight + entry.height
    end

    function scroll:IsAtLatest()
        local _, maximum = self.slider:GetMinMaxValues()
        return presented and self.slider:GetValue() >= maximum - 1
    end

    function scroll:RememberPosition()
        if thread and thread.isWhisper and thread.view ~= view then return end
        view.readPositions[positionKey] = requested
    end

    local function commit()
        if committing or not scroll:IsVisible() then return end
        local actualHeight = scroll:GetHeight()
        if not actualHeight or actualHeight <= 0 then return end
        scroll.viewHeight = actualHeight
        committing = true
        TC.SetScrollContent(scroll, contentHeight + 2, requested)
        committing = false
        local _, maximum = scroll.slider:GetMinMaxValues()
        local nativeRange = scroll.GetVerticalScrollRange and scroll:GetVerticalScrollRange()
        local nativeOffset = scroll.GetVerticalScroll and scroll:GetVerticalScroll()
        presented = (type(nativeRange) ~= "number" or math.abs(nativeRange - maximum) <= 1)
            and (type(nativeOffset) ~= "number" or math.abs(nativeOffset - scroll.slider:GetValue()) <= 1)
        return presented
    end

    function scroll:Present(markRead)
        commit()
        if markRead then self.pendingRead = true end
        if queued then return end
        queued = true
        C_Timer.After(0, function()
            queued = nil
            if not self:IsVisible() then return end
            if not commit() then return end
            if self.pendingRead and self:IsAtLatest() then
                if options.onRead then options.onRead(view, thread)
                else TC.MarkCurrentConversationRead() end
            end
            self.pendingRead = nil
        end)
    end

    scroll.slider:HookScript("OnValueChanged", function(self, value)
        if committing or not presented or not scroll:IsVisible() then return end
        requested = scroll:IsAtLatest() and true or value
        scroll:RememberPosition()
        if requested == true then TC.MarkCurrentConversationRead() end
    end)
    scroll:SetScript("OnHide", function(self)
        self:RememberPosition()
        presented = false
        self.pendingRead = nil
    end)
    scroll:SetScript("OnSizeChanged", function(self)
        if self:IsVisible() then
            self:Present()
        end
    end)
    scroll:SetScript("OnScrollRangeChanged", function(self)
        if not committing and self:IsVisible() then self:Present() end
    end)

    function scroll:Reflow(newWidth)
        width = newWidth
        child:SetWidth(width - 9)
        readStyle()
        contentHeight = 2
        for _, entry in ipairs(rows) do place(entry) end
        self:Present()
    end

    function scroll:AppendMessages()
        local pending
        for index = rendered + 1, #view.messages do
            local message = view.messages[index]
            if TC.IncludesMessage(view, thread, message) then
                local grouped = not message.system and previous ~= nil and message.conversation ~= nil
                    and previous.conversation == message.conversation and previous.author == message.author
                    and previous.own == message.own
                    and (not previous.authorGUID or not message.authorGUID or previous.authorGUID == message.authorGUID)
                if grouped then
                    if not pending then
                        pending = rows[#rows]
                        contentHeight = contentHeight - pending.height
                    end
                    pending.row:AddMessage(message)
                else
                    if pending then place(pending) end
                    pending = { row = createIntervention(child, message, tabColor, view, thread) }
                    rows[#rows + 1] = pending
                end
                if message.system then previous = nil else previous = message end
            end
        end
        rendered = #view.messages
        if pending then
            place(pending)
            if self:IsVisible() then self:Present(true) end
        end
    end
    scroll:AppendMessages()
    scroll.title = conversationTitle
    if not options.detached then TC.conversationFrames = { titleLine, scroll } end
    return scroll
end

function TC.SetConversationTitle(threadTitle)
    if TC.conversationTitle then
        TC.conversationTitle:SetText(threadTitle or (TC.activeView and TC.GetTabTitle(TC.activeView)) or "")
        local color = TC.activeTabColor or { 1, 0.75, 0.75 }
        TC.conversationTitle:SetTextColor(color[1], color[2], color[3])
    end
end
