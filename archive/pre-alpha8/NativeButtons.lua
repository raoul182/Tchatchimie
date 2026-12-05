local _, TC = ...

local function OpenNativeMenu()
    local native = _G.ChatFrameMenuButton

    if not native then
        print("Tchatchimie : bouton Blizzard introuvable.")
        return
    end

    local handler = native:GetScript("OnClick")

    if handler then
        local ok,err = pcall(handler,native,"LeftButton",false)

        if not ok then
            print("Tchatchimie : "..tostring(err))
        end
    elseif native.Click then
        native:Click("LeftButton")
    else
        print("Tchatchimie : menu Blizzard indisponible.")
    end
end

local function OpenNativeSettings()
    if TC.OpenFilters then
        TC.OpenFilters()
    end
end

local menuButton
local settingsButton

local function MakeButton(parent,texture,tooltip,callback)
    local b = CreateFrame("Button",nil,parent)
    b:SetSize(22,22)
    b:SetNormalTexture(texture)
    b:SetHighlightTexture(
        "Interface\\Buttons\\UI-Common-MouseHilight","ADD"
    )

    b:SetScript("OnClick",callback)

    b:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_TOP")
        GameTooltip:SetText(tooltip)
        GameTooltip:Show()
    end)

    b:SetScript("OnLeave",function()
        GameTooltip:Hide()
    end)

    return b
end

local optionFrame
local writingFrame

function TC.RefreshNativeButtons(force)
    local composer = TC.composer
    local label = TC.destinationLabel
    local edit = _G.ChatFrame1EditBox

    if not composer or not label or not edit then return end

    if not optionFrame then
        optionFrame = TC.CreatePanel(
            composer,0.06,0.08,0.10,0.45
        )

        writingFrame = TC.CreatePanel(
            composer,0.04,0.06,0.08,0.35
        )

        optionFrame:EnableMouse(false)
        writingFrame:EnableMouse(false)
    end

    if not menuButton then
        menuButton = MakeButton(
            composer,
            "Interface\\ChatFrame\\UI-ChatIcon-Chat-Up",
            "Menu de discussion Blizzard",
            OpenNativeMenu
        )

        settingsButton = MakeButton(
            composer,
            "Interface\\Buttons\\UI-OptionsButton",
            "Configuration du chat Blizzard",
            OpenNativeSettings
        )
    end

    for _,frame in ipairs({
        optionFrame,
        writingFrame,
        menuButton,
        settingsButton
    }) do
        if frame:GetParent() ~= composer then
            frame:SetParent(composer)
        end
    end

    if not force and not composer:IsVisible() then
        optionFrame:Hide()
        writingFrame:Hide()
        menuButton:Hide()
        settingsButton:Hide()
        return
    end

    local level = composer:GetFrameLevel()
    local width = math.max(
        100,
        math.min(170,label:GetStringWidth()+20)
    )

    optionFrame:ClearAllPoints()
    optionFrame:SetPoint("TOPLEFT",composer,"TOPLEFT",6,-6)
    optionFrame:SetPoint("BOTTOMLEFT",composer,"BOTTOMLEFT",6,6)
    optionFrame:SetWidth(width)
    optionFrame:SetFrameLevel(level+1)

    writingFrame:ClearAllPoints()
    writingFrame:SetPoint("TOPLEFT",optionFrame,"TOPRIGHT",6,0)
    writingFrame:SetPoint("BOTTOMRIGHT",composer,"BOTTOMRIGHT",-6,6)
    writingFrame:SetFrameLevel(level+1)

    optionFrame:SetBackdropBorderColor(0.45,0.48,0.52,0.7)
    writingFrame:SetBackdropBorderColor(0.45,0.48,0.52,0.7)

    label:ClearAllPoints()
    label:SetPoint("TOP",optionFrame,"TOP",0,-5)

    menuButton:SetSize(20,20)
    menuButton:ClearAllPoints()
    menuButton:SetPoint("BOTTOM",optionFrame,"BOTTOM",-14,3)
    menuButton:SetFrameLevel(level+10)

    settingsButton:SetSize(20,20)
    settingsButton:ClearAllPoints()
    settingsButton:SetPoint("BOTTOM",optionFrame,"BOTTOM",14,3)
    settingsButton:SetFrameLevel(level+10)

    edit:ClearAllPoints()
    edit:SetPoint("TOPLEFT",writingFrame,"TOPLEFT",7,-5)
    edit:SetPoint("BOTTOMRIGHT",writingFrame,"BOTTOMRIGHT",-7,5)
    edit:SetFrameLevel(level+5)
    edit:SetTextInsets(3,3,2,2)

    -- Invitation a ecrire dans le cadre principal.
    local prompt = TC.idlePromptButton

    if prompt and prompt:GetParent() == composer then
        prompt:ClearAllPoints()
        prompt:SetPoint(
            "TOPLEFT",writingFrame,"TOPLEFT",7,-5
        )
        prompt:SetPoint(
            "BOTTOMRIGHT",writingFrame,"BOTTOMRIGHT",-7,5
        )
        prompt:SetFrameLevel(level+4)
    end

    -- Meme disposition pour les fenetres detachees.
    for _,w in pairs(TC.detachedWindows or {}) do
        if w.composer == composer and w.prompt then
            w.prompt:ClearAllPoints()
            w.prompt:SetPoint(
                "TOPLEFT",writingFrame,"TOPLEFT",7,-5
            )
            w.prompt:SetPoint(
                "BOTTOMRIGHT",writingFrame,"BOTTOMRIGHT",-7,5
            )
            w.prompt:SetFrameLevel(level+4)
        end
    end

    optionFrame:Show()
    writingFrame:Show()
    menuButton:Show()
    settingsButton:Show()
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent",function(self)
    self:UnregisterAllEvents()

    C_Timer.After(2,function()
        TC.RefreshNativeButtons()

        C_Timer.NewTicker(0.15,function()
            TC.RefreshNativeButtons()
        end)
    end)
end)