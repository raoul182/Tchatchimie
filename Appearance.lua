local _, TC = ...

local settings

function TC.ApplyAppearance()
    local cfg = TC.db.appearance

    TC.panel:SetBackdropColor(
        0.035,0.045,0.055,cfg.opacity
    )

    TC.composer:SetBackdropColor(
        0.08,0.1,0.12,cfg.composerOpacity
    )
end

local function CreateSettings()
    local frame = TC.CreatePanel(
        UIParent,0.035,0.045,0.055,0.98
    )

    frame:SetSize(420,250)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)

    local title = frame:CreateFontString(
        nil,"OVERLAY","GameFontNormalLarge"
    )

    title:SetPoint("TOPLEFT",20,-18)
    title:SetText("Tchatchimie - Apparence")

    local close = CreateFrame(
        "Button",nil,frame,"UIPanelCloseButton"
    )

    close:SetPoint("TOPRIGHT",-5,-5)

    local function AddSlider(key,label,y)
        local text = frame:CreateFontString(
            nil,"OVERLAY","GameFontHighlight"
        )

        text:SetPoint("TOPLEFT",25,y)

        local slider = CreateFrame(
            "Slider",nil,frame,
            "OptionsSliderTemplate"
        )

        slider:SetPoint("TOPLEFT",25,y-30)
        slider:SetSize(365,20)
        slider:SetMinMaxValues(0,100)
        slider:SetValueStep(5)

        if slider.SetObeyStepOnDrag then
            slider:SetObeyStepOnDrag(true)
        end

        local function Update(value)
            text:SetText(
                label.." : "..math.floor(value+0.5).."%"
            )
        end

        local value = TC.db.appearance[key]*100

        slider:SetValue(value)
        Update(value)

        slider:SetScript(
            "OnValueChanged",
            function(_,newValue)
                TC.db.appearance[key] = newValue/100

                Update(newValue)
                TC.ApplyAppearance()
            end
        )
    end

    AddSlider("opacity","Opacité des conversations",-65)

    AddSlider(
        "composerOpacity",
        "Opacité du compositeur",-140
    )

    frame:SetScript("OnHide",function()
        TC.previewAppearance = false
    end)

    settings = frame
    frame:Hide()
end

function TC.OpenAppearance()
    if not settings then
        CreateSettings()
    end

    TC.previewAppearance = true
    TC.SetExpanded(true)
    settings:Show()
end

function TC.InitializeAppearance()
    TC.db.appearance = TC.db.appearance or {
        opacity = 0.45,
        composerOpacity = 0.65
    }

    TC.ApplyAppearance()
    TC.InitializeComposerAppearance()

    local originalExpanded = TC.SetExpanded

    TC.SetExpanded = function(value)
        if TC.previewAppearance then
            value = true
        end

        originalExpanded(value)
    end

    SLASH_TCHATCHIMIEAPPEARANCE1 = "/tcapparence"

    SlashCmdList.TCHATCHIMIEAPPEARANCE = function()
        TC.OpenAppearance()
    end

    local button = CreateFrame(
        "Button",nil,TC.panel,
        "UIPanelButtonTemplate"
    )

    button:SetSize(100,24)
    button:SetPoint(
        "RIGHT",TC.copyButton,"LEFT",-8,0
    )

    button:SetText("Apparence")
    button:SetScript("OnClick",TC.OpenAppearance)

    TC.appearanceButton = button
end