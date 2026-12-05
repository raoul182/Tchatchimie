local _, TC = ...

local defaults = {
    permanentComposer = true,
    tabsPosition = "BOTTOM",
    composerPosition = "BOTTOM",
    messageFont = 16,
    composerFont = 16,
    tabFont = 14,
    tabGap = 10,
    tabHeight = 46,
    messageSpacing = 6,
    margin = 16,
    composerHeight = 64
}

local options
local editor
local resizing = false
local editModeActive = false

local function Config()
    return TC.db.interfaceOptions
end

local function SavePosition()
    local root = TC.root

    local x = root:GetLeft()
    local y = root:GetBottom()

    if x and y then
        TC.db.layout.x = x
        TC.db.layout.y = y
    end
end

local function SetFontSize(object,size)
    if not object then return end

    local font,_,flags = object:GetFont()

    if font then
        object:SetFont(font,size,flags)
    end
end

-- ==========================================
-- COMPOSITEUR AU REPOS
-- ==========================================

local function WantsIdleComposer()
    local tab = TC.tabs[TC.selected]

    return false
end

local function UpdateIdleDestination()
    local tab = TC.tabs[TC.selected]

    if not tab or not tab.kind then
        return
    end

    local labels = {
        SAY = "Dire",
        GUILD = "Guilde",
        PARTY = "Groupe",
        RAID = "Raid",
        YELL = "Crier",
        OFFICER = "Officier",
        CHANNEL = "Canal",
        WHISPER = "Chuchoter"
    }

    local color = ChatTypeInfo
        and ChatTypeInfo[tab.kind]

    local r,g,b = 1,1,1

    if color then
        r,g,b = color.r,color.g,color.b
    end

    TC.destinationLabel:SetText(
        labels[tab.kind] or tab.kind
    )

    TC.destinationLabel:SetTextColor(r,g,b)

    TC.composer:SetBackdropBorderColor(
        r,g,b,0.65
    )

    TC.idlePrompt:SetTextColor(r,g,b,0.65)
end

local function RefreshComposer()
    if TC.writing then
        TC.idlePrompt:Hide()
        TC.composer:Show()
    elseif WantsIdleComposer() then
        TC.composer:Show()
        UpdateIdleDestination()
        TC.idlePrompt:Show()
    else
        TC.idlePrompt:Hide()
        TC.composer:Hide()
    end

    TC.UpdateMessageArea()
end

-- ==========================================
-- DIMENSIONS ET POLICES
-- ==========================================

local function ClampConversation()
    if not TC.root or not TC.panel then
        return
    end

    if TC.altDragging or resizing then
        return
    end

    local root = TC.root
    local cfg = Config()
    local layout = TC.db.layout

    local scale = root:GetEffectiveScale()
    local parentScale = UIParent:GetEffectiveScale()

    local screenWidth =
        UIParent:GetWidth()*parentScale/scale

    local screenHeight =
        UIParent:GetHeight()*parentScale/scale

    if screenWidth <= 0 or screenHeight <= 0 then
        return
    end

    local margin = 8
    local gap = 8

    local tabHeight = root:GetHeight()

    local width = math.min(
        root:GetWidth(),
        math.max(1,screenWidth-2*margin)
    )

    local panelHeight = math.min(
        TC.panel:GetHeight(),
        math.max(
            1,screenHeight-tabHeight-gap-2*margin
        )
    )

    if root:GetWidth() ~= width then
        root:SetWidth(width)
        layout.width = width
        TC.RefreshTabs()
    end

    if TC.panel:GetHeight() ~= panelHeight then
        TC.panel:SetHeight(panelHeight)
        layout.height = panelHeight
    end

    local x = root:GetLeft()
    local y = root:GetBottom()

    if not x or not y then return end

    local minX = margin
    local maxX = math.max(
        minX,screenWidth-width-margin
    )

    local minY,maxY

    if cfg.tabsPosition == "TOP" then
        minY = margin+panelHeight+gap
        maxY = screenHeight-tabHeight-margin
    else
        minY = margin
        maxY = screenHeight-tabHeight
            -panelHeight-gap-margin
    end

    maxY = math.max(minY,maxY)

    local newX = math.max(
        minX,math.min(maxX,x)
    )

    local newY = math.max(
        minY,math.min(maxY,y)
    )

    root:ClearAllPoints()

    root:SetPoint(
        "BOTTOMLEFT",UIParent,
        "BOTTOMLEFT",newX,newY
    )

    layout.x = newX
    layout.y = newY

    if editor then
        editor:SetSize(
            width,panelHeight+tabHeight+gap
        )
    end
end

local function ApplyAnchors()
    local cfg = Config()

    TC.panel:ClearAllPoints()

    if cfg.tabsPosition == "TOP" then
        TC.panel:SetPoint(
            "TOPLEFT",TC.root,"BOTTOMLEFT",0,-8
        )

        TC.panel:SetPoint(
            "TOPRIGHT",TC.root,"BOTTOMRIGHT",0,-8
        )
    else
        TC.panel:SetPoint(
            "BOTTOMLEFT",TC.root,"TOPLEFT",0,8
        )

        TC.panel:SetPoint(
            "BOTTOMRIGHT",TC.root,"TOPRIGHT",0,8
        )
    end

    TC.composer:ClearAllPoints()

    if cfg.composerPosition == "TOP" then
        TC.composer:SetPoint(
            "TOPLEFT",TC.panel,"TOPLEFT",0,-38
        )

        TC.composer:SetPoint(
            "TOPRIGHT",TC.panel,"TOPRIGHT",0,-38
        )
    else
        TC.composer:SetPoint(
            "BOTTOMLEFT",TC.panel,"BOTTOMLEFT",0,10
        )

        TC.composer:SetPoint(
            "BOTTOMRIGHT",TC.panel,"BOTTOMRIGHT",0,10
        )
    end
end

local function PositionEditor()
    if not editor then return end

    editor:ClearAllPoints()

    if Config().tabsPosition == "TOP" then
        editor:SetPoint(
            "TOPLEFT",TC.root,"TOPLEFT",0,0
        )
    else
        editor:SetPoint(
            "BOTTOMLEFT",TC.root,"BOTTOMLEFT",0,0
        )
    end

    if editor.resizeGrip then
        editor.resizeGrip:ClearAllPoints()

        if Config().tabsPosition == "TOP" then
            editor.resizeGrip:SetPoint(
                "BOTTOMRIGHT",editor,"BOTTOMRIGHT",0,0
            )
        else
            editor.resizeGrip:SetPoint(
                "TOPRIGHT",editor,"TOPRIGHT",0,0
            )
        end
    end
end

function TC.ApplyInterfaceOptions()
    local cfg = Config()
    local layout = TC.db.layout

    TC.root:SetSize(
        layout.width,cfg.tabHeight
    )

    TC.panel:SetHeight(layout.height)
    TC.composer:SetHeight(cfg.composerHeight)

    SetFontSize(TC.view,cfg.messageFont)
    SetFontSize(TC.editBox,cfg.composerFont)
    SetFontSize(TC.idlePrompt,cfg.composerFont)

    if TC.view.SetSpacing then
        TC.view:SetSpacing(cfg.messageSpacing)
    end

    ApplyAnchors()
    ClampConversation()

    TC.RefreshTabs()
    RefreshComposer()

    if editor then
        PositionEditor()
        editor:SetSize(
            layout.width,
            layout.height+cfg.tabHeight+8
        )
    end
end

-- ==========================================
-- MODE EDITION
-- ==========================================

local function CreateEditor()
    local frame = CreateFrame(
        "Frame",nil,TC.root,"BackdropTemplate"
    )

    frame:SetPoint(
        "BOTTOMLEFT",TC.root,"BOTTOMLEFT",0,0
    )

    frame:SetSize(
        TC.db.layout.width,
        TC.db.layout.height+Config().tabHeight+8
    )

    frame:SetFrameStrata("DIALOG")
    frame:SetFrameLevel(100)

    frame:SetBackdrop({
        edgeFile="Interface\\Buttons\\WHITE8X8",
        edgeSize=2
    })

    frame:SetBackdropBorderColor(
        0.95,0.75,0.25,1
    )

    frame:EnableMouse(false)

    local title = CreateFrame(
        "Button",nil,frame,"BackdropTemplate"
    )

    title:SetSize(190,30)
    title:SetPoint("BOTTOM",frame,"TOP",0,4)

    title:SetBackdrop({
        bgFile="Interface\\Buttons\\WHITE8X8",
        edgeFile="Interface\\Buttons\\WHITE8X8",
        edgeSize=1
    })

    title:SetBackdropColor(0.08,0.08,0.08,0.95)
    title:SetBackdropBorderColor(0.95,0.75,0.25,1)

    local text = title:CreateFontString(
        nil,"OVERLAY","GameFontNormal"
    )

    text:SetPoint("CENTER")
    text:SetText("Déplacer Tchatchimie")

    title:RegisterForDrag("LeftButton")

    title:SetScript("OnDragStart",function()
        TC.root:StartMoving()
    end)

    title:SetScript("OnDragStop",function()
        TC.root:StopMovingOrSizing()
        ClampConversation()
        SavePosition()
    end)

    local grip = CreateFrame(
        "Button",nil,frame
    )

    grip:SetSize(28,28)
    grip:SetPoint("TOPRIGHT",0,0)

    frame.resizeGrip = grip

    grip:SetNormalTexture(
        "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up"
    )

    grip:SetHighlightTexture(
        "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight"
    )

    grip:SetPushedTexture(
        "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down"
    )

    grip:RegisterForDrag("LeftButton")

    local startX,startY
    local startWidth,startHeight

    grip:SetScript("OnDragStart",function(self)
        resizing = true

        startX,startY = GetCursorPosition()
        startWidth = TC.db.layout.width
        startHeight = TC.db.layout.height

        self:SetScript("OnUpdate",function()
            if not resizing then return end

            local x,y = GetCursorPosition()
            local scale = TC.root:GetEffectiveScale()

            local width = startWidth
                +(x-startX)/scale

            local direction = 1

            if Config().tabsPosition == "TOP" then
                direction = -1
            end

            local height = startHeight
                +direction*(y-startY)/scale

            TC.db.layout.width = math.max(
                400,math.min(1200,width)
            )

            TC.db.layout.height = math.max(
                220,math.min(800,height)
            )

            TC.ApplyInterfaceOptions()
        end)
    end)

    local function StopResize(self)
        resizing = false
        self:SetScript("OnUpdate",nil)
        ClampConversation()
    end

    grip:SetScript("OnDragStop",StopResize)
    grip:SetScript("OnHide",StopResize)

    local done = CreateFrame(
        "Button",nil,frame,
        "UIPanelButtonTemplate"
    )

    done:SetSize(100,24)
    done:SetPoint(
        "LEFT",title,"RIGHT",8,0
    )

    done:SetText("Terminer")

    done:SetScript("OnClick",function()
        TC.SetEditMode(false)
    end)

    frame:Hide()

    editor = frame
    PositionEditor()
end

function TC.SetEditMode(value)
    if not editor then
        CreateEditor()
    end

    editModeActive = value

    if value then
        TC.CloseComposer()
        TC.SetExpanded(true)
        editor:Show()
    else
        resizing = false
        editor:Hide()
        SavePosition()
    end
end

-- ==========================================
-- PARAMETRES
-- ==========================================

local function CreateOptions()
    local frame = TC.CreatePanel(
        UIParent,0.035,0.045,0.055,0.98
    )

    frame:SetSize(640,680)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:SetMovable(true)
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

    title:SetPoint("TOPLEFT",24,-20)
    title:SetText("Tchatchimie - Interface")

    local close = CreateFrame(
        "Button",nil,frame,"UIPanelCloseButton"
    )

    close:SetPoint("TOPRIGHT",-5,-5)

    local check = CreateFrame(
        "CheckButton",nil,frame,
        "UICheckButtonTemplate"
    )

    check:SetPoint("TOPLEFT",24,-55)
    check:SetSize(26,26)

    local checkLabel = frame:CreateFontString(
        nil,"OVERLAY","GameFontHighlight"
    )

    checkLabel:SetPoint("LEFT",check,"RIGHT",8,0)

    checkLabel:SetText(
        "Afficher le compositeur dès le survol"
    )

    check:SetChecked(
        Config().permanentComposer
    )

    check:SetScript("OnClick",function(self)
        Config().permanentComposer =
            self:GetChecked() and true or false

        RefreshComposer()
    end)

    local explanation = frame:CreateFontString(
        nil,"OVERLAY","GameFontHighlightSmall"
    )

    explanation:SetPoint("TOPLEFT",30,-91)
    explanation:SetWidth(570)
    explanation:SetJustifyH("LEFT")

    explanation:SetText(
        "Désactivé : le compositeur apparaît uniquement lors de la saisie."
    )

    local function AddSlider(
        storage,key,label,min,max,step,x,y
    )
        local text = frame:CreateFontString(
            nil,"OVERLAY","GameFontHighlight"
        )

        text:SetPoint("TOPLEFT",x,y)

        local slider = CreateFrame(
            "Slider",nil,frame,
            "OptionsSliderTemplate"
        )

        slider:SetPoint(
            "TOPLEFT",x,y-27
        )

        slider:SetSize(260,18)
        slider:SetMinMaxValues(min,max)
        slider:SetValueStep(step)

        if slider.SetObeyStepOnDrag then
            slider:SetObeyStepOnDrag(true)
        end

        local function Update(value)
            text:SetText(
                label.." : "..math.floor(value+0.5)
            )
        end

        slider:SetValue(storage[key])
        Update(storage[key])

        slider:SetScript(
            "OnValueChanged",
            function(_,value)
                storage[key] = value

                Update(value)
                TC.ApplyInterfaceOptions()
            end
        )
    end

    local cfg = Config()
    local layout = TC.db.layout

    AddSlider(
        layout,"width","Largeur",
        400,1200,10,30,-140
    )

    AddSlider(
        layout,"height","Hauteur déployée",
        220,800,10,340,-140
    )

    AddSlider(
        cfg,"messageFont","Police des messages",
        12,24,1,30,-215
    )

    AddSlider(
        cfg,"composerFont","Police de saisie",
        12,24,1,340,-215
    )

    AddSlider(
        cfg,"tabFont","Police des onglets",
        10,20,1,30,-290
    )

    AddSlider(
        cfg,"messageSpacing","Interligne",
        0,14,1,340,-290
    )

    AddSlider(
        cfg,"tabGap","Espacement des onglets",
        2,20,1,30,-365
    )

    AddSlider(
        cfg,"tabHeight","Hauteur des onglets",
        32,70,2,340,-365
    )

    AddSlider(
        cfg,"margin","Marges intérieures",
        6,28,2,30,-440
    )

    AddSlider(
        cfg,"composerHeight","Hauteur du compositeur",
        54,100,2,340,-440
    )

    local function AddPositionSelector(
        key,label,x,y
    )
        local heading = frame:CreateFontString(
            nil,"OVERLAY","GameFontNormal"
        )

        heading:SetPoint("TOPLEFT",x,y)
        heading:SetText(label)

        local buttons = {}

        local function Refresh()
            for value,button in pairs(buttons) do
                if Config()[key] == value then
                    button:LockHighlight()
                else
                    button:UnlockHighlight()
                end
            end
        end

        local choices = {
            {"TOP","En haut"},
            {"BOTTOM","En bas"}
        }

        for i,choice in ipairs(choices) do
            local value = choice[1]

            local button = CreateFrame(
                "Button",nil,frame,
                "UIPanelButtonTemplate"
            )

            button:SetSize(125,26)

            button:SetPoint(
                "TOPLEFT",x+(i-1)*135,y-25
            )

            button:SetText(choice[2])

            buttons[value] = button

            button:SetScript("OnClick",function()
                Config()[key] = value

                TC.ApplyInterfaceOptions()
                Refresh()
            end)
        end

        Refresh()
    end

    AddPositionSelector(
        "tabsPosition",
        "Position des onglets",
        30,-520
    )

    AddPositionSelector(
        "composerPosition",
        "Position du compositeur",
        340,-520
    )

    local hint = frame:CreateFontString(
        nil,"OVERLAY","GameFontHighlightSmall"
    )

    hint:SetPoint("TOPLEFT",30,-590)
    hint:SetWidth(570)
    hint:SetJustifyH("LEFT")

    hint:SetText(
        "La conversation se deploie du cote oppose aux onglets."
    )

    local editButton = CreateFrame(
        "Button",nil,frame,
        "UIPanelButtonTemplate"
    )

    editButton:SetSize(180,28)
    editButton:SetPoint("BOTTOMLEFT",30,18)
    editButton:SetText("Déplacer / redimensionner")

    editButton:SetScript("OnClick",function()
        frame:Hide()
        TC.SetEditMode(true)
    end)

    frame:SetScript("OnHide",function()
        TC.previewAppearance = false
    end)

    options = frame
    frame:Hide()
end

function TC.OpenInterfaceOptions()
    if not options then
        CreateOptions()
    end

    TC.previewAppearance = true
    TC.SetExpanded(true)

    options:Show()
end

-- ==========================================
-- INITIALISATION
-- ==========================================

local function InitializeAltDrag()
    local moving = false

    TC.root:SetMovable(true)
    TC.root:SetClampedToScreen(true)

    local function StartMove()
        if moving then return end

        moving = true
        TC.altDragging = true

        TC.SetExpanded(true)
        TC.root:StartMoving()
    end

    local function StopMove()
        if not moving then return end

        TC.root:StopMovingOrSizing()

        moving = false
        TC.altDragging = false

        ClampConversation()
        SavePosition()
    end

    local function MouseDown(_,button)
        if button == "LeftButton"
        and IsAltKeyDown() then
            StartMove()
        end
    end

    local function MouseUp(_,button)
        if button == "LeftButton" then
            StopMove()
        end
    end

    local function Attach(frame)
        if not frame then return end

        frame:EnableMouse(true)
        frame:HookScript("OnMouseDown",MouseDown)
        frame:HookScript("OnMouseUp",MouseUp)
    end

    Attach(TC.root)
    Attach(TC.panel)

    for _,child in ipairs({TC.root:GetChildren()}) do
        if child:GetObjectType() == "Button" then
            local original = child:GetScript("OnClick")

            if original then
                child:SetScript("OnClick",function(self,...)
                    if IsAltKeyDown()
                    or TC.altDragging then
                        return
                    end

                    original(self,...)
                end)
            end

            Attach(child)
        end
    end

    local originalExpanded = TC.SetExpanded

    TC.SetExpanded = function(value)
        if moving then
            value = true
        end

        originalExpanded(value)
    end

    local observer = CreateFrame("Frame")

    observer:SetScript("OnUpdate",function()
        if moving
        and not IsMouseButtonDown("LeftButton") then
            StopMove()
        end
    end)

    TC.altDragObserver = observer
end

function TC.InitializeInterfaceOptions()
    TC.db.interfaceOptions =
        TC.db.interfaceOptions or {}

    for key,value in pairs(defaults) do
        if TC.db.interfaceOptions[key] == nil then
            TC.db.interfaceOptions[key] = value
        end
    end

    -- Le champ natif reste masque au repos.
    -- Un indicateur visuel prend sa place.
    -- Aucun focus clavier automatique.

    local prompt = CreateFrame(
        "Button",nil,TC.composer
    )

    prompt:SetPoint(
        "TOPLEFT",TC.composer,"TOPLEFT",12,-28
    )

    prompt:SetPoint(
        "BOTTOMRIGHT",TC.composer,"BOTTOMRIGHT",-12,8
    )

    prompt:SetFrameLevel(
        TC.composer:GetFrameLevel()+2
    )

    local text = prompt:CreateFontString(
        nil,"OVERLAY","ChatFontNormal"
    )

    text:SetPoint("LEFT",3,0)
    text:SetText("Écrire un message...")

    prompt:SetScript("OnClick",function()
        local tab = TC.tabs[TC.selected]

        if tab and tab.kind then
            TC.OpenComposer(tab)
        end
    end)

    TC.idlePrompt = text
    TC.idlePromptButton = prompt

    TC.UpdateMessageArea = function()
        local margin = Config().margin

        TC.view:ClearAllPoints()

        local composerVisible =
            TC.writing or WantsIdleComposer()

        local composerAbove =
            Config().composerPosition == "TOP"

        if composerVisible and composerAbove then
            TC.view:SetPoint(
                "TOPLEFT",TC.panel,"TOPLEFT",
                margin,-48-Config().composerHeight
            )
        else
            TC.view:SetPoint(
                "TOPLEFT",TC.panel,"TOPLEFT",
                margin,-38
            )
        end

        if composerVisible and not composerAbove then
            TC.view:SetPoint(
                "BOTTOMRIGHT",TC.panel,"BOTTOMRIGHT",
                -margin,20+Config().composerHeight
            )
        else
            TC.view:SetPoint(
                "BOTTOMRIGHT",TC.panel,"BOTTOMRIGHT",
                -margin,margin
            )
        end

        if TC.writing then
            prompt:Hide()
        elseif WantsIdleComposer() then
            prompt:Show()
        else
            prompt:Hide()
        end
    end

    local originalExpanded = TC.SetExpanded

    TC.SetExpanded = function(value)
        if editModeActive then
            value = true
        end

        local previous = TC.expanded

        originalExpanded(value)

        if previous ~= TC.expanded then
            RefreshComposer()
        end
    end

    local originalClose = TC.CloseComposer

    TC.CloseComposer = function()
        originalClose()
        RefreshComposer()
    end

    TC.editBox:HookScript("OnHide",function()
        C_Timer.After(0,function()
            if not TC.writing then
                RefreshComposer()
            end
        end)
    end)

    local originalSelect = TC.SelectTab

    TC.SelectTab = function(index)
        originalSelect(index)
        RefreshComposer()
    end

    local button = CreateFrame(
        "Button",nil,TC.panel,
        "UIPanelButtonTemplate"
    )

    button:SetSize(90,24)

    button:SetPoint(
        "RIGHT",TC.appearanceButton,
        "LEFT",-8,0
    )

    button:SetText("Interface")
    button:SetScript(
        "OnClick",TC.OpenInterfaceOptions
    )

    SLASH_TCHATCHIMIEINTERFACE1 = "/tcinterface"

    SlashCmdList.TCHATCHIMIEINTERFACE =
        TC.OpenInterfaceOptions

    SLASH_TCHATCHIMIEEDIT1 = "/tcedit"

    SlashCmdList.TCHATCHIMIEEDIT = function()
        TC.SetEditMode(not editModeActive)
    end

    -- Detection du mode Edition Blizzard.
    -- La commande /tcedit reste disponible
    -- si ce client utilise un autre systeme.

    local observer = CreateFrame("Frame")
    local elapsed = 0
    local previous = false

    observer:SetScript("OnUpdate",function(_,dt)
        elapsed = elapsed+dt

        if elapsed < 0.2 then return end

        elapsed = 0

        local manager = EditModeManagerFrame

        local visible = manager
            and manager:IsShown()
            or false

        if visible ~= previous then
            previous = visible
            TC.SetEditMode(visible)
        end
    end)

    TC.ApplyInterfaceOptions()
    InitializeAltDrag()

    local screenObserver = CreateFrame("Frame")

    screenObserver:RegisterEvent(
        "DISPLAY_SIZE_CHANGED"
    )

    pcall(function()
        screenObserver:RegisterEvent(
            "UI_SCALE_CHANGED"
        )
    end)

    screenObserver:SetScript("OnEvent",function()
        C_Timer.After(0,function()
            ClampConversation()
        end)
    end)

    C_Timer.After(0.2,function()
        ClampConversation()
    end)

    SLASH_TCHATCHIMIERECENTER1 = "/tcrecentrer"

    SlashCmdList.TCHATCHIMIERECENTER = function()
        TC.root:ClearAllPoints()

        TC.root:SetPoint(
            "CENTER",UIParent,"CENTER",0,0
        )

        ClampConversation()
        TC.SetExpanded(true)
    end
end
