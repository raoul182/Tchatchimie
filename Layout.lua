local _, TC = ...

local function Panel(parent,r,g,b,a)
    local frame = CreateFrame(
        "Frame",nil,parent,"BackdropTemplate"
    )

    frame:SetBackdrop({
        bgFile="Interface\\Buttons\\WHITE8X8",
        edgeFile="Interface\\Buttons\\WHITE8X8",
        edgeSize=1
    })

    frame:SetBackdropColor(r,g,b,a)
    frame:SetBackdropBorderColor(0.3,0.33,0.36,0.8)

    return frame
end

TC.CreatePanel = Panel

function TC.SetExpanded(value)
    TC.expanded = value

    if value then
        TC.panel:Show()
    else
        TC.panel:Hide()
    end
end

function TC.UpdateMessageArea()
    TC.view:ClearAllPoints()

    TC.view:SetPoint(
        "TOPLEFT",TC.panel,"TOPLEFT",14,-14
    )

    if TC.writing then
        TC.view:SetPoint(
            "BOTTOMRIGHT",TC.composer,"TOPRIGHT",-14,10
        )
    else
        TC.view:SetPoint(
            "BOTTOMRIGHT",TC.panel,"BOTTOMRIGHT",-14,14
        )
    end
end

function TC.InitializeLayout()
    local cfg = TC.db.layout

    local root = CreateFrame(
        "Frame","TchatchimieRoot",UIParent
    )

    root:SetSize(cfg.width,44)
    root:SetPoint(
        "BOTTOMLEFT",UIParent,"BOTTOMLEFT",cfg.x,cfg.y
    )

    root:SetClampedToScreen(true)
    root:SetMovable(true)
    root:EnableMouse(true)
    root:RegisterForDrag("RightButton")

    root:SetScript("OnDragStart",function(self)
        if IsAltKeyDown() then
            self:StartMoving()
        end
    end)

    root:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing()
        cfg.x = self:GetLeft()
        cfg.y = self:GetBottom()
    end)

    TC.root = root

    local panel = Panel(root,0.035,0.045,0.055,0.76)

    panel:SetPoint(
        "BOTTOMLEFT",root,"TOPLEFT",0,8
    )

    panel:SetPoint(
        "BOTTOMRIGHT",root,"TOPRIGHT",0,8
    )

    panel:SetHeight(cfg.height)
    panel:EnableMouse(true)

    TC.panel = panel

    local composer = Panel(panel,0.08,0.1,0.12,0.95)

    composer:SetPoint(
        "BOTTOMLEFT",panel,"BOTTOMLEFT",10,10
    )

    composer:SetPoint(
        "BOTTOMRIGHT",panel,"BOTTOMRIGHT",-10,10
    )

    composer:SetHeight(64)
    composer:Hide()

    TC.composer = composer

    local label = composer:CreateFontString(
        nil,"OVERLAY","GameFontNormal"
    )

    label:SetPoint("TOPLEFT",12,-8)
    label:SetPoint("TOPRIGHT",-12,-8)
    label:SetJustifyH("LEFT")

    TC.destinationLabel = label

    local view = CreateFrame(
        "ScrollingMessageFrame",nil,panel
    )

    view:SetFontObject(ChatFontNormal)

    local font,_,flags = ChatFontNormal:GetFont()

    if font then
        view:SetFont(font,16,flags)
    end
    view:SetJustifyH("LEFT")
    view:SetMaxLines(500)
    view:SetFading(false)
    view:EnableMouse(true)
    view:EnableMouseWheel(true)

    if view.SetSpacing then
        view:SetSpacing(6)
    end

    if view.SetHyperlinksEnabled then
        view:SetHyperlinksEnabled(true)
    end

    view:SetScript("OnMouseWheel",function(self,delta)
        if delta > 0 then
            self:ScrollUp()
        else
            self:ScrollDown()
        end
    end)

    view:SetScript("OnHyperlinkClick",function(_,link,text,button)
        if TC.HandleHyperlink then
            TC.HandleHyperlink(link,text,button)
        else
            SetItemRef(link,text,button,ChatFrame1)
        end
    end)

    TC.view = view

    TC.UpdateMessageArea()
    TC.SetExpanded(false)

    local elapsed = 0
    local outside = 0

    root:SetScript("OnUpdate",function(_,dt)
        elapsed = elapsed + dt

        if elapsed < 0.05 then return end

        local step = elapsed
        elapsed = 0

        local x,y = GetCursorPosition()
        local scale = panel:GetEffectiveScale()

        x = x/scale
        y = y/scale

        local l,r = panel:GetLeft(),panel:GetRight()
        local b,t = panel:GetBottom(),panel:GetTop()

        local overConversation =
            l and r and b and t
            and x >= l and x <= r
            and y >= b and y <= t

        local over = root:IsMouseOver()
            or overConversation

        if over or TC.writing then
            outside = 0
            TC.SetExpanded(true)
        else
            outside = outside + step

            if outside > 0.35 then
                TC.SetExpanded(false)
            end
        end
    end)
end

function TC.HideNativeChat()
    TC.nativeFrames = {}

    local function HideFrame(frame)
        if not frame then return end

        TC.nativeFrames[frame] = {
            alpha = frame:GetAlpha(),
            mouse = frame:IsMouseEnabled()
        }

        frame:SetAlpha(0)
        frame:EnableMouse(false)
    end

    for i=1,(NUM_CHAT_WINDOWS or 10) do
        HideFrame(_G["ChatFrame"..i])
        HideFrame(_G["ChatFrame"..i.."Tab"])
        HideFrame(_G["ChatFrame"..i.."ButtonFrame"])
    end

    HideFrame(ChatFrameMenuButton)
    HideFrame(GeneralDockManager)
end