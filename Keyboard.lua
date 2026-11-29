local _, TC = ...

local opening = false

local function OpenSelectedComposer()
    if opening then return false end

    local edit = TC.editBox
    if not edit or not TC.tabs then
        return false
    end

    if edit:HasFocus() then
        return false
    end

    local index = TC.selected
    local tab = TC.tabs[index]

    -- Journal : conversation de lecture seule.
    -- Ne pas ouvrir de compositeur dans cet onglet.

    if not tab or not tab.kind then
        return true
    end

    opening = true

    local ok,err = pcall(function()
        TC.SetExpanded(true)
        TC.OpenComposer(tab)

        edit:Show()
        edit:SetFocus()
    end)

    opening = false

    if not ok then
        geterrorhandler()(err)
        return false
    end

    return true
end

local function InstallKeyboard()
    if TC.keyboardInstalled then return end
    if not TC.editBox then return end

    TC.keyboardInstalled = true

    local installed = 0

    -- API classique Blizzard.

    if type(ChatFrame_OpenChat) == "function" then
        local original = ChatFrame_OpenChat

        ChatFrame_OpenChat = function(text,...)
            if not opening
            and (text == nil or text == "") then
                if OpenSelectedComposer() then
                    return
                end
            end

            return original(text,...)
        end

        installed = installed + 1
    end

    -- API moderne Blizzard.

    if ChatFrameUtil
    and type(ChatFrameUtil.OpenChat) == "function" then

        local original = ChatFrameUtil.OpenChat

        ChatFrameUtil.OpenChat = function(text,...)
            if not opening
            and (text == nil or text == "") then
                if OpenSelectedComposer() then
                    return
                end
            end

            return original(text,...)
        end

        installed = installed + 1
    end

    TC.keyboardHooks = installed

    -- Diagnostic sans modification des raccourcis.

    SLASH_TCHATCHIMIECLAVIER1 = "/tcclavier"

    SlashCmdList.TCHATCHIMIECLAVIER = function()
        print("|cffffd100Tchatchimie - Clavier|r")

        print(
            "Fonctions interceptees : "
            ..tostring(TC.keyboardHooks)
        )

        print(
            "Raccourci Entree : "
            ..tostring(GetBindingAction("ENTER"))
        )

        print(
            "Raccourci pave numerique : "
            ..tostring(GetBindingAction("NUMPADENTER"))
        )

        print(
            "Onglet selectionne : "
            ..tostring(TC.selected)
        )

        print(
            "Focus : "
            ..tostring(TC.editBox:HasFocus())
        )
    end

    -- Commande de test independante du raccourci.

    SLASH_TCHATCHIMIEOUVRIR1 = "/tcouvrir"

    SlashCmdList.TCHATCHIMIEOUVRIR = function()
        C_Timer.After(0.1,function()
            OpenSelectedComposer()
        end)
    end
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")

loader:SetScript("OnEvent",function(self)
    self:UnregisterAllEvents()
    C_Timer.After(1.2,InstallKeyboard)
end)