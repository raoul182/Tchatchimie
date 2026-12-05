local _, TC = ...

local windows = {}
local total = 0
local lastTarget

TC.whisperWindows = windows

local function Color()
    local c = ChatTypeInfo and ChatTypeInfo.WHISPER
    if c then return c.r,c.g,c.b end
    return 1,0.5,1
end

local function CreateWindow(name)
    local key = name:lower()

    if windows[key] then
        return windows[key]
    end

    total = total + 1

    local r,g,b = Color()

    local w = TC.CreatePanel(
        UIParent,0.035,0.045,0.055,0.95
    )

    w.target = name
    w:SetSize(420,300)
    w:SetPoint(
        "CENTER",UIParent,"CENTER",
        180+(total%6)*24,
        100-(total%6)*30
    )

    w:SetFrameStrata("DIALOG")
    w:SetClampedToScreen(true)
    w:SetMovable(true)
    w:SetResizable(true)
    w:EnableMouse(true)
    w:SetBackdropBorderColor(r,g,b,0.8)

    if w.SetResizeBounds then
        w:SetResizeBounds(300,200,900,700)
    elseif w.SetMinResize then
        w:SetMinResize(300,200)
    end

    local header = CreateFrame("Frame",nil,w)
    header:SetPoint("TOPLEFT",8,-4)
    header:SetPoint("TOPRIGHT",-65,-4)
    header:SetHeight(28)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")

    header:SetScript("OnDragStart",function()
        w:StartMoving()
    end)

    header:SetScript("OnDragStop",function()
        w:StopMovingOrSizing()
    end)

    local title = header:CreateFontString(
        nil,"OVERLAY","GameFontNormalLarge"
    )

    title:SetPoint("LEFT",6,0)
    title:SetText(name)
    title:SetTextColor(r,g,b)

    local close = CreateFrame(
        "Button",nil,w,"UIPanelCloseButton"
    )

    close:SetPoint("TOPRIGHT",0,0)

    close:SetScript("OnClick",function()
        w:Hide()
    end)

    local minimize = CreateFrame(
        "Button",nil,w,"UIPanelButtonTemplate"
    )

    minimize:SetSize(26,22)
    minimize:SetPoint("RIGHT",close,"LEFT",0,0)
    minimize:SetText("-")

    local view = CreateFrame(
        "ScrollingMessageFrame",nil,w
    )

    view:SetPoint("TOPLEFT",12,-40)
    view:SetPoint("BOTTOMRIGHT",-12,72)
    view:SetFontObject(ChatFontNormal)
    view:SetJustifyH("LEFT")
    view:SetMaxLines(500)
    view:SetFading(false)
    view:EnableMouseWheel(true)

    if view.SetSpacing then
        view:SetSpacing(5)
    end

    view:SetScript("OnMouseWheel",function(self,delta)
        if delta > 0 then
            self:ScrollUp()
        else
            self:ScrollDown()
        end
    end)

    w.view = view

    local composer = TC.CreatePanel(
        w,0.08,0.1,0.12,0.95
    )

    composer:SetPoint("BOTTOMLEFT",10,12)
    composer:SetPoint("BOTTOMRIGHT",-10,12)
    composer:SetHeight(52)
    composer:SetBackdropBorderColor(r,g,b,0.65)

    local destination = composer:CreateFontString(
        nil,"OVERLAY","GameFontHighlight"
    )

    destination:SetPoint("TOPLEFT",8,-5)
    destination:SetText("À : "..name)
    destination:SetTextColor(r,g,b)

    local edit = CreateFrame("EditBox",nil,composer)

    edit:SetPoint("TOPLEFT",8,-23)
    edit:SetPoint("BOTTOMRIGHT",-8,4)
    edit:SetFontObject(ChatFontNormal)
    edit:SetTextColor(r,g,b)
    edit:SetTextInsets(3,3,2,2)
    edit:SetAutoFocus(false)
    edit:SetMaxBytes(255)
    edit:EnableMouse(true)

    w.edit = edit

    edit:SetScript("OnEscapePressed",function(self)
        self:ClearFocus()
    end)

    edit:SetScript("OnEnterPressed",function(self)
        local message = self:GetText()

        if not message or not message:find("%S") then
            return
        end

        local send = C_ChatInfo
            and C_ChatInfo.SendChatMessage
            or SendChatMessage

        if not send then
            print("Tchatchimie : envoi indisponible.")
            return
        end

        local ok,err = pcall(
            send,message,"WHISPER",nil,w.target
        )

        if not ok then
            print("Tchatchimie : "..tostring(err))
            return
        end

        self:SetText("")
        self:ClearFocus()
    end)

    local resize = CreateFrame("Button",nil,w)
    resize:SetSize(20,20)
    resize:SetPoint("BOTTOMRIGHT",0,0)

    resize:SetNormalTexture(
        "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up"
    )

    resize:SetScript("OnMouseDown",function()
        if not w.minimized then
            w:StartSizing("BOTTOMRIGHT")
        end
    end)

    resize:SetScript("OnMouseUp",function()
        w:StopMovingOrSizing()
    end)

    minimize:SetScript("OnClick",function()
        if w.minimized then
            w.minimized = false
            w:SetHeight(w.fullHeight or 300)
            view:Show()
            composer:Show()
            resize:Show()
            minimize:SetText("-")
        else
            w.fullHeight = w:GetHeight()
            w.minimized = true
            edit:ClearFocus()
            view:Hide()
            composer:Hide()
            resize:Hide()
            w:SetHeight(36)
            minimize:SetText("+")
        end
    end)

    w:SetScript("OnHide",function()
        edit:ClearFocus()
        w:StopMovingOrSizing()
    end)

    windows[key] = w

    w:Hide()

    return w
end

function TC.ShowWhisperWindow(name,focus)
    if type(name) ~= "string" or name == "" then
        return
    end

    local w = CreateWindow(name)

    w:Show()

    if focus and not w.minimized then
        w.edit:SetFocus()
    end

    return w
end

local function Receive(_,event,message,author)
    if type(message) ~= "string"
    or type(author) ~= "string"
    or author == "" then
        return
    end

    local incoming = event == "CHAT_MSG_WHISPER"
    local w = CreateWindow(author)
    local r,g,b = Color()

    lastTarget = author

    local prefix = incoming
        and "["..author.."]"
        or "[Moi]"

    w.view:AddMessage(
        prefix.." : "..message,r,g,b
    )

    if incoming then
        w:Show()
    end
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")

loader:SetScript("OnEvent",function(self)
    self:UnregisterAllEvents()

    self:RegisterEvent("CHAT_MSG_WHISPER")
    self:RegisterEvent("CHAT_MSG_WHISPER_INFORM")
    self:SetScript("OnEvent",Receive)

    C_Timer.After(1.5,function()
        TC.OpenWhisper = function(name)
            TC.ShowWhisperWindow(name,true)
        end
    end)

    SLASH_TCHATCHIMIEWHISPER1 = "/tcw"

    SlashCmdList.TCHATCHIMIEWHISPER = function(name)
        name = name:match("^%s*(.-)%s*$")

        if name == "" then
            name = lastTarget
        end

        if name then
            TC.ShowWhisperWindow(name,true)
        end
    end
end)