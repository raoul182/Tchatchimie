local _, TC = ...

local copyWindow
local copyEdit
local copyScroll
local copyTitle
local copyMeasure

function TC.HandleHyperlink(link,text,button)
    local name = link:match("^player:([^:]+)")

    if name and button == "LeftButton"
    and not IsModifiedClick() then
        TC.OpenWhisper(name)
        return
    end

    SetItemRef(link,text,button,ChatFrame1)
end

local function PlainText(text)
    text = tostring(text or "")

    text = text:gsub("|H.-|h(.-)|h","%1")
    text = text:gsub("|c%x%x%x%x%x%x%x%x","")
    text = text:gsub("|r","")
    text = text:gsub("|T.-|t","")
    text = text:gsub("|A.-|a","")

    return text
end

local function CreateCopyWindow()
    local frame = TC.CreatePanel(
        UIParent,0.035,0.045,0.055,0.98
    )

    frame:SetSize(760,480)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")

    frame:SetScript("OnDragStart",function(self)
        self:StartMoving()
    end)

    frame:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing()
    end)

    local title = frame:CreateFontString(
        nil,"OVERLAY","GameFontNormalLarge"
    )

    title:SetPoint("TOPLEFT",20,-16)

    copyTitle = title

    local close = CreateFrame(
        "Button",nil,frame,"UIPanelCloseButton"
    )

    close:SetPoint("TOPRIGHT",-5,-5)

    local scroll = CreateFrame(
        "ScrollFrame",nil,frame,
        "UIPanelScrollFrameTemplate"
    )

    scroll:SetPoint("TOPLEFT",20,-50)
    scroll:SetPoint("BOTTOMRIGHT",-35,60)

    local edit = CreateFrame("EditBox",nil,scroll)

    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetFontObject(ChatFontNormal)
    edit:SetJustifyH("LEFT")
    edit:SetJustifyV("TOP")
    edit:SetTextInsets(5,5,5,5)
    edit:EnableMouse(true)
    edit:SetWidth(690)
    edit:SetHeight(370)

    local font,_,flags = ChatFontNormal:GetFont()

    if font then
        edit:SetFont(font,16,flags)
    end

    scroll:SetScrollChild(edit)

    local measure = frame:CreateFontString(
        nil,"ARTWORK"
    )

    measure:SetFontObject(ChatFontNormal)

    if font then
        measure:SetFont(font,16,flags)
    end

    measure:SetWidth(680)
    measure:SetWordWrap(true)
    measure:SetAlpha(0)

    edit:SetScript(
        "OnCursorChanged",
        function(_,x,y,width,height)
            local top = -y
            local current = scroll:GetVerticalScroll()
            local visible = scroll:GetHeight()

            if top < current then
                scroll:SetVerticalScroll(
                    math.max(0,top)
                )
            elseif top+height > current+visible then
                scroll:SetVerticalScroll(
                    math.min(
                        scroll:GetVerticalScrollRange(),
                        top+height-visible
                    )
                )
            end
        end
    )

    edit:SetScript("OnEscapePressed",function()
        frame:Hide()
    end)

    local selectAll = CreateFrame(
        "Button",nil,frame,"UIPanelButtonTemplate"
    )

    selectAll:SetSize(180,30)
    selectAll:SetPoint("BOTTOMLEFT",20,16)
    selectAll:SetText("Tout sélectionner")

    selectAll:SetScript("OnClick",function()
        edit:SetFocus()

        C_Timer.After(0.05,function()
            if frame:IsShown() then
                edit:HighlightText(0,-1)
            end
        end)
    end)

    local hint = frame:CreateFontString(
        nil,"OVERLAY","GameFontHighlight"
    )

    hint:SetPoint(
        "LEFT",selectAll,"RIGHT",15,0
    )

    hint:SetText("Ctrl+C pour copier le texte sélectionné.")

    frame:SetScript("OnHide",function()
        edit:ClearFocus()
    end)

    copyWindow = frame
    copyEdit = edit
    copyScroll = scroll
    copyMeasure = measure

    frame:Hide()
end

function TC.OpenCopyWindow(index)
    if not copyWindow then
        CreateCopyWindow()
    end

    local tab = TC.tabs[
        type(index) == "number" and index or TC.selected
    ]

    if not tab then return end

    local lines = {}

    for _,entry in ipairs(tab.history) do
        lines[#lines+1] = PlainText(entry.text)
    end

    local text = table.concat(lines,"\n")

    copyTitle:SetText("Conversation : "..tab.name)

    copyMeasure:SetText(text.." ")

    copyEdit:SetHeight(
        math.max(
            copyScroll:GetHeight(),
            (copyMeasure:GetStringHeight() or 0)+15
        )
    )

    copyEdit:SetText(text)
    copyEdit:SetCursorPosition(0)

    copyWindow:Show()
    copyScroll:SetVerticalScroll(0)

    C_Timer.After(0.05,function()
        if copyWindow:IsShown() then
            copyEdit:SetFocus()
            copyEdit:HighlightText(0,-1)
        end
    end)
end

function TC.InitializeInteractions()
    local button = CreateFrame(
        "Button",nil,TC.panel,
        "UIPanelButtonTemplate"
    )

    button:SetSize(80,24)
    button:SetPoint("TOPRIGHT",-8,-6)
    button:SetText("Copier")

    button:SetScript("OnClick",TC.OpenCopyWindow)

    TC.copyButton = button

    local originalUpdate = TC.UpdateMessageArea

    TC.UpdateMessageArea = function()
        originalUpdate()

        TC.view:ClearAllPoints()

        TC.view:SetPoint(
            "TOPLEFT",TC.panel,"TOPLEFT",14,-38
        )

        if TC.writing then
            TC.view:SetPoint(
                "BOTTOMRIGHT",
                TC.composer,"TOPRIGHT",-14,10
            )
        else
            TC.view:SetPoint(
                "BOTTOMRIGHT",
                TC.panel,"BOTTOMRIGHT",-14,14
            )
        end
    end

    TC.UpdateMessageArea()

    SLASH_TCHATCHIMIECOPY1 = "/tccopie"

    SlashCmdList.TCHATCHIMIECOPY = function()
        TC.OpenCopyWindow()
    end
end