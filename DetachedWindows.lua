local _, TC = ...

local windows = {}

TC.detachedWindows = windows
local drag
local active
local main
local switching = false

local gold = {0.88,0.71,0.3}

local function Config()
    return TC.db.interfaceOptions
end

local function FontSize(object,size)
    local font,_,flags = object:GetFont()

    if font then
        object:SetFont(font,size,flags)
    end
end

local function Cursor()
    local x,y = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    return x/scale,y/scale
end

local function Contains(frame,x,y)
    if not frame then
        return false
    end

    local l,r = frame:GetLeft(),frame:GetRight()
    local b,t = frame:GetBottom(),frame:GetTop()

    return l and r and b and t
        and x >= l and x <= r
        and y >= b and y <= t
end

local function SaveWindow(w)
    if not w or not w:IsShown() then return end

    local tab = TC.tabs[w.index]

    if not tab or not tab.detached then
        return
    end

    TC.db.detached = TC.db.detached or {}

    local data = TC.db.detached[w.index] or {}
    TC.db.detached[w.index] = data

    data.x = w:GetLeft() or 30
    data.y = w:GetBottom() or 30
    data.width = w:GetWidth()
    data.height = w:GetHeight()
end

local function PlaceWindow(w,x,y)
    local sw = UIParent:GetWidth()
    local sh = UIParent:GetHeight()

    local width = math.min(w:GetWidth(),sw-16)
    local height = math.min(w:GetHeight(),sh-16)

    w:SetSize(width,height)

    x = math.max(8,math.min(sw-width-8,x))
    y = math.max(8,math.min(sh-height-8,y))

    w:ClearAllPoints()
    w:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",x,y)
end

local function RefreshWindow(w)
    local cfg = Config()
    local appearance = TC.db.appearance
    local tab = TC.tabs[w.index]
    local c = tab.color

    w:SetBackdropColor(
        0.035,0.045,0.055,appearance.opacity
    )

    w.header:SetHeight(cfg.tabHeight)

    w.header:SetBackdropColor(
        c[1]*0.09,c[2]*0.09,c[3]*0.09,0.95
    )

    w.header:SetBackdropBorderColor(
        gold[1],gold[2],gold[3],1
    )

    w.composer:SetHeight(cfg.composerHeight)

    w.composer:SetBackdropColor(
        0.08,0.1,0.12,appearance.composerOpacity
    )

    FontSize(w.label,cfg.tabFont)
    FontSize(w.view,cfg.messageFont)
    FontSize(w.destination,cfg.composerFont)
    FontSize(w.promptText,cfg.composerFont)

    if w.view.SetSpacing then
        w.view:SetSpacing(cfg.messageSpacing)
    end

    w.header:ClearAllPoints()

    if cfg.tabsPosition == "TOP" then
        w.header:SetPoint("TOPLEFT",w,"TOPLEFT",0,0)
        w.header:SetPoint("TOPRIGHT",w,"TOPRIGHT",0,0)
    else
        w.header:SetPoint("BOTTOMLEFT",w,"BOTTOMLEFT",0,0)
        w.header:SetPoint("BOTTOMRIGHT",w,"BOTTOMRIGHT",0,0)
    end

    w.composer:ClearAllPoints()

    local topOffset = cfg.tabsPosition == "TOP"
        and cfg.tabHeight or 0

    local bottomOffset = cfg.tabsPosition == "BOTTOM"
        and cfg.tabHeight or 0

    if cfg.composerPosition == "TOP" then
        w.composer:SetPoint(
            "TOPLEFT",w,"TOPLEFT",0,-topOffset-38
        )
        w.composer:SetPoint(
            "TOPRIGHT",w,"TOPRIGHT",0,-topOffset-38
        )
    else
        w.composer:SetPoint(
            "BOTTOMLEFT",w,"BOTTOMLEFT",0,bottomOffset+10
        )
        w.composer:SetPoint(
            "BOTTOMRIGHT",w,"BOTTOMRIGHT",0,bottomOffset+10
        )
    end

    local writing = active == w and TC.writing

    local visible = tab.kind and writing

    if visible then
        w.composer:Show()
    else
        w.composer:Hide()
    end

    if writing then
        w.prompt:Hide()
    else
        w.prompt:Show()

        local color = ChatTypeInfo
            and ChatTypeInfo[tab.kind]

        local r,g,b = c[1],c[2],c[3]

        if color then
            r,g,b = color.r,color.g,color.b
        end

        w.destination:SetText(tab.name)
        w.destination:SetTextColor(r,g,b)
        w.promptText:SetTextColor(r,g,b,0.65)
        w.composer:SetBackdropBorderColor(r,g,b,0.65)
    end

    local top = topOffset+38
    local bottom = bottomOffset+cfg.margin

    if visible then
        if cfg.composerPosition == "TOP" then
            top = top+cfg.composerHeight+10
        else
            bottom = bottomOffset+cfg.composerHeight+20
        end
    end

    w.view:ClearAllPoints()
    w.view:SetPoint(
        "TOPLEFT",w,"TOPLEFT",cfg.margin,-top
    )
    w.view:SetPoint(
        "BOTTOMRIGHT",w,"BOTTOMRIGHT",-cfg.margin,bottom
    )

    w.copy:ClearAllPoints()
    w.copy:SetPoint("TOPRIGHT",w,"TOPRIGHT",-8,-topOffset-6)

    w.resize:ClearAllPoints()
    w.resize:SetPoint("BOTTOMRIGHT",w,"BOTTOMRIGHT",0,0)
end

local function RefreshAll()
    for _,w in pairs(windows) do
        if w:IsShown() then
            RefreshWindow(w)
        end
    end
end

local function SaveDraft(index)
    if not index or not TC.editBox then return end

    local tab = TC.tabs[index]
    if not tab then return end

    tab.draft = TC.editBox:GetText() or ""
    tab.draftCursor = TC.editBox:GetCursorPosition()
    tab.draftKind = TC.editBox:GetAttribute("chatType")
    tab.draftTarget = TC.editBox:GetAttribute("tellTarget")
    tab.draftChannel = TC.editBox:GetAttribute("channelTarget")
end

local function RestoreDraft(index)
    local tab = TC.tabs[index]
    local edit = TC.editBox

    if not tab or not edit then return end

    edit:SetText(tab.draft or "")

    if tab.draft and tab.draft ~= "" then
        if tab.draftKind then
            edit:SetAttribute("chatType",tab.draftKind)
        end

        edit:SetAttribute("tellTarget",tab.draftTarget)
        edit:SetAttribute("channelTarget",tab.draftChannel)
    end

    edit:SetCursorPosition(
        math.min(tab.draftCursor or 0,#(tab.draft or ""))
    )

    TC.SyncComposerAppearance()
end

local function MoveEditBox(composer)
    local edit = TC.editBox

    edit:SetParent(composer)
    edit:SetFrameLevel(composer:GetFrameLevel()+5)

    edit:ClearAllPoints()
    edit:SetPoint("TOPLEFT",composer,"TOPLEFT",12,-28)
    edit:SetPoint("BOTTOMRIGHT",composer,"BOTTOMRIGHT",-12,8)
end

local function ReturnToMain()
    if not active then return end

    local old = active

    SaveDraft(old.index)

    switching = true

    TC.CloseComposer()

    active = nil
    TC.composer = main.composer
    TC.destinationLabel = main.destination

    MoveEditBox(main.composer)

    TC.editBox:SetText("")

    switching = false

    TC.CloseComposer()
    RefreshWindow(old)
end

local function ActivateDetached(w)
    local tab = TC.tabs[w.index]

    if not tab.kind then return end

    if active == w and TC.writing then
        TC.editBox:SetFocus()
        return
    end

    if active then
        ReturnToMain()
    elseif TC.writing then
        SaveDraft(TC.selected)
    end

    TC.CloseComposer()

    active = w
    TC.composer = w.composer
    TC.destinationLabel = w.destination

    MoveEditBox(w.composer)

    TC.OpenComposer(tab)
    RestoreDraft(w.index)

    tab.unread = 0
    w.count:SetText("")

    RefreshAll()
end

local function StartDrag(index,w)
    local x,y = Cursor()

    drag = {
        index=index,
        window=w,
        startX=x,
        startY=y,
        moving=false,
        alt=IsAltKeyDown()
    }
end

local function CreateWindow(index)
    if windows[index] then
        return windows[index]
    end

    local tab = TC.tabs[index]

    local w = TC.CreatePanel(
        UIParent,0.035,0.045,0.055,0.45
    )

    w.index = index

    w:SetFrameStrata("MEDIUM")
    w:SetClampedToScreen(true)
    w:SetMovable(true)
    w:SetResizable(true)
    w:EnableMouse(true)

    local header = CreateFrame(
        "Button",nil,w,"BackdropTemplate"
    )

    header:SetBackdrop({
        bgFile="Interface\\Buttons\\WHITE8X8",
        edgeFile="Interface\\Buttons\\WHITE8X8",
        edgeSize=2
    })

    header:RegisterForClicks(
        "LeftButtonDown","RightButtonUp"
    )

    w.header = header

    local label = header:CreateFontString(
        nil,"OVERLAY","GameFontHighlight"
    )

    label:SetPoint("CENTER")
    label:SetText(tab.name)
    label:SetTextColor(
        tab.color[1],tab.color[2],tab.color[3]
    )

    w.label = label

    local count = header:CreateFontString(
        nil,"OVERLAY","GameFontNormalSmall"
    )

    count:SetPoint("RIGHT",-10,0)
    w.count = count

    header:SetScript("OnMouseDown",function(_,button)
        if button == "LeftButton" then
            StartDrag(index,w)
        end
    end)

    header:SetScript("OnClick",function(_,button)
        if button == "RightButton" then
            TC.AttachTab(index)
        elseif not IsAltKeyDown() then
            tab.unread = 0
            count:SetText("")
            ActivateDetached(w)
        end
    end)

    header:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_TOP")
        GameTooltip:SetText(tab.name)
        GameTooltip:AddLine(
            "Clic gauche : écrire",1,1,1
        )
        GameTooltip:AddLine(
            "Glisser : déplacer",1,1,1
        )
        GameTooltip:AddLine(
            "Clic droit : réintégrer",1,1,1
        )
        GameTooltip:Show()

        tab.unread = 0
        count:SetText("")
    end)

    header:SetScript("OnLeave",function()
        GameTooltip:Hide()
    end)

    w:SetScript("OnMouseDown",function(_,button)
        if button == "LeftButton" and IsAltKeyDown() then
            StartDrag(index,w)
        end
    end)

    local composer = TC.CreatePanel(
        w,0.08,0.1,0.12,0.65
    )

    w.composer = composer

    local destination = composer:CreateFontString(
        nil,"OVERLAY","GameFontNormal"
    )

    destination:SetPoint("TOPLEFT",12,-8)
    destination:SetPoint("TOPRIGHT",-12,-8)
    destination:SetJustifyH("LEFT")

    w.destination = destination

    local prompt = CreateFrame("Button",nil,composer)

    prompt:SetPoint("TOPLEFT",12,-28)
    prompt:SetPoint("BOTTOMRIGHT",-12,8)

    local promptText = prompt:CreateFontString(
        nil,"OVERLAY","ChatFontNormal"
    )

    promptText:SetPoint("LEFT",3,0)
    promptText:SetText("Écrire un message...")

    prompt:SetScript("OnClick",function()
        ActivateDetached(w)
    end)

    w.prompt = prompt
    w.promptText = promptText

    local view = CreateFrame(
        "ScrollingMessageFrame",nil,w
    )

    view:SetFontObject(ChatFontNormal)
    view:SetJustifyH("LEFT")
    view:SetMaxLines(500)
    view:SetFading(false)
    view:EnableMouse(true)
    view:EnableMouseWheel(true)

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

    view:SetScript(
        "OnHyperlinkClick",
        function(_,link,text,button)
            local name = link:match("^player:([^:]+)")

            if name and button == "LeftButton"
            and not IsModifiedClick() then
                if tab.kind then
                    ActivateDetached(w)
                else
                    ReturnToMain()
                end
            end

            TC.HandleHyperlink(link,text,button)
        end
    )

    view:SetScript("OnEnter",function()
        tab.unread = 0
        count:SetText("")
    end)

    w.view = view

    local copy = CreateFrame(
        "Button",nil,w,"UIPanelButtonTemplate"
    )

    copy:SetSize(80,24)
    copy:SetText("Copier")

    copy:SetScript("OnClick",function()
        TC.OpenCopyWindow(index)
    end)

    w.copy = copy

    local resize = CreateFrame("Button",nil,w)

    resize:SetSize(24,24)
    resize:SetFrameLevel(w:GetFrameLevel()+30)
    resize:EnableMouse(true)

    resize:SetNormalTexture(
        "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up"
    )

    resize:SetHighlightTexture(
        "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight"
    )

    local resizing = false
    local startX,startY
    local startWidth,startHeight
    local fixedLeft,fixedTop

    local function StopResize(self)
        if not resizing then return end

        resizing = false
        self:SetScript("OnUpdate",nil)

        PlaceWindow(
            w,w:GetLeft() or 30,w:GetBottom() or 30
        )

        RefreshWindow(w)
        SaveWindow(w)
    end

    resize:SetScript("OnMouseDown",function(self,button)
        if button ~= "LeftButton" then return end

        drag = nil
        resizing = true

        startX,startY = Cursor()
        startWidth = w:GetWidth()
        startHeight = w:GetHeight()

        fixedLeft = w:GetLeft()
        fixedTop = w:GetTop()

        self:SetScript("OnUpdate",function()
            if not IsMouseButtonDown("LeftButton") then
                StopResize(self)
                return
            end

            local x,y = Cursor()

            local maxWidth = math.max(
                1,UIParent:GetWidth()-fixedLeft-8
            )

            local maxHeight = math.max(
                1,fixedTop-8
            )

            local width = math.min(
                maxWidth,
                math.max(300,startWidth+x-startX)
            )

            local height = math.min(
                maxHeight,
                math.max(220,startHeight-y+startY)
            )

            w:SetSize(width,height)

            w:ClearAllPoints()

            w:SetPoint(
                "TOPLEFT",UIParent,"BOTTOMLEFT",
                fixedLeft,fixedTop
            )

            RefreshWindow(w)
        end)
    end)

    resize:SetScript("OnMouseUp",StopResize)
    resize:SetScript("OnHide",StopResize)

    resize:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_TOP")
        GameTooltip:SetText("Redimensionner la conversation")
        GameTooltip:Show()
    end)

    resize:SetScript("OnLeave",function()
        GameTooltip:Hide()
    end)

    w.resize = resize

    windows[index] = w

    w:Hide()

    return w
end

function TC.DetachTab(index,x,y,restoring)
    local tab = TC.tabs[index]

    if not tab or tab.detached then return end

    local remaining = 0
    local fallback

    for i,other in ipairs(TC.tabs) do
        if i ~= index and not other.detached then
            remaining = remaining+1
            fallback = fallback or i
        end
    end

    -- Toujours conserver un onglet principal.
    if remaining == 0 then return end

    if active then
        ReturnToMain()
    end

    if TC.selected == index then
        if TC.writing then
            SaveDraft(index)
        end

        TC.CloseComposer()
        TC.editBox:SetText("")

        TC.SelectTab(fallback)
        TC.CloseComposer()
    end

    local data = TC.db.detached[index] or {}

    TC.db.detached[index] = data

    tab.detached = true
    tab.unread = 0

    local w = CreateWindow(index)

    w:SetSize(
        data.width or math.max(360,TC.root:GetWidth()*0.8),
        data.height or 350
    )

    w.view:Clear()

    for _,entry in ipairs(tab.history) do
        w.view:AddMessage(
            entry.text,entry.r,entry.g,entry.b
        )
    end

    w.count:SetText("")
    w:Show()

    RefreshWindow(w)

    PlaceWindow(
        w,x or data.x or 100,y or data.y or 100
    )

    w.view:ScrollToBottom()

    SaveWindow(w)
    TC.RefreshTabs()
end

function TC.AttachTab(index)
    local tab = TC.tabs[index]
    local w = windows[index]

    if not tab or not tab.detached then return end

    if active == w then
        ReturnToMain()
    end

    if drag and drag.index == index then
        drag = nil
    end

    tab.detached = false

    TC.db.detached[index] = nil

    if w then
        w:Hide()
    end

    TC.RefreshTabs()
    TC.SelectTab(index)
end

function TC.ReceiveDetachedMessage(index,text,r,g,b,system)
    local w = windows[index]
    local tab = TC.tabs[index]

    if not w then return end

    w.view:AddMessage(text,r,g,b)

    if not system
    and not (active == w and TC.writing)
    and not w:IsMouseOver() then

        tab.unread = tab.unread+1

        w.count:SetText(
            tab.unread >= 10 and "+9"
            or tostring(tab.unread)
        )
    end
end

function TC.InitializeDetachedWindows()
    TC.db.detached = TC.db.detached or {}

    main = {
        composer=TC.composer,
        destination=TC.destinationLabel
    }

    local originalSelect = TC.SelectTab
    local originalOpen = TC.OpenComposer
    local originalClose = TC.CloseComposer
    local originalUpdate = TC.UpdateMessageArea
    local originalExpanded = TC.SetExpanded
    local originalInterface = TC.ApplyInterfaceOptions
    local originalAppearance = TC.ApplyAppearance
    local originalEditMode = TC.SetEditMode

    -- Les fonctions existantes continuent de gerer
    -- la fenetre principale.

    TC.UpdateMessageArea = function()
        if active then
            local w = active
            local cfg = Config()

            TC.idlePromptButton:Hide()

            main.composer:Hide()

            local margin = cfg.margin

            TC.view:ClearAllPoints()
            TC.view:SetPoint(
                "TOPLEFT",TC.panel,"TOPLEFT",margin,-38
            )
            TC.view:SetPoint(
                "BOTTOMRIGHT",TC.panel,"BOTTOMRIGHT",
                -margin,margin
            )

            RefreshWindow(w)
        else
            originalUpdate()
        end
    end

    TC.SetExpanded = function(value)
        if drag and drag.window
        and drag.moving and not drag.alt then
            value = true
        end

        if active then
            TC.expanded = value

            if value then
                TC.panel:Show()
            else
                TC.panel:Hide()
            end
        else
            originalExpanded(value)
        end
    end

    TC.OpenComposer = function(tab)
        if active and tab ~= TC.tabs[active.index] then
            ReturnToMain()
        end

        originalOpen(tab)
    end

    TC.CloseComposer = function()
        originalClose()

        if active then
            RefreshWindow(active)
        end
    end

    TC.SelectTab = function(index)
        local tab = TC.tabs[index]

        if not tab then return end

        if tab.detached then
            ActivateDetached(windows[index])
            return
        end

        if active then
            ReturnToMain()
        elseif TC.writing and index ~= TC.selected then
            SaveDraft(TC.selected)
        end

        local changed = index ~= TC.selected

        if changed then
            TC.editBox:SetText("")
        end

        originalSelect(index)

        if changed and tab.kind then
            RestoreDraft(index)
        end
    end

    TC.ApplyInterfaceOptions = function()
        ReturnToMain()
        originalInterface()
        RefreshAll()
    end

    TC.ApplyAppearance = function()
        ReturnToMain()
        originalAppearance()
        RefreshAll()
    end

    TC.SetEditMode = function(value)
        ReturnToMain()
        originalEditMode(value)
    end

    for i,tab in ipairs(TC.tabs) do
        local index = i

        tab.button:HookScript(
            "OnMouseDown",
            function(_,button)
                if button == "LeftButton"
                and not IsAltKeyDown() then
                    StartDrag(index,nil)
                end
            end
        )
    end

    local ghost = TC.CreatePanel(
        UIParent,0.08,0.1,0.12,0.95
    )

    ghost:SetFrameStrata("TOOLTIP")
    ghost:SetSize(150,40)
    ghost:EnableMouse(false)

    local ghostText = ghost:CreateFontString(
        nil,"OVERLAY","GameFontHighlight"
    )

    ghostText:SetPoint("CENTER")

    ghost:Hide()

    local observer = CreateFrame("Frame")

    observer:SetScript("OnUpdate",function()
        if not drag then return end

        local d = drag
        local x,y = Cursor()

        local dx = x-d.startX
        local dy = y-d.startY

        if IsMouseButtonDown("LeftButton") then
            if not d.moving and dx*dx+dy*dy >= 144 then
                d.moving = true

                GameTooltip:Hide()

                if d.window then
                    d.originalX = d.window:GetLeft()
                    d.originalY = d.window:GetBottom()

                    if not d.alt then
                        TC.SetExpanded(true)
                    end
                else
                    local tab = TC.tabs[d.index]

                    ghostText:SetText(tab.name)

                    ghost:SetBackdropBorderColor(
                        tab.color[1],
                        tab.color[2],
                        tab.color[3],1
                    )

                    ghost:Show()
                end
            end

            if d.moving then
                if d.window then
                    PlaceWindow(
                        d.window,
                        d.originalX+dx,
                        d.originalY+dy
                    )
                else
                    ghost:ClearAllPoints()
                    ghost:SetPoint(
                        "CENTER",UIParent,"BOTTOMLEFT",x,y
                    )
                end
            end

            return
        end

        drag = nil
        ghost:Hide()

        if not d.moving then return end

        local overMain = Contains(TC.root,x,y)
            or Contains(TC.panel,x,y)

        if d.window and not d.alt then
            local l = TC.root:GetLeft()
            local r = TC.root:GetRight()
            local b = TC.root:GetBottom()
            local t = TC.root:GetTop()

            if l and r and b and t then
                local tolerance = 12
                local panelHeight = TC.panel:GetHeight()+8

                if Config().tabsPosition == "TOP" then
                    b = b-panelHeight
                else
                    t = t+panelHeight
                end

                if x >= l-tolerance
                and x <= r+tolerance
                and y >= b-tolerance
                and y <= t+tolerance then
                    overMain = true
                end
            end
        end

        if d.window then
            if overMain and not d.alt then
                TC.AttachTab(d.index)
            else
                SaveWindow(d.window)
            end
        elseif not overMain then
            TC.DetachTab(d.index,x-75,y-300)
        end
    end)

    TC.editBox:HookScript("OnHide",function()
        C_Timer.After(0,function()
            if active and not TC.writing
            and not switching then
                ReturnToMain()
            end
        end)
    end)

    local function ReportError(context,err)
        local message = context..": "..tostring(err)

        table.insert(TC.errors,message)

        if DEFAULT_CHAT_FRAME then
            DEFAULT_CHAT_FRAME:AddMessage(message)
        end

        if UIErrorsFrame then
            UIErrorsFrame:AddMessage(
                "Tchatchimie : "..message,
                1,0.3,0.3
            )
        end
    end

    SLASH_TCHATCHIMIEATTACHALL1 = "/tcreintegrer"

    SlashCmdList["TCHATCHIMIEATTACHALL"] = function()
        drag = nil
        ghost:Hide()

        local indices = {}

        for i,tab in ipairs(TC.tabs) do
            if tab.detached then
                indices[#indices+1] = i
            end
        end

        local attached = 0

        for _,index in ipairs(indices) do
            local ok,err = pcall(TC.AttachTab,index)

            if ok then
                attached = attached+1
            else
                ReportError("Reintegration",err)
            end
        end

        TC.RefreshTabs()
        TC.CloseComposer()

        if UIErrorsFrame then
            UIErrorsFrame:AddMessage(
                "Tchatchimie : "..attached
                .." onglet(s) reintegre(s).",
                0.3,1,0.3
            )
        end
    end

    -- Restaurer apres la fin de l'initialisation.

    local saved = {}

    for key,data in pairs(TC.db.detached) do
        local index = tonumber(key)

        if index and TC.tabs[index]
        and type(data) == "table" then
            saved[index] = {
                x=data.x,
                y=data.y,
                width=data.width,
                height=data.height
            }
        end
    end

    C_Timer.After(0.5,function()
        for index=1,#TC.tabs do
            local data = saved[index]

            if data and not TC.tabs[index].detached then
                TC.db.detached[index] = data

                local ok,err = pcall(
                    TC.DetachTab,index,
                    data.x,data.y,true
                )

                if not ok then
                    ReportError("Restauration",err)
                end
            end
        end

        TC.CloseComposer()
        TC.RefreshTabs()
    end)

    local persistence = CreateFrame("Frame")

    persistence:RegisterEvent("PLAYER_LOGOUT")

    persistence:SetScript("OnEvent",function()
        local snapshot = {}

        for index,w in pairs(windows) do
            if TC.tabs[index].detached
            and w:IsShown() then

                snapshot[index] = {
                    x=w:GetLeft() or 30,
                    y=w:GetBottom() or 30,
                    width=w:GetWidth(),
                    height=w:GetHeight()
                }
            end
        end

        TC.db.detached = snapshot
    end)

    -- Diagnostic des fenetres independantes.

    SLASH_TCHATCHIMIEWINDOWS1 = "/tcfenetres"

    SlashCmdList["TCHATCHIMIEWINDOWS"] = function()
        local count = 0

        for index,data in pairs(TC.db.detached) do
            count = count+1
        end

        local message =
            "Tchatchimie : "..count
            .." fenetre(s) sauvegardee(s)."

        if UIErrorsFrame then
            UIErrorsFrame:AddMessage(
                message,0.9,0.75,0.4
            )
        end
    end

    local screen = CreateFrame("Frame")

    screen:RegisterEvent("DISPLAY_SIZE_CHANGED")

    screen:SetScript("OnEvent",function()
        C_Timer.After(0,function()
            for _,w in pairs(windows) do
                if w:IsShown() then
                    PlaceWindow(
                        w,w:GetLeft() or 30,
                        w:GetBottom() or 30
                    )

                    SaveWindow(w)
                end
            end
        end)
    end)
end