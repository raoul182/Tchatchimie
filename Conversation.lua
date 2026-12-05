local TC = TchatchimieUI

local BODY_SIZE = 25
local HEADER_SIZE = 20
local HEADER_LINE_HEIGHT = 24
local GROUP_GAP = 1
local SPEAKER_GAP = 8
local PORTRAIT_SIZE = 36
local PORTRAIT_GAP = 10

local function rgbHex(color)
    return string.format("%02x%02x%02x",
        math.floor(color[1] * 255 + 0.5),
        math.floor(color[2] * 255 + 0.5),
        math.floor(color[3] * 255 + 0.5))
end

local function messageColor(message)
    local info = type(ChatTypeInfo) == "table" and ChatTypeInfo[message.chatType or "SYSTEM"]
    if type(info) == "table" and type(info.r) == "number" and type(info.g) == "number" and type(info.b) == "number" then
        return info.r, info.g, info.b
    end
    local color = message.color or { 0.85, 0.85, 0.85 }
    return color[1], color[2], color[3]
end

local function measureLines(text, width, fontSize)
    local charsPerLine = math.max(12, math.floor((width - 34) / (fontSize * 0.54)))
    local count = 0
    for line in string.gmatch((text or "") .. "\n", "(.-)\n") do
        count = count + math.max(1, math.ceil(string.len(line) / charsPerLine))
    end
    return count, charsPerLine
end

local function measuredBubbleWidth(text, maximum)
    local longest = 0
    for line in string.gmatch((text or "") .. "\n", "(.-)\n") do
        longest = math.max(longest, string.len(line))
    end
    return math.min(maximum, math.max(250, longest * BODY_SIZE * 0.53 + 42))
end

local function makePortrait(parent, path, side, rowWidth, bubbleTop)
    local holder = CreateFrame("Frame", nil, parent, "TooltipBackdropTemplate")
    holder:SetSize(PORTRAIT_SIZE, PORTRAIT_SIZE)
    local x = side == "LEFT" and 0 or rowWidth - PORTRAIT_SIZE
    holder:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -(bubbleTop + 8))
    holder:SetFrameLevel(parent:GetFrameLevel() + 6)
    TC.ApplyBackdrop(holder, "Interface\\Buttons\\WHITE8X8", "Interface\\Tooltips\\UI-Tooltip-Border", 11)
    TC.SetPanelColor(holder, 0.035, 0.035, 0.04, 1)
    TC.SetPanelBorderColor(holder, 0.88, 0.62, 0.20, 1)
    local icon = holder:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", holder, "TOPLEFT", 3, -3)
    icon:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", -3, 3)
    icon:SetTexture(path)
    return holder
end

local function messageHeader(message)
    local nameColor = rgbHex(message.classColor or { 0.9, 0.9, 0.9 })
    local neutral = "|cffaaaaaa"
    if message.own then
        return neutral .. (message.time or "") .. "|r   |   " .. "|cff" .. nameColor .. message.author .. "|r"
    end
    return "|cff" .. nameColor .. message.author .. "|r   |   " .. neutral .. (message.time or "") .. "|r"
end

local function createSystemMessage(parent, message, width, y)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(width, 31)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)
    local text = TC.MakeText(row, "GameFontNormal", message.text, 23)
    text:SetPoint("TOPLEFT", row, "TOPLEFT", 12, -1)
    text:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -8, 1)
    text:SetJustifyH("LEFT")
    text:SetJustifyV("MIDDLE")
    text:SetWordWrap(false)
    local r, g, b = messageColor(message)
    text:SetTextColor(r, g, b)
    return 34
end

local function createMessage(parent, message, width, y, tabColor, grouped)
    if message.system then return createSystemMessage(parent, message, width, y) end

    local own = message.own == true
    local header = not grouped and messageHeader(message) or nil
    local headerLines = 1
    if header then
        local visibleHeader = string.gsub(string.gsub(header, "|c%x%x%x%x%x%x", ""), "|r", "")
        local _, charsPerLine = measureLines(visibleHeader, width - 8, HEADER_SIZE)
        headerLines = math.max(1, math.ceil(string.len(visibleHeader) / charsPerLine))
    end
    local outerSpace = PORTRAIT_SIZE + PORTRAIT_GAP + 12
    local maxBubbleWidth = math.max(200, width - outerSpace)
    local bubbleWidth = measuredBubbleWidth(message.text, maxBubbleWidth)
    local bubbleX = own and (width - outerSpace - bubbleWidth) or outerSpace
    local headerHeight = HEADER_LINE_HEIGHT * headerLines
    local bubbleTop = grouped and 0 or (headerHeight + 3)
    local bodyLines = measureLines(message.text, bubbleWidth, BODY_SIZE)
    local bubbleHeight = math.max(42, bodyLines * 27 + 10)
    local rowHeight = bubbleTop + bubbleHeight + 3

    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(width, rowHeight)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, y)

    local bubble = CreateFrame("Frame", nil, row, "TooltipBackdropTemplate")
    bubble:SetSize(bubbleWidth, bubbleHeight)
    bubble:SetPoint("TOPLEFT", row, "TOPLEFT", bubbleX, -bubbleTop)
    bubble:SetFrameLevel(row:GetFrameLevel() + 2)
    TC.ApplyBackdrop(bubble, "Interface\\Buttons\\WHITE8X8", "Interface\\Tooltips\\UI-Tooltip-Border", 13)
    if own then
        local tint = tabColor or { 1, 0.75, 0.75 }
        TC.SetPanelColor(bubble, tint[1] * 0.18, tint[2] * 0.065, tint[3] * 0.085, 1)
        TC.SetPanelBorderColor(bubble, tint[1] * 0.70, tint[2] * 0.40, tint[3] * 0.47, 1)
    else
        TC.SetPanelColor(bubble, 0.13, 0.135, 0.145, 1)
        TC.SetPanelBorderColor(bubble, 0.45, 0.46, 0.49, 1)
    end

    local body = TC.MakeText(bubble, "GameFontHighlight", message.text, BODY_SIZE, { 0.97, 0.97, 0.98 })
    body:SetPoint("TOPLEFT", bubble, "TOPLEFT", 14, -7)
    body:SetPoint("BOTTOMRIGHT", bubble, "BOTTOMRIGHT", -14, 6)
    body:SetJustifyH("LEFT")
    body:SetJustifyV("MIDDLE")
    body:SetWordWrap(true)

    if not grouped then
        local metaLayer = CreateFrame("Frame", nil, row)
        metaLayer:SetAllPoints(row)
        metaLayer:SetFrameLevel(row:GetFrameLevel() + 8)
        local meta = TC.MakeText(metaLayer, "GameFontNormal", header, HEADER_SIZE, { 0.9, 0.9, 0.9 })
        meta:SetPoint("TOPLEFT", row, "TOPLEFT", 2, -1)
        meta:SetPoint("TOPRIGHT", row, "TOPRIGHT", -2, -1)
        meta:SetHeight(headerHeight)
        meta:SetJustifyH(own and "RIGHT" or "LEFT")
        meta:SetJustifyV("TOP")
        meta:SetWordWrap(true)
        if message.portrait then makePortrait(row, message.portrait, own and "RIGHT" or "LEFT", width, bubbleTop) end
    end

    return rowHeight
end

function TC.BuildConversation(parent, width, height, view, tabColor)
    local titleLine = CreateFrame("Frame", nil, parent)
    titleLine:SetHeight(56)
    titleLine:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    titleLine:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, 0)
    TC.conversationTitle = TC.MakeText(titleLine, "GameFontNormalLarge", view.title, 33, tabColor)
    TC.conversationTitle:SetPoint("LEFT", titleLine, "LEFT", 0, -2)
    TC.conversationTitle:SetJustifyH("LEFT")
    local rule = TC.MakeLine(titleLine, { 0.42, 0.36, 0.27 }, 2)
    rule:SetPoint("BOTTOMLEFT", titleLine, "BOTTOMLEFT", 0, 0)
    rule:SetPoint("BOTTOMRIGHT", titleLine, "BOTTOMRIGHT", 0, 0)

    local scroll = TC.MakeScrollPane(parent, nil, width, height)
    scroll:SetPoint("TOPLEFT", titleLine, "BOTTOMLEFT", 0, -10)
    scroll:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
    local child = scroll.child
    local y = -5
    local total = 0
    local previous
    local rendered = 0
    function scroll:AppendMessages()
        local _, maximum = self.slider:GetMinMaxValues()
        local atEnd = self.slider:GetValue() >= maximum - 1
        for index = rendered + 1, #view.messages do
            local message = view.messages[index]
            local grouped = not message.system and previous ~= nil and previous.conversation == message.conversation and previous.author == message.author and previous.class == message.class and previous.own == message.own
            local rowHeight = createMessage(child, message, width - 18, y, tabColor, grouped)
            local gap = grouped and GROUP_GAP or SPEAKER_GAP
            y = y - rowHeight - gap
            total = total + rowHeight + gap
            if message.system then previous = nil else previous = message end
        end
        rendered = #view.messages
        TC.SetScrollContent(self, total + 8)
        if atEnd then
            local _, bottom = self.slider:GetMinMaxValues()
            self.slider:SetValue(bottom)
        end
    end
    scroll:AppendMessages()
    TC.conversationFrames = { titleLine, scroll }
    return scroll
end

function TC.SetConversationTitle(threadTitle)
    if TC.conversationTitle then
        TC.conversationTitle:SetText(threadTitle or (TC.activeView and TC.activeView.title) or "")
        local color = TC.activeTabColor or { 1, 0.75, 0.75 }
        TC.conversationTitle:SetTextColor(color[1], color[2], color[3])
    end
end
