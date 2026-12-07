local addonName = ...
local TC = {}
_G.TchatchimieUI = TC

TC.name = addonName or "Tchatchimie"
TC.version = "0.6.0-alpha22"

TC.activeTab = "general"


SLASH_TCHATCHIMIEBLIZZARD1 = "/tcblizzard"
SlashCmdList.TCHATCHIMIEBLIZZARD = function(argument)
    if argument == "status" and TC.ReportBlizzardChatStatus then
        TC.ReportBlizzardChatStatus()
        return
    end
    if TC.db then TC.db.showBlizzardChat = true end
    if TC.ShowBlizzardChat then TC.ShowBlizzardChat(true) end
end

function TC.Open(preserveUnread)
    if TC.ready and TC.frame and TC.frame:IsShown() then return true end
    local ok, err = pcall(function()
        if not TC.frame or TC.needsRebuild then TC.Build() end
        TC.frame:Show()
        if TC.composeFrame then TC.composeFrame:RefreshDestination() end
        if TC.sidebar then TC.sidebar:AppendThreads() end
        if TC.messageScroll then
            TC.messageScroll:AppendMessages()
            TC.messageScroll:Present(not preserveUnread)
        elseif not preserveUnread then
            TC.MarkCurrentConversationRead()
        end
    end)
    if not ok then
        TC.ready = false
        if TC.ReleaseNotificationMedallions then pcall(TC.ReleaseNotificationMedallions, TC.medallion) end
        if TC.medallion then
            TC.medallion = nil
        end
        if TC.SyncBlizzardChat then pcall(TC.SyncBlizzardChat) end
        if TC.frame then
            pcall(function()
                TC.frame:Hide()
                TC.frame:UnregisterAllEvents()
                TC.frame:SetParent(nil)
            end)
            TC.frame = nil
        end
        TC.reportingChatError = true
        pcall(print, "|cffff5555Tchatchimie : ouverture impossible.|r " .. tostring(err))
        TC.reportingChatError = false
        return false
    end
    TC.ready = true
    if TC.SyncBlizzardChat then TC.SyncBlizzardChat() end
    return true
end

function TC.Close()
    if TC.editBox then TC.editBox:ClearFocus() end
    if TC.frame then TC.frame:Hide() end
end

function TC.Toggle()
    if TC.frame and TC.frame:IsShown() then
        TC.Close()
    else
        TC.Open()
    end
end

SLASH_TCHATCHIMIE1 = "/tc"
SLASH_TCHATCHIMIE2 = "/tchatchimie"
SlashCmdList.TCHATCHIMIE = function()
    TC.Toggle()
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:RegisterEvent("PLAYER_ENTERING_WORLD")
loader:RegisterEvent("PLAYER_LOGOUT")
loader:SetScript("OnEvent", function(self, event, loadedName, reloading)
    if event == "ADDON_LOADED" then
        if loadedName ~= TC.name then return end
        if type(TchatchimieV3DB) ~= "table" then TchatchimieV3DB = { version = 1 } end
        TC.db = TchatchimieV3DB
        TC.InitializeTabs()
        self:UnregisterEvent("ADDON_LOADED")
    elseif event == "PLAYER_LOGOUT" then
        if TC.SaveSessionHistory then TC.SaveSessionHistory() end
    elseif TC.db then
        self:UnregisterEvent("PLAYER_ENTERING_WORLD")
        if TC.BeginBattleNetSession then TC.BeginBattleNetSession(reloading) end
        TC.RefreshFilterRouting()
        if TC.RestoreSessionHistory then TC.RestoreSessionHistory(reloading) end
        TC.Open()
    end
end)

