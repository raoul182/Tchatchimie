
local _, TC = ...

local function ActiveTab()
    local edit = TC.editBox

    if edit then
        for index,w in pairs(TC.detachedWindows or {}) do
            if edit:GetParent() == w.composer then
                return TC.tabs[index],w
            end
        end
    end

    return TC.tabs[TC.selected],nil
end

local function FixDestination()
    local edit = TC.editBox

    if not edit or not TC.writing then
        return
    end

    local kind = edit:GetAttribute("chatType") or "SAY"
    local target = edit:GetAttribute("tellTarget")

    local _,window = ActiveTab()

    local label = window and window.destinationLabel
        or TC.destinationLabel

    local color = ChatTypeInfo and ChatTypeInfo[kind]

    if kind == "WHISPER" then
        color = color or {r=1,g=0.5,b=1}

        if label and target and target ~= "" then
            label:SetText("À : "..target)
        end
    elseif label then
        local value = label:GetText()

        if value then
            value = value:gsub("[:%s]+$",":")
            label:SetText(value)
        end
    end

    if color then
        edit:SetTextColor(color.r,color.g,color.b)

        if label then
            label:SetTextColor(
                color.r,color.g,color.b
            )
        end
    end
end

local function Install()
    if not TC.editBox or not TC.tabs then
        return
    end

    if TC.composerFixInstalled then return end
    TC.composerFixInstalled = true

    local edit = TC.editBox
    local opening = false

    -- Conserver le raccourci natif OPENCHAT.
    -- Ne pas remplacer les raccourcis clavier.

    if type(ChatFrame_OpenChat) == "function" then
        hooksecurefunc("ChatFrame_OpenChat",function()
            if opening then return end

            C_Timer.After(0,function()
                if opening then return end

                if edit:IsVisible()
                and edit:HasFocus() then
                    return
                end

                local tab = ActiveTab()

                if not tab or not tab.kind then
                    return
                end

                opening = true

                local ok,err = pcall(function()
                    TC.SetExpanded(true)
                    TC.OpenComposer(tab)
                end)

                opening = false

                if not ok and TC.errors then
                    table.insert(
                        TC.errors,
                        "OpenChat: "..tostring(err)
                    )
                end
            end)
        end)
    end

    -- Si Blizzard active directement son champ,
    -- redeployer le parent avant la prise de focus.

    if type(ChatEdit_ActivateChat) == "function" then
        hooksecurefunc("ChatEdit_ActivateChat",function(box)
            if box ~= edit then return end
            if opening then return end

            local _,window = ActiveTab()

            if not window then
                TC.SetExpanded(true)
                TC.composer:Show()
            else
                window:Show()
                window.composer:Show()
            end

            edit:Show()
        end)
    end

    -- Reappliquer les couleurs natives apres
    -- la synchronisation graphique du compositeur.

    if TC.SyncComposerAppearance then
        local originalSync = TC.SyncComposerAppearance

        TC.SyncComposerAppearance = function(...)
            originalSync(...)
            FixDestination()
        end
    end

    edit:HookScript("OnAttributeChanged",function(_,key)
        if key == "chatType"
        or key == "tellTarget" then
            C_Timer.After(0,FixDestination)
        end
    end)

    edit:HookScript("OnEditFocusGained",function()
        C_Timer.After(0,FixDestination)
    end)

    edit:HookScript("OnTextChanged",function()
        FixDestination()
    end)

    SLASH_TCHATCHIMIECOMPOSER1 = "/tcsaisie"

    SlashCmdList.TCHATCHIMIECOMPOSER = function()
        local tab = ActiveTab()

        if tab and tab.kind then
            TC.SetExpanded(true)
            TC.OpenComposer(tab)
        end
    end
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")

loader:SetScript("OnEvent",function(self)
    self:UnregisterAllEvents()
    C_Timer.After(0.5,Install)
end)
