local TC = TchatchimieUI

local kinds = {
    SAY = { "say", "Dire" }, YELL = { "yell", "Crier" }, EMOTE = { "emote", "Emote" },
    PARTY = { "party", "Groupe" }, RAID = { "raid", "Raid" },
    INSTANCE_CHAT = { "instance", "Instance" },
    GUILD = { "guild-chat", "Guilde" }, OFFICER = { "officer", "Officier" },
}

local function readable(value, expected)
    if type(issecretvalue) == "function" then
        local ok, secret = pcall(issecretvalue, value)
        if not ok or secret then return nil end
    end
    if type(value) == expected then return value end
end

local groupContextLabels = {
    solo = { key = "solo", label = "Aucun groupe", icon = "Interface\\AddOns\\Tchatchimie\\Textures\\IconGroup.tga" },
    groupOutdoor = { key = "groupOutdoor", label = "Groupe", icon = "Interface\\AddOns\\Tchatchimie\\Textures\\IconGroup.tga" },
    groupInstance = { key = "groupInstance", label = "Instance", icon = "Interface\\AddOns\\Tchatchimie\\Textures\\IconInstance.tga" },
    raidOutdoor = { key = "raidOutdoor", label = "Raid", icon = "Interface\\AddOns\\Tchatchimie\\Textures\\IconRaid.tga" },
    raidInstance = { key = "raidInstance", label = "Raid en instance", icon = "Interface\\AddOns\\Tchatchimie\\Textures\\IconRaid.tga" },
}

function TC.GetGroupBehavior()
    if type(TC.db.groupBehavior) ~= "table" then TC.db.groupBehavior = {} end
    local settings = TC.db.groupBehavior
    if type(settings.detectContext) ~= "boolean" then settings.detectContext = true end
    if type(settings.adaptName) ~= "boolean" then settings.adaptName = true end
    if type(settings.autoSelectChannel) ~= "boolean" then settings.autoSelectChannel = true end
    return settings
end

function TC.SetGroupBehavior(key, value)
    local allowed = { detectContext = true, adaptName = true, autoSelectChannel = true }
    if not allowed[key] or type(value) ~= "boolean" then return false end
    local settings = TC.GetGroupBehavior()
    if settings[key] == value then return true end
    settings[key] = value
    TC.RefreshGroupContext()
    if TC.RefreshGroupSidebar then TC.RefreshGroupSidebar() end
    if TC.composeFrame and type(TC.composeFrame.RefreshDestination) == "function" then
        TC.composeFrame:RefreshDestination()
    end
    return true
end

local function safeGroupQuery(fn, category)
    if type(fn) ~= "function" or type(category) ~= "number" then return false end
    local ok, value = pcall(fn, category)
    return ok and readable(value, "boolean") == true
end

function TC.RefreshGroupContext()
    if not TC.db then return nil end
    local settings = TC.GetGroupBehavior()
    local context
    if settings.detectContext then
        local home, instance = _G.LE_PARTY_CATEGORY_HOME, _G.LE_PARTY_CATEGORY_INSTANCE
        local inHomeGroup = safeGroupQuery(IsInGroup, home)
        local inHomeRaid = safeGroupQuery(IsInRaid, home)
        local inInstanceGroup = safeGroupQuery(IsInGroup, instance)
        local inInstanceRaid = safeGroupQuery(IsInRaid, instance)
        local inWorld, instanceType = false, "none"
        if type(IsInInstance) == "function" then
            local ok, inside, kind = pcall(IsInInstance)
            if ok then
                inWorld = readable(inside, "boolean") == true
                instanceType = readable(kind, "string") or "none"
            end
        end
        if not inHomeGroup and not inHomeRaid and not inInstanceGroup and not inInstanceRaid then
            context = groupContextLabels.solo
        elseif inHomeRaid or inInstanceRaid then
            context = (inWorld and (instanceType == "raid" or instanceType == "party")) and groupContextLabels.raidInstance
                or groupContextLabels.raidOutdoor
        elseif inHomeGroup or inInstanceGroup then
            context = (inWorld and instanceType == "party") and groupContextLabels.groupInstance
                or groupContextLabels.groupOutdoor
        else
            context = groupContextLabels.solo
        end
    end
    local oldKey = TC.groupContext and TC.groupContext.key
    TC.groupContext = context
    if oldKey ~= (context and context.key) and TC.RefreshGroupSidebar then TC.RefreshGroupSidebar() end
    return context
end

function TC.GetGroupRoutePresentation(view, route)
    local settings = TC.GetGroupBehavior()
    if view and view.role == "group" and route and route.kind ~= "WHISPER" and settings.adaptName then
        local context = TC.groupContext or TC.RefreshGroupContext()
        if context then return context.label, context.icon end
    end
    return route and route.label or "Canal", nil
end

function TC.GetGroupThreadPresentation(view, item)
    local settings = TC.GetGroupBehavior()
    if not view or view.role ~= "group" or not item or not settings.adaptName then return nil end
    local context = TC.groupContext or TC.RefreshGroupContext()
    if not context then return nil end
    local title, icon, tooltip
    if context.key == "groupInstance" and item.key == "party" then
        title, icon = "Instance · Groupe", context.icon
        tooltip = "Contexte : Instance. Les messages restent classés dans le filtre Groupe."
    elseif context.key == "raidInstance" and item.key == "instance" then
        title, icon = "Raid · instance", context.icon
        tooltip = "Contexte : Raid en instance. Filtre de réception : Instance."
    elseif context.key == "raidInstance" and item.key == "raid" then
        title, icon = "Raid · canal raid", context.icon
        tooltip = "Contexte : Raid en instance. Filtre de réception : Raid."
    end
    if not title then return nil end
    local custom = TC.GetCustomThreadIcon and TC.GetCustomThreadIcon(view, item)
    return title, custom or icon, tooltip
end

local function available(kind)
    if kind == "PARTY" then return safeGroupQuery(IsInGroup, _G.LE_PARTY_CATEGORY_HOME) end
    if kind == "RAID" then return safeGroupQuery(IsInRaid, _G.LE_PARTY_CATEGORY_HOME) end
    if kind == "INSTANCE_CHAT" then
        return safeGroupQuery(IsInGroup, _G.LE_PARTY_CATEGORY_INSTANCE)
            or safeGroupQuery(IsInRaid, _G.LE_PARTY_CATEGORY_INSTANCE)
    end
    if kind == "GUILD" then return IsInGuild() and C_GuildInfo and C_GuildInfo.CanSpeakInGuildChat() end
    if kind == "OFFICER" then return IsInGuild() and C_GuildInfo and C_GuildInfo.IsGuildOfficer() end
    return true
end

local function channel(index)
    local id, name, _, community = GetChannelName(index)
    id, name = readable(id, "number"), readable(name, "string")
    if not id or id <= 0 or not name or name == "" or readable(community, "boolean") == true then return end
    return { kind = "CHANNEL", target = tostring(id), key = "CHANNEL:" .. name:lower(),
        label = id .. ". " .. name, name = name }
end

function TC.GetChatDestinations(view)
    local destinations = {}
    if TC.filterRoutingActive then
        for _, item in ipairs(view.threads) do
            if TC.IsThreadEnabled(view, item) then
                local filter = item.filter
                if item.isBattleNet then
                    local id = TC.ResolveBattleNetAccountID and TC.ResolveBattleNetAccountID(item)
                    if id and id > 0 and C_BattleNet and C_BattleNet.SendWhisper then
                        destinations[#destinations + 1] = {
                            kind = "BN_WHISPER", key = item.key, thread = item.key, target = id, label = item.title,
                        }
                    end
                elseif item.isWhisper then
                    destinations[#destinations + 1] = {
                        kind = "WHISPER", key = item.key, thread = item.key, target = item.target or item.title, label = item.title,
                    }
                elseif filter and filter.channelID and filter.channelWritable then
                    destinations[#destinations + 1] = {
                        kind = "CHANNEL", key = filter.key, thread = item.key, target = tostring(filter.channelID),
                        label = filter.channelID .. ". " .. item.title,
                    }
                elseif filter and kinds[filter.chatType] and available(filter.chatType) then
                    destinations[#destinations + 1] = {
                        kind = filter.chatType, key = filter.chatType, thread = item.key, label = item.title,
                    }
                end
            end
        end
        return destinations
    end
    if view.role == "general" then
        local maximum = Constants.ChatFrameConstants.MaxChatChannels
        for index = 1, maximum do
            local entry = channel(index)
            if entry then destinations[#destinations + 1] = entry end
        end
    end
    for _, item in ipairs(view.threads) do
        if item.isWhisper then
            destinations[#destinations + 1] = {
                kind = "WHISPER", key = item.key, thread = item.key, target = item.target or item.title, label = item.title,
            }
        else
            for kind, details in pairs(kinds) do
                if details[1] == item.key and available(kind) then
                    destinations[#destinations + 1] = {
                        kind = kind, key = kind, thread = item.key, label = item.title,
                    }
                    break
                end
            end
        end
    end
    return destinations
end

function TC.ResolveChatDestination(view, thread, selected, destinations)
    if selected then
        for _, entry in ipairs(destinations) do
            if entry.key == selected then return entry end
        end
    end
    if view.role == "group" and not (thread and thread.isWhisper) and TC.GetGroupBehavior().autoSelectChannel then
        local priority = { "INSTANCE_CHAT", "RAID", "PARTY" }
        for _, kind in ipairs(priority) do
            for _, entry in ipairs(destinations) do
                if entry.kind == kind then return entry end
            end
        end
    end
    if thread then
        local channelID
        if view.role == "general" and not TC.filterRoutingActive then
            channelID = readable(GetChannelName(thread.title), "number")
        end
        for _, entry in ipairs(destinations) do
            if entry.thread == thread.key or entry.name == thread.title
                or (channelID and entry.target == tostring(channelID)) then return entry end
        end
        return nil
    end
    if view.role ~= "general" and view.role ~= "group" then
        for _, entry in ipairs(destinations) do
            if entry.kind ~= "WHISPER" then return entry end
        end
    end
end

function TC.IsJournalReadOnly(view)
    if view.role ~= "journal" then return false end
    if not TC.filterRoutingActive then return true end
    return #TC.GetChatDestinations(view) == 0
end

local errorKinds = {
    ERR_CHAT_THROTTLED = true, ERR_CHAT_RESTRICTED = true, ERR_CHAT_MUTED = true,
    ERR_CHAT_CHANNEL_NOT_FOUND = { CHANNEL = true, COMMAND = true },
    ERR_NOT_IN_GROUP = { PARTY = true, RAID = true, INSTANCE_CHAT = true, COMMAND = true },
    ERR_NOT_IN_RAID = { RAID = true, COMMAND = true },
    ERR_GUILD_PLAYER_NOT_IN_GUILD = { GUILD = true, OFFICER = true, COMMAND = true },
}

-- The native API has no return value or request identifier for delivery.
-- Only attribute recognized chat errors to a recent attempt.
local attempt
local listener = CreateFrame("Frame")
for _, event in ipairs({ "CHAT_MSG_SYSTEM", "UI_ERROR_MESSAGE", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
    listener:RegisterEvent(event)
end
for _, event in ipairs({ "GROUP_ROSTER_UPDATE", "PLAYER_GUILD_UPDATE", "CHAT_MSG_CHANNEL_NOTICE" }) do
    listener:RegisterEvent(event)
end
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED_INDOORS" }) do
    listener:RegisterEvent(event)
end
listener:SetScript("OnEvent", function(_, event, first, second)
    if event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_GUILD_UPDATE" or event == "CHAT_MSG_CHANNEL_NOTICE"
        or event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED" or event == "ZONE_CHANGED_NEW_AREA"
        or event == "ZONE_CHANGED_INDOORS" then
        TC.RefreshGroupContext()
        if TC.composeFrame then TC.composeFrame:RefreshDestination() end
        return
    end
    if not attempt or GetTime() - attempt.time > 4 then attempt = nil; return end
    local reason
    if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        if readable(first, "string") == TC.name and readable(second, "string")
            and (attempt.nativeDispatch or second:find("SendChatMessage", 1, true)) then
            reason = "Action bloquée par le client Blizzard."
        end
    else
        local message = readable(event == "UI_ERROR_MESSAGE" and second or first, "string")
        if not message then return end
        if attempt.route.kind == "WHISPER" and attempt.route.target and type(ERR_CHAT_PLAYER_NOT_FOUND_S) == "string" then
            local ok, missing = pcall(string.format, ERR_CHAT_PLAYER_NOT_FOUND_S, attempt.route.target)
            if ok and message:lower() == missing:lower() then reason = message end
        end
        for key, kindsForError in pairs(errorKinds) do
            if (kindsForError == true or kindsForError[attempt.route.kind]) and message == _G[key] then
                reason = message
                break
            end
        end
    end
    if reason then
        local failed = attempt
        attempt = nil
        failed.restore(reason)
    end
end)

local function nativeCommand(text, current)
    local box = DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.editBox
    if not box or type(box.SendText) ~= "function" then
        return false, "Le traitement natif des commandes est indisponible."
    end
    if box:HasFocus() or readable(box:GetText(), "string") ~= "" then
        return false, "Terminez la saisie déjà ouverte dans le chat Blizzard."
    end

    local originalType, sticky = box:GetChatType(), box:GetStickyType()
    local target, channelTarget = box:GetTellTarget(), box:GetAttribute("channelTarget")
    local wasShown = box:IsShown()
    current.nativeDispatch = true
    local ok, accepted = pcall(function()
        box:SetText(text)
        if readable(box:GetText(), "string") ~= text then return false end
        box:SendText(1)
        if box:GetChatType() == "WHISPER" then
            current.route.kind = "WHISPER"
            current.route.target = readable(box:GetTellTarget(), "string")
        end
        return true
    end)
    current.nativeDispatch = false
    -- Borrow the native editor for parsing and history, then restore its draft state.
    pcall(function()
        box:SetText("")
        box:SetStickyType(sticky)
        box:SetChatType(originalType)
        box:SetTellTarget(target)
        box:SetChannelTarget(channelTarget)
        box:SetShown(wasShown)
        box:UpdateHeader()
    end)
    if not ok or not accepted or attempt ~= current then
        return false, "Commande refusée. Le brouillon est conservé. /tcblizzard rétablit le chat natif."
    end
    return true
end

function TC.SendChatDraft(text, destination, restore)
    if not text:find("%S") then return false, "Le message est vide." end
    if text:sub(1, 1) == "/" then
        local current = { time = GetTime(), route = { kind = "COMMAND" }, restore = restore }
        attempt = current
        local ok, reason = nativeCommand(text, current)
        if not ok and attempt == current then attempt = nil end
        return ok, reason
    end
    if not destination then return false, "Choisissez une destination ou utilisez une commande de chat." end
    local battleNet = destination.kind == "BN_WHISPER"
    if (battleNet and (not C_BattleNet or type(C_BattleNet.SendWhisper) ~= "function"))
        or (not battleNet and (not C_ChatInfo or type(C_ChatInfo.SendChatMessage) ~= "function")) then
        return false, "L’API de chat Blizzard est indisponible."
    end
    local byteLimit = battleNet and 4095 or 255
    if #text > byteLimit and not TC.IsChatLinkText(text) then
        return false, battleNet and "Le message Battle.net dépasse 4095 octets." or "Le message dépasse 255 octets."
    end
    local current = { time = GetTime(), route = destination, restore = restore }
    attempt = current
    local ok, accepted
    if battleNet then ok, accepted = pcall(C_BattleNet.SendWhisper, destination.target, text)
    else ok, accepted = pcall(C_ChatInfo.SendChatMessage, text, destination.kind, nil, destination.target) end
    if not ok or accepted == false or attempt ~= current then
        if attempt == current then attempt = nil end
        return false, "Le client a refusé l’envoi."
    end
    return true
end
