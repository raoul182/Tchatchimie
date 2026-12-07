local TC = TchatchimieUI

function TC.SetFontSize(text, size)
    local font, current, flags = text:GetFont()
    if font and current ~= size then text:SetFont(font, size, flags) end
end

function TC.FitSingleLine(region, value, width, preferredSize)
    width = math.max(1, width)
    region:SetText(value)
    region:SetWordWrap(false)
    region:SetNonSpaceWrap(false)
    region:SetMaxLines(1)
    region:SetWidth(width)
    region:SetHeight(0)

    local size = preferredSize
    TC.SetFontSize(region, size)

    local measured = region:GetUnboundedStringWidth() or 0
    if measured > width then
        size = math.max(1, math.floor(size * width / measured))
        TC.SetFontSize(region, size)

        while size > 1 and region:GetUnboundedStringWidth() > width do
            size = size - 1
            TC.SetFontSize(region, size)
        end
    end

    return math.max(size, math.ceil(region:GetStringHeight() or size))
end

function TC.LayoutWrappedText(region, value, width, size)
    TC.SetFontSize(region, size)
    region:SetWidth(width)
    region:SetMaxLines(0)
    region:SetWordWrap(true)
    region:SetNonSpaceWrap(true)
    region:SetJustifyV("TOP")
    -- Let the native FontString determine its height from the final width and text.
    region:SetHeight(0)
    region:SetText(value)
    return math.ceil(math.max(size, region:GetHeight() or 0, region:GetStringHeight(),
        (region:GetNumLines() or 0) * (region:GetLineHeight() or size)))
end

TC.colors = {
    gold = { 1.00, 0.64, 0.10 },
    goldBright = { 1.00, 0.78, 0.24 },
    goldDim = { 0.42, 0.28, 0.10 },
    dark = { 0.025, 0.027, 0.032 },
    panel = { 0.045, 0.047, 0.052 },
    text = { 0.93, 0.93, 0.93 },
    muted = { 0.58, 0.58, 0.60 },
    rose = { 0.96, 0.35, 0.55 },
}

function TC.MakeText(parent, template, text, size, color)
    local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontNormal")
    if size then
        local font, _, flags = fs:GetFont()
        if font then
            fs:SetFont(font, size, flags)
        end
    end
    fs:SetText(text or "")
    if color then
        fs:SetTextColor(color[1], color[2], color[3])
    end
    return fs
end

function TC.MakeLine(parent, color, height)
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(color[1], color[2], color[3], 1)
    line:SetHeight(height or 1)
    return line
end

local function ensureBackdropMethods(frame)
    if type(frame.SetBackdrop) == "function"
        and type(frame.SetBackdropColor) == "function"
        and type(frame.SetBackdropBorderColor) == "function" then
        return true
    end

    -- Some Forever builds expose backdrop functions only through the Blizzard mixin.
    if type(BackdropTemplateMixin) == "table" then
        if type(Mixin) == "function" then
            Mixin(frame, BackdropTemplateMixin)
        else
            for key, value in pairs(BackdropTemplateMixin) do
                if frame[key] == nil then frame[key] = value end
            end
        end
        if type(frame.OnBackdropLoaded) == "function" then
            pcall(frame.OnBackdropLoaded, frame)
        end
    end

    return type(frame.SetBackdrop) == "function"
        and type(frame.SetBackdropColor) == "function"
        and type(frame.SetBackdropBorderColor) == "function"
end

local function solidTexture(frame, layer)
    local texture = frame:CreateTexture(nil, layer or "BACKGROUND")
    texture:SetTexture("Interface\\Buttons\\WHITE8X8")
    return texture
end

function TC.ApplyBackdrop(frame, bgFile, edgeFile, edgeSize, inset)
    if ensureBackdropMethods(frame) then
        local ok = pcall(frame.SetBackdrop, frame, {
            bgFile = bgFile or "Interface\\Buttons\\WHITE8X8",
            edgeFile = edgeFile or "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true,
            tileSize = 16,
            edgeSize = edgeSize or 12,
            insets = inset or { left = 3, right = 3, top = 3, bottom = 3 },
        })
        if ok then
            frame._tcNativeBackdrop = true
            return
        end
    end

    -- Compatibility fallback for raw frames without SetBackdrop* methods.
    local panel = { background = solidTexture(frame), edges = {} }
    panel.background:SetAllPoints(frame)
    local thickness = math.max(1, math.min(3, math.floor((edgeSize or 2) / 5)))
    for index = 1, 4 do panel.edges[index] = solidTexture(frame, "BORDER") end
    panel.edges[1]:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    panel.edges[1]:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    panel.edges[1]:SetHeight(thickness)
    panel.edges[2]:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    panel.edges[2]:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    panel.edges[2]:SetHeight(thickness)
    panel.edges[3]:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    panel.edges[3]:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    panel.edges[3]:SetWidth(thickness)
    panel.edges[4]:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    panel.edges[4]:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    panel.edges[4]:SetWidth(thickness)
    frame._tcBackdropFallback = panel
end

function TC.SetPanelColor(frame, r, g, b, a)
    if frame._tcNativeBackdrop and type(frame.SetBackdropColor) == "function" then
        pcall(frame.SetBackdropColor, frame, r, g, b, a)
    elseif frame._tcBackdropFallback then
        frame._tcBackdropFallback.background:SetVertexColor(r, g, b, a or 1)
    end
end

function TC.SetPanelBorderColor(frame, r, g, b, a)
    if frame._tcNativeBackdrop and type(frame.SetBackdropBorderColor) == "function" then
        pcall(frame.SetBackdropBorderColor, frame, r, g, b, a)
    elseif frame._tcBackdropFallback then
        for _, edge in ipairs(frame._tcBackdropFallback.edges) do
            edge:SetVertexColor(r, g, b, a or 1)
        end
    end
end

function TC.SetBubbleBorder(frame, enabled)
    if frame._tcNativeBackdrop and type(frame.SetBackdrop) == "function" then
        local ok = pcall(frame.SetBackdrop, frame, {
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = enabled and "Interface\\Tooltips\\UI-Tooltip-Border" or nil,
            tile = true,
            tileSize = 16,
            edgeSize = 7,
            insets = { left = 2, right = 2, top = 2, bottom = 2 },
        })
        if ok then
            frame:SetBackdropBorderColor(0.52, 0.48, 0.40, enabled and 1 or 0)
            return
        end
    end
    if frame._tcBackdropFallback then
        for _, edge in ipairs(frame._tcBackdropFallback.edges) do
            if enabled then edge:Show() else edge:Hide() end
        end
    end
end

function TC.MakeButton(parent, text, width, height, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, height)
    TC.ApplyBackdrop(b, "Interface\\Buttons\\WHITE8X8", "Interface\\Tooltips\\UI-Tooltip-Border", 10)
    TC.SetPanelColor(b, 0.06, 0.06, 0.065, 0.95)
    TC.SetPanelBorderColor(b, 0.75, 0.52, 0.18, 1)
    b.label = TC.MakeText(b, "GameFontNormal", text or "", 15, TC.colors.text)
    b.label:SetPoint("CENTER")
    b:SetScript("OnClick", onClick or function() end)
    b:SetScript("OnEnter", function(self)
        TC.SetPanelColor(self, 0.17, 0.12, 0.06, 1)
    end)
    b:SetScript("OnLeave", function(self)
        TC.SetPanelColor(self, 0.06, 0.06, 0.065, 0.95)
    end)
    return b
end

function TC.MakeScrollPane(parent, name, width, height)
    local scroll = CreateFrame("ScrollFrame", name, parent)
    scroll:SetSize(width, height)
    scroll:EnableMouseWheel(true)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(width - 9, height)
    scroll:SetScrollChild(child)

    local track = scroll:CreateTexture(nil, "BACKGROUND")
    track:SetColorTexture(0.15, 0.16, 0.17, 0.65)
    track:SetWidth(2)
    track:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", -1, -3)
    track:SetPoint("BOTTOMRIGHT", scroll, "BOTTOMRIGHT", -1, 3)

    local slider = CreateFrame("Slider", nil, scroll)
    slider:SetOrientation("VERTICAL")
    slider:SetWidth(7)
    slider:SetPoint("TOP", track, "TOP", 0, 0)
    slider:SetPoint("BOTTOM", track, "BOTTOM", 0, 0)
    slider:SetMinMaxValues(0, 0)
    slider:SetValue(0)
    slider:SetValueStep(1)
    slider:SetThumbTexture("Interface\\Buttons\\WHITE8X8")
    local thumb = slider:GetThumbTexture()
    if thumb then
        thumb:SetSize(3, 23)
        thumb:SetColorTexture(0.33, 0.34, 0.36, 0.9)
        slider:SetScript("OnEnter", function() thumb:SetColorTexture(0.48, 0.49, 0.51, 0.95) end)
        slider:SetScript("OnLeave", function() thumb:SetColorTexture(0.33, 0.34, 0.36, 0.9) end)
    end
    slider:SetScript("OnValueChanged", function(self, value)
        scroll:SetVerticalScroll(value)
    end)
    scroll:SetScript("OnMouseWheel", function(_, delta)
        local value = slider:GetValue() - (delta * 42)
        local _, maximum = slider:GetMinMaxValues()
        slider:SetValue(math.max(0, math.min(maximum, value)))
    end)
    scroll.slider = slider
    scroll.track = track
    scroll.child = child
    scroll.viewHeight = height
    scroll.contentHeight = 0
    track:Hide()
    slider:Hide()
    return scroll
end

function TC.SetScrollContent(scroll, contentHeight, requested)
    scroll.contentHeight = contentHeight
    local child = scroll.child
    child:SetHeight(math.max(contentHeight, scroll.viewHeight))
    local maxScroll = math.max(0, contentHeight - scroll.viewHeight)
    local offset = requested == true and maxScroll or (type(requested) == "number" and requested or scroll.slider:GetValue())
    offset = math.max(0, math.min(maxScroll, offset))
    scroll.slider:SetMinMaxValues(0, maxScroll)
    scroll.slider:SetValue(offset)
    if scroll.UpdateScrollChildRect then scroll:UpdateScrollChildRect() end
    scroll:SetVerticalScroll(offset)
    if maxScroll == 0 then
        scroll.slider:Hide()
        scroll.track:Hide()
    else
        scroll.slider:Show()
        scroll.track:Show()
    end
end
