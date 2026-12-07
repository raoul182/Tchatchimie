local TC = TchatchimieUI
local observing = false
local receiving = false

local function isProtected(value)
    if type(issecretvalue) ~= "function" then return false end
    local ok, secret = pcall(issecretvalue, value)
    return not ok or secret
end

local function colorComponent(value)
    if not isProtected(value) and type(value) == "number" and value >= 0 and value <= 1 then
        return value
    end
    return 1
end

local function observe(_, text, r, g, b, ...)
    if receiving or TC.reportingChatError or isProtected(text)
        or type(text) ~= "string" or text == "" then return end

    -- Blizzard's event paths set a chat type ID even when they omit the event name.
    -- Accept only untagged writes so event-backed lines stay on their original route.
    for i = 1, select("#", ...) do
        local value = select(i, ...)
        if isProtected(value) or (value ~= nil and value ~= 0) then return end
    end

    local message = {
        system = true,
        direct = true,
        text = text,
        time = date("%H:%M"),
        color = { colorComponent(r), colorComponent(g), colorComponent(b) },
    }
    receiving = true
    -- The observer must not propagate a rendering error to the original caller.
    local tab = TC.GetTabByRole("general") or TC.GetWritableFallbackTab()
    local view = tab and TC.views[tab.key]
    local thread = view and view.byKey["addon-notices"] and "addon-notices"
        or view and view.threads[1] and view.threads[1].key
    local ok = view and thread and pcall(TC.StoreMessage, view, thread, message)
    receiving = false
    if not ok then
        TC.directChatRenderErrors = (TC.directChatRenderErrors or 0) + 1
    end
end

local function install()
    if observing then return true end
    local frame = DEFAULT_CHAT_FRAME
    if frame and type(frame.AddMessage) == "function" and type(hooksecurefunc) == "function" then
        observing = pcall(hooksecurefunc, frame, "AddMessage", observe)
    end
    TC.directChatAvailable = observing
    return observing
end

if not install() then
    local startup = CreateFrame("Frame")
    startup:RegisterEvent("ADDON_LOADED")
    startup:RegisterEvent("PLAYER_LOGIN")
    startup:SetScript("OnEvent", function(self, event)
        if install() or event == "PLAYER_LOGIN" then self:UnregisterAllEvents() end
    end)
end
