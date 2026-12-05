local addonName = ...
local TC = {}
_G.TchatchimieUI = TC

TC.name = addonName or "Tchatchimie"
TC.version = "0.3.0-alpha10"

TC.activeTab = "general"


local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(_, _, loadedName)
    if loadedName ~= TC.name then
        return
    end

    if type(TchatchimieV3DB) ~= "table" then
        TchatchimieV3DB = { version = 1 }
    end
    TC.db = TchatchimieV3DB

    SLASH_TCHATCHIMIE1 = "/tc"
    SLASH_TCHATCHIMIE2 = "/tchatchimie"
    SlashCmdList.TCHATCHIMIE = function()
        if TC.frame and TC.frame:IsShown() then
            TC.frame:Hide()
            return
        end

        if not TC.frame and TC.Build then
            local ok, err = pcall(TC.Build)
            if not ok then
                if TC.frame then
                    pcall(function()
                        TC.frame:Hide()
                        TC.frame:SetParent(nil)
                    end)
                    TC.frame = nil
                end
                if type(print) == "function" then
                    print("|cffff5555Tchatchimie : ouverture impossible.|r " .. tostring(err))
                elseif type(geterrorhandler) == "function" then
                    geterrorhandler()(err)
                end
                return
            end
        end

        if TC.frame then
            TC.frame:Show()
            if TC.messageScroll then TC.messageScroll:AppendMessages() end
        end
    end
end)
