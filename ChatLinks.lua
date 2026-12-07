local TC = TchatchimieUI

local function readableText(text)
    if type(issecretvalue) == "function" and issecretvalue(text) then return nil end
    if type(text) == "string" and text ~= "" then return text end
end

local linkPattern = "|H.-|h.-|h"

function TC.IsChatLinkText(text)
    return readableText(text) ~= nil and text:find(linkPattern) ~= nil
end

function TC.IsStandaloneChatLink(text)
    if not readableText(text) then return false end
    return text:match("^" .. linkPattern .. "$") ~= nil
        or text:match("^|c%x%x%x%x%x%x%x%x" .. linkPattern .. "|r$") ~= nil
        or text:match("^|cn[%w_]+:" .. linkPattern .. "|r$") ~= nil
end

function TC.PlayerNameLink(message, label)
    if message.noPlayerLink or not readableText(message.author) or type(GetPlayerLink) ~= "function" then return label end
    local context = TC.playerLinkContext[message]
    local ok, link = pcall(GetPlayerLink, message.author, label,
        context and context[1], context and context[2], context and context[3])
    return ok and readableText(link) or label
end

local function nativeLinkDestination()
    local professions = ProfessionsFrame and ProfessionsFrame.CraftingPage
    local recipes = professions and professions.RecipeList
    return (ChatFrameUtil and ChatFrameUtil.GetActiveWindow and ChatFrameUtil.GetActiveWindow())
        or (MacroFrameText and MacroFrameText:HasFocus())
        or (recipes and recipes.SearchBox and recipes.SearchBox:HasFocus())
        or (CommunitiesFrame and CommunitiesFrame.ChatEditBox and CommunitiesFrame.ChatEditBox:HasFocus())
        or (AuctionHouseFrame and AuctionHouseFrame:IsVisible())
end

local function characterNameFromLink(link)
    if type(link) ~= "string" then return end
    local linkType, options = link:match("^([^:]+):(.+)$")
    if linkType ~= "player" or type(options) ~= "string" then return end
    local name = options:match("^([^:]+)")
    if name and name ~= "" then return name end
end

local function openPlayerContextMenu(owner, name)
    if not MenuUtil or type(MenuUtil.CreateContextMenu) ~= "function" then return false end
    MenuUtil.CreateContextMenu(owner, function(_, menu)
        menu:CreateButton(WHISPER or "Chuchoter", function()
            if not TC.FocusPlayerWhisper(name) and ChatFrameUtil and ChatFrameUtil.SendTell then
                ChatFrameUtil.SendTell(name, DEFAULT_CHAT_FRAME)
            end
        end)
        if C_PartyInfo and type(C_PartyInfo.InviteUnit) == "function" then
            menu:CreateButton(INVITE or "Inviter", function()
                C_PartyInfo.InviteUnit(name)
            end)
        end
        if StaticPopup_Show then
            menu:CreateButton(IGNORE or "Ignorer", function()
                StaticPopup_Show("ADD_IGNORE", name)
            end)
        end
        menu:CreateButton("Copier le nom de personnage", function()
            if TC.ShowCopyText then TC.ShowCopyText(name) end
        end)
    end)
    return true
end

function TC.InsertChatLink(text)
    local edit = TC.editBox
    if not readableText(text) or not edit or (TC.activeView and TC.activeView.role == "journal" and TC.IsJournalReadOnly(TC.activeView))
        or not edit:IsVisible() or not edit:HasFocus() then return false end
    local draft = edit:GetText()
    if type(issecretvalue) == "function" and issecretvalue(draft) then return false end
    local maximum = edit:GetMaxBytes() or 0
    if maximum > 0 and #(draft or "") + #text > maximum then
        UIErrorsFrame:AddMessage("Le lien entier ne tient pas dans le brouillon.", 1, 0.35, 0.25, 1)
        return false
    end
    return pcall(edit.Insert, edit, text)
end

local lastInsert
local function afterNativeInsert(text)
    if not TC.IsChatLinkText(text) then return end
    -- If Blizzard already has an active editor, it owns this insertion.
    if nativeLinkDestination() then return end
    if TC.InsertChatLink(text) then
        local insertion = { edit = TC.editBox, text = text }
        lastInsert = insertion
        C_Timer.After(0, function()
            if lastInsert == insertion then lastInsert = nil end
        end)
    end
end

function TC.OpenChatWithLink(text)
    -- Some native share actions call InsertLink, then OpenChat with the same
    -- link when the underlying InsertLink reports that it found no native editor.
    if lastInsert and lastInsert.edit == TC.editBox and lastInsert.text == text then
        lastInsert = nil
        return
    end
    TC.InsertChatLink(text)
end

if ChatFrameUtil and type(ChatFrameUtil.InsertLink) == "function" and type(hooksecurefunc) == "function" then
    local nativeInsert = ChatFrameUtil.InsertLink
    hooksecurefunc(ChatFrameUtil, "InsertLink", afterNativeInsert)
    -- Forever exposes the legacy identifier as an alias of the original function.
    if ChatEdit_InsertLink == nativeInsert then
        hooksecurefunc("ChatEdit_InsertLink", afterNativeInsert)
    end
end

function TC.EnableMessageLinks(widget, value, authorMessage)
    if not TC.IsChatLinkText(value) or type(widget.SetHyperlinksEnabled) ~= "function" then return end
    if not pcall(widget.SetHyperlinksEnabled, widget, true) then return end
    local hovered
    local function leave()
        if hovered then
            hovered:OnHyperlinkLeave()
            hovered = nil
        end
    end
    widget:SetScript("OnHyperlinkEnter", function(_, link, text, region, left, bottom, width, height)
        leave()
        local origin = DEFAULT_CHAT_FRAME
        if not readableText(link) or not readableText(text) or not origin
            or type(origin.OnHyperlinkEnter) ~= "function" or type(origin.OnHyperlinkLeave) ~= "function" then return end
        hovered = origin
        origin:OnHyperlinkEnter(link, text, region, left, bottom, width, height)
    end)
    widget:SetScript("OnHyperlinkLeave", leave)
    widget:SetScript("OnHide", leave)
    widget:SetScript("OnHyperlinkClick", function(_, link, text, button)
        if not readableText(link) or not readableText(text) then return end
        if TC.SuppressCopyMenu then TC.SuppressCopyMenu(widget) end
        local isPlayer = link:match("^player[^:]*:") or link:match("^BNplayer[^:]*:")
        local characterName = characterNameFromLink(link)
        if button == "RightButton" and characterName and not IsModifiedClick()
            and openPlayerContextMenu(widget, characterName) then return end
        if authorMessage and not authorMessage.own and button == "LeftButton"
            and not IsModifiedClick() and TC.IsBlizzardChatMasked()
            and TC.FocusPlayerWhisper(authorMessage.author, authorMessage.authorGUID) then return end
        if button == "LeftButton" and IsModifiedClick("CHATLINK") and not IsModifiedClick("DRESSUP")
            and not nativeLinkDestination() then
            if authorMessage then
                local nativePopup = false
                for _, popup in ipairs({ "ADD_IGNORE", "ADD_FRIEND", "ADD_GUILDMEMBER", "CHANNEL_INVITE" }) do
                    if StaticPopup_Visible(popup) then nativePopup = true; break end
                end
                if not nativePopup and TC.InsertChatLink(authorMessage.author) then return end
            elseif not isPlayer and TC.IsChatLinkText(text) and TC.InsertChatLink(text) then return end
        end
        local origin = DEFAULT_CHAT_FRAME
        if origin and type(origin.OnHyperlinkClick) == "function" then
            origin:OnHyperlinkClick(link, text, button)
        elseif type(SetItemRef) == "function" then
            SetItemRef(link, text, button, origin)
        end
    end)
end
