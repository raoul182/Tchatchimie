local _, TC = ...

local window
local report

local function BuildReport()
    local version,build,_,interface = GetBuildInfo()

    local lines = {
        "TCHATCHIMIE - DIAGNOSTIC",
        "Version : "..TC.version,
        "Client : "..tostring(version),
        "Build : "..tostring(build),
        "Interface : "..tostring(interface),
        "Langue : "..GetLocale(),
        "",
        "Erreurs : "..#TC.errors,
        "Champ natif : "..tostring(TC.editBox == ChatFrame1EditBox),
        "Conversation visible : "..tostring(TC.expanded),
        "Ecriture active : "..tostring(TC.writing),
        "Onglet : "..tostring(TC.selected)
    }

    if TC.editBox then
        table.insert(lines,
            "Parent : "..tostring(
                TC.editBox:GetParent() == TC.composer
            )
        )

        table.insert(lines,
            "Destination : "..tostring(
                TC.editBox:GetAttribute("chatType")
            )
        )
    end

    for _,err in ipairs(TC.errors) do
        table.insert(lines,err)
    end

    return table.concat(lines,"\n")
end

function TC.OpenDiagnostic()
    if not window then
        window = CreateFrame(
            "Frame","TchatchimieDiagnostic",
            UIParent,"BackdropTemplate"
        )

        window:SetSize(600,360)
        window:SetPoint("CENTER")
        window:SetFrameStrata("DIALOG")
        window:EnableMouse(true)

        window:SetBackdrop({
            bgFile="Interface\\Buttons\\WHITE8X8",
            edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",
            edgeSize=12
        })

        window:SetBackdropColor(0.04,0.04,0.04,0.98)

        local close = CreateFrame(
            "Button",nil,window,"UIPanelCloseButton"
        )

        close:SetPoint("TOPRIGHT",-4,-4)

        report = CreateFrame("EditBox",nil,window)

        report:SetPoint("TOPLEFT",20,-30)
        report:SetPoint("BOTTOMRIGHT",-20,50)
        report:SetMultiLine(true)
        report:SetAutoFocus(false)
        report:SetFontObject(ChatFontNormal)
        report:EnableMouse(true)

        local copy = CreateFrame(
            "Button",nil,window,"UIPanelButtonTemplate"
        )

        copy:SetSize(160,26)
        copy:SetPoint("BOTTOM",0,12)
        copy:SetText("Tout sélectionner")

        copy:SetScript("OnClick",function()
            report:SetFocus()
            report:HighlightText(0,-1)
        end)
    end

    report:SetText(BuildReport())
    window:Show()
end

SLASH_TCHATCHIMIEDIAG1 = "/tcdiag"

SlashCmdList.TCHATCHIMIEDIAG = function()
    TC.OpenDiagnostic()
end

function TC.InitializeDiagnostic()
    local button = CreateFrame(
        "Button",nil,UIParent,"UIPanelButtonTemplate"
    )

    button:SetSize(110,24)
    button:SetPoint("TOP",UIParent,"TOP",0,-35)
    button:SetText("Diagnostic")

    button:SetScript("OnClick",TC.OpenDiagnostic)
end