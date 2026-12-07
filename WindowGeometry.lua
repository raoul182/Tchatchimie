local TC = TchatchimieUI

local function clamp(value, minimum, maximum)
    return math.max(minimum, math.min(value, maximum))
end

local function number(value, fallback)
    if type(value) == "number" and value > -math.huge and value < math.huge then return value end
    return fallback
end

function TC.GetWindowLayout(width, height, split)
    local barWidth = width - 12
    local tabHeight = clamp(width * 0.07, 32, 64)
    local commandWidth = clamp(width * 0.073, 28, 62)
    local minLeft = math.min(92, barWidth * 0.30)
    local minRight = math.min(184, barWidth * 0.51)
    local maxLeft = math.min(barWidth - minRight, barWidth - 2 * commandWidth - 4 * 26)
    local left = clamp(barWidth * number(split, 0.285), minLeft, math.max(minLeft, maxLeft))
    local top = TC.locked and 10 or 44
    local bottom = tabHeight + 14
    local composer = TC.AppearanceValue("input") + 12
    return {
        barWidth = barWidth, tabHeight = tabHeight, commandWidth = commandWidth, left = left,
        top = top, bottom = bottom, composer = composer,
        contentHeight = height - top - bottom, rightWidth = width - left - 22,
        messageHeight = height - top - bottom - composer - 24,
    }
end

function TC.SetupWindowGeometry(frame)
    if type(TC.db.window) ~= "table" then TC.db.window = {} end
    local saved = TC.db.window
    TC.locked = saved.locked ~= false
    frame:SetClampedToScreen(true)
    frame:SetDontSavePosition(true)

    local function fit(useSaved)
        local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
        local minW, minH = math.min(350, sw), math.min(200, sh)
        frame:SetResizeBounds(minW, minH, sw, sh)
        local width, height, x, y = frame:GetWidth(), frame:GetHeight(), frame:GetLeft(), frame:GetBottom()
        if useSaved then width, height, x, y = saved.width, saved.height, saved.x, saved.y end
        width = clamp(number(width, 720), minW, sw)
        height = clamp(number(height, 460), minH, sh)
        x = number(x, (sw - width) / 2)
        y = number(y, (sh - height) / 2)
        if x >= sw or y >= sh or x + width <= 0 or y + height <= 0 then
            x, y = (sw - width) / 2, (sh - height) / 2
        end
        x, y = clamp(x, 0, sw - width), clamp(y, 0, sh - height)
        if frame:GetWidth() ~= width or frame:GetHeight() ~= height then frame:SetSize(width, height) end
        frame:ClearAllPoints()
        frame:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
        saved.x, saved.y, saved.width, saved.height = x, y, width, height
    end
    fit(true)
    return saved, fit
end

function TC.AttachMedallionDrag(logo, frame, fit)
    local startX, startY, originalX, originalY
    local dragging = false
    local function finish(click)
        if not startX then return end
        startX = nil
        logo:SetScript("OnUpdate", nil)
        if dragging then
            dragging = false
            fit(false)
        elseif click and logo:IsMouseOver() then
            TC.Toggle()
        end
    end

    local function move()
        local x, y = GetCursorPosition()
        local dx, dy = x - startX, y - startY
        if not dragging and dx * dx + dy * dy < 36 then return end
        dragging = true
        local scale = UIParent:GetEffectiveScale()
        local left = clamp(originalX + dx / scale, 0, UIParent:GetWidth() - frame:GetWidth())
        local bottom = clamp(originalY + dy / scale, 0, UIParent:GetHeight() - frame:GetHeight())
        frame:ClearAllPoints()
        frame:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left, bottom)
    end

    logo:SetScript("OnMouseDown", function(_, button)
        if button ~= "LeftButton" or startX then return end
        originalX, originalY = frame:GetLeft(), frame:GetBottom()
        if not originalX or not originalY then return end
        startX, startY = GetCursorPosition()
        logo:SetScript("OnUpdate", function()
            if IsMouseButtonDown("LeftButton") then move() else finish(false) end
        end)
    end)
    logo:SetScript("OnMouseUp", function(_, button)
        if button ~= "LeftButton" or not startX then return end
        move()
        finish(true)
    end)
    logo:SetScript("OnHide", function() finish(false) end)
end

function TC.AttachWindowControls(frame, dragBar, splitter, saved, fit, layout, lockIcon)
    local handles = {}
    local dragging

    local function finish()
        if not dragging then return end
        local action = dragging
        dragging = nil
        splitter:SetScript("OnUpdate", nil)
        if action ~= "split" then frame:StopMovingOrSizing() end
        fit(false)
        layout(true)
    end

    local function start(widget, action, point)
        widget:EnableMouse(true)
        widget:SetScript("OnMouseDown", function(_, button)
            if TC.locked or dragging or button ~= "LeftButton" then return end
            dragging = action
            if action == "move" then
                frame:StartMoving()
            elseif action == "size" then
                frame:StartSizing(point)
            else
                local startX = GetCursorPosition() / frame:GetEffectiveScale()
                local startLeft = TC.GetWindowLayout(frame:GetWidth(), frame:GetHeight(), saved.split).left
                splitter:SetScript("OnUpdate", function()
                    if not IsMouseButtonDown("LeftButton") then finish(); return end
                    local cursorX = GetCursorPosition() / frame:GetEffectiveScale()
                    local width, height = frame:GetWidth(), frame:GetHeight()
                    local wanted = (startLeft + cursorX - startX) / (width - 12)
                    local left = TC.GetWindowLayout(width, height, wanted).left
                    saved.split = left / (width - 12)
                    layout(false)
                end)
            end
        end)
        widget:SetScript("OnMouseUp", function(_, button) if button == "LeftButton" then finish() end end)
    end

    start(dragBar, "move")
    start(splitter, "split")
    local function handle(point, from, to, w, h)
        local grip = CreateFrame("Frame", nil, frame)
        grip:SetFrameLevel(frame:GetFrameLevel() + 20)
        if not to then
            grip:SetPoint(point, frame, point)
            grip:SetSize(w, h)
        elseif w then
            grip:SetPoint(from, frame, from, 0, -10)
            grip:SetPoint(to, frame, to, 0, 10)
            grip:SetWidth(w)
        else
            grip:SetPoint(from, frame, from, 10, 0)
            grip:SetPoint(to, frame, to, -10, 0)
            grip:SetHeight(h)
        end
        local accent = grip:CreateTexture(nil, "OVERLAY")
        accent:SetColorTexture(0.94, 0.72, 0.30, 0.85)
        accent:SetPoint("CENTER")
        accent:SetSize(w and 2 or 24, h and 2 or 24)
        if not to then accent:SetSize(5, 5) end
        handles[#handles + 1] = grip
        start(grip, "size", point)
    end
    handle("TOP", "TOPLEFT", "TOPRIGHT", nil, 7)
    handle("BOTTOM", "BOTTOMLEFT", "BOTTOMRIGHT", nil, 7)
    handle("LEFT", "TOPLEFT", "BOTTOMLEFT", 7)
    handle("RIGHT", "TOPRIGHT", "BOTTOMRIGHT", 7)
    for _, corner in ipairs({ "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }) do
        handle(corner, nil, nil, 10, 10)
    end

    function frame:ApplyLock()
        finish()
        frame:SetMovable(not TC.locked)
        frame:SetResizable(not TC.locked)
        dragBar:EnableMouse(not TC.locked)
        splitter:SetShown(not TC.locked)
        for _, grip in ipairs(handles) do grip:SetShown(not TC.locked) end
        lockIcon()
        saved.locked = TC.locked
        layout(true)
    end
    frame:SetScript("OnSizeChanged", function()
        layout(dragging ~= "size")
    end)
    frame:SetScript("OnHide", finish)
    frame:RegisterEvent("DISPLAY_SIZE_CHANGED")
    frame:RegisterEvent("UI_SCALE_CHANGED")
    frame:SetScript("OnEvent", function()
        finish()
        fit(false)
        layout(true)
    end)
    frame:ApplyLock()
end
