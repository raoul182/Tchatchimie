local TC = TchatchimieUI
local routes = {}
local function route(role, thread, kinds)
    for kind in kinds:gmatch("%S+") do
        routes["CHAT_MSG_" .. kind] = { role = role, thread = thread, kind = kind }
    end
end

route("general", nil, "CHANNEL")
route("azeroth", "say", "SAY")
route("azeroth", "yell", "YELL")
route("azeroth", "emote", "EMOTE TEXT_EMOTE")
route("group", "party", "PARTY PARTY_LEADER")
route("group", "raid", "RAID RAID_LEADER RAID_WARNING")
route("group", "instance", "INSTANCE_CHAT INSTANCE_CHAT_LEADER")
route("guild", "guild-chat", "GUILD")
route("guild", "officer", "OFFICER")
route("guild", "whispers", "WHISPER WHISPER_INFORM BN_WHISPER BN_WHISPER_INFORM")
route("journal", "journal-xp", "COMBAT_XP_GAIN")
route("journal", "journal-rep", "COMBAT_FACTION_CHANGE")
route("journal", "journal-loot", "LOOT MONEY CURRENCY")
route("journal", "journal-info", "SYSTEM SKILL TRADESKILLS COMBAT_HONOR_GAIN OPENING PET_INFO TARGETICONS CHANNEL_NOTICE CHANNEL_NOTICE_USER")

local function readable(value, expected)
    if type(issecretvalue) == "function" then
        local ok, secret = pcall(issecretvalue, value)
        if not ok or secret then return nil end
    end
    if type(value) == expected then return value end
end

local function call(api, ...)
    if type(api) == "function" then
        local ok, value, second = pcall(api, ...)
        if ok then return readable(value, "string"), readable(second, "string") end
    end
end

local portraitAtlases = {}
local function racePortraitAtlas(race, sex)
    if not race or (sex ~= 2 and sex ~= 3) or not C_Texture or not C_Texture.GetAtlasInfo then return end
    local token = race:lower()
    if not token:match("^%a+$") then return end
    local key = token .. sex
    if portraitAtlases[key] ~= nil then return portraitAtlases[key] or nil end
    local gender = sex == 2 and "male" or "female"
    local display = token == "scourge" and "undead" or token
    for _, prefix in ipairs({ "raceicon128-", "raceicon-" }) do
        local atlas = prefix .. display .. "-" .. gender
        local ok, info = pcall(C_Texture.GetAtlasInfo, atlas)
        if ok and readable(info, "table") then
            portraitAtlases[key] = atlas
            return atlas
        end
    end
    portraitAtlases[key] = false
end

local function identity(guid, own)
    local class, race, sex
    if own then
        local _, playerClass = call(UnitClass, "player")
        local _, playerRace = call(UnitRace, "player")
        class, race = playerClass, playerRace
        if type(UnitSex) == "function" then
            local ok, value = pcall(UnitSex, "player")
            if ok then sex = readable(value, "number") end
        end
    end
    if guid and guid ~= "" and type(GetPlayerInfoByGUID) == "function" then
        local ok, _, guidClass, _, guidRace, guidSex = pcall(GetPlayerInfoByGUID, guid)
        if ok then
            class = class or readable(guidClass, "string")
            race = race or readable(guidRace, "string")
            sex = sex or readable(guidSex, "number")
        end
    end
    if not class and guid and guid ~= "" then
        -- Match a native unit by GUID, never by its display name.
        local unit
        if call(UnitGUID, "target") == guid then unit = "target"
        elseif call(UnitGUID, "mouseover") == guid then unit = "mouseover" end
        if unit then
            local _, unitClass = call(UnitClass, unit)
            if unitClass ~= "" then class = unitClass end
        end
    end
    local color = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    local portrait
    if (race == "Human" or race == "Dwarf") and (sex == 2 or sex == 3) then
        portrait = "Interface\\Icons\\Achievement_Character_" .. race .. (sex == 2 and "_Male" or "_Female")
    end
    return class, color and { color.r, color.g, color.b }, portrait, racePortraitAtlas(race, sex)
end

local seen = {}
TC.playerLinkContext = setmetatable({}, { __mode = "k" })
TC.chatReception = { unavailable = {}, skipped = 0 }
local function receive(_, event, body, sender, _, channel, _, _, _, channelIndex, baseName, _, lineID, guid, bnID)
    local target = routes[event] or { kind = event:match("^CHAT_MSG_(.+)$") }
    body = readable(body, "string")
    if not body or body == "" then
        TC.chatReception.skipped = TC.chatReception.skipped + 1
        return
    end
    -- Blizzard uses this notice code to update or format channel membership.
    if event == "CHAT_MSG_CHANNEL_NOTICE" and body == "YOU_CHANGED" then return end

    lineID = readable(lineID, "number")
    local key = lineID and lineID > 0 and (event .. ":" .. lineID) or nil
    if key and seen[key] then return end

    local battleNet = target.kind == "BN_WHISPER" or target.kind == "BN_WHISPER_INFORM"
    local battleNetContact = battleNet and TC.ResolveBattleNetContact(sender, guid, bnID, lineID)
    local battleNetTab = battleNet and (battleNetContact.identityKind == "unresolved"
        and "__recovery" or TC.BattleNetWhisperTab())
    local targets
    if target.thread ~= "whispers" and not battleNet then
        local channelName = readable(baseName, "string")
        if not channelName or channelName == "" then
            channelName = readable(channel, "string")
            if channelName then channelName = channelName:gsub("^%d+%.%s*", "") end
        end
        targets = TC.FilterTargets(event, readable(channelIndex, "number"), channelName, body)
        if targets and #targets == 0 then return end
        if not targets and not target.role then return end
    end
    local system = targets and not targets[1].leaf.dialogue or (not targets and target.role == "journal")
    local own = false
    local author, authorGUID, class, color, portrait, portraitAtlas
    if not system then
        sender, guid = readable(sender, "string"), readable(guid, "string")
        if battleNet and (not sender or sender == "") then sender = battleNetContact.displayName end
        local outgoing = target.kind == "WHISPER_INFORM" or target.kind == "BN_WHISPER_INFORM"
        local playerGUID = call(UnitGUID, "player")
        local playerName, realm = call(UnitFullName, "player")
        if not playerName or playerName == "" then playerName, realm = call(UnitName, "player") end
        local fullName = playerName and realm and realm ~= "" and (playerName .. "-" .. realm) or playerName
        local hasGUID = guid and guid ~= ""
        own = outgoing or (hasGUID and playerGUID and guid == playerGUID)
            or ((not hasGUID or not playerGUID or playerGUID == "") and sender
                and (sender == playerName or sender == fullName)) or false
        author = sender
        if own and fullName and fullName ~= "" then author = fullName end
        if (not author or author == "") and targets and not outgoing then
            system = true
        elseif not author or author == "" or (outgoing and
            (not fullName or fullName == "" or not sender or sender == "")) then
            TC.chatReception.skipped = TC.chatReception.skipped + 1
            return
        end
        authorGUID = guid
        if own then authorGUID = playerGUID end
        if battleNet and not own then authorGUID = nil end
        class, color, portrait, portraitAtlas = identity(authorGUID, own)
    end
    if key then seen[key] = true end

    local roleTab = target.role and TC.GetTabByRole(target.role)
    local fallbackTab = not roleTab and not TC.filterRoutingActive and TC.GetWritableFallbackTab()
    local view = (roleTab and TC.views[roleTab.key]) or (fallbackTab and TC.views[fallbackTab.key])
    local threadKey = target.thread
    local whisperItem
    local conversation = threadKey
    if target.kind == "CHANNEL" and not targets then
        threadKey = "general"
        baseName, channel = readable(baseName, "string"), readable(channel, "string")
        channelIndex = readable(channelIndex, "number")
        conversation = channel and channel ~= "" and channel or (baseName and baseName ~= "" and baseName or nil)
        if not conversation and channelIndex and channelIndex > 0 then conversation = channelIndex end
        for _, thread in ipairs(view.threads) do
            if thread.title == baseName or thread.title == channel then threadKey = thread.key; break end
        end
    elseif threadKey == "whispers" or battleNet then
        local playerGUID = call(UnitGUID, "player")
        local peerGUID = guid and guid:match("^Player%-") and guid ~= playerGUID and guid or nil
        local item = TC.GetWhisperThread(battleNet and battleNetContact.displayName or sender,
            not battleNet and peerGUID or nil, battleNetTab, nil, battleNet, battleNetContact)
        whisperItem = item
        if battleNet then
            item.accountID = battleNetContact.accountID or item.accountID
            item.accountIDSessionNonce = battleNetContact.sessionNonce or item.accountIDSessionNonce
            item.battleNetGUID = battleNetContact.accountGUID or item.battleNetGUID
            item.battleTag = battleNetContact.battleTag or item.battleTag
            item.battleNetIdentity = battleNetContact.identity or item.battleNetIdentity
            item.battleNetIdentityKind = battleNetContact.identityKind or item.battleNetIdentityKind
            item.target = battleNetContact.sender or item.target
            item.title = battleNetContact.displayName or item.title
        end
        if not battleNet and TC.RerouteWhisper and TC.RerouteWhisper(item)
            and TC.RebuildTabNavigation then TC.RebuildTabNavigation() end
        view, threadKey = item.view, item.key
        if not TC.IsThreadEnabled(view, item) then
            if battleNet then
                TC.MoveWhisper(item, "__recovery", false, nil)
                view = item.view
            else return end
        end
        conversation = threadKey
    end
    local message = {
        text = body, author = author, class = class, classColor = color, portrait = portrait, portraitAtlas = portraitAtlas,
        authorGUID = authorGUID and authorGUID ~= "" and authorGUID or nil,
        own = own, system = system, chatType = target.kind, time = date("%H:%M"),
        conversation = conversation, noPlayerLink = target.kind:match("^BN_") ~= nil,
    }
    if not system and not own and lineID and lineID > 0 and ChatFrameUtil
        and type(ChatFrameUtil.GetChatCategory) == "function" and type(FCFManager_GetChatTarget) == "function" then
        local group = call(ChatFrameUtil.GetChatCategory, target.kind)
        if group then
            local ok, chatTarget = pcall(FCFManager_GetChatTarget, group, sender, readable(channelIndex, "number"))
            if ok then
                TC.playerLinkContext[message] = {
                    lineID, group, readable(chatTarget, "string") or readable(chatTarget, "number"),
                }
            end
        end
    end
    if targets then
        local context = TC.playerLinkContext[message]
        for _, destination in ipairs(targets) do
            local copy = {}
            for field, value in pairs(message) do copy[field] = value end
            copy.conversation = destination.key
            TC.playerLinkContext[copy] = context
            TC.StoreMessage(destination.view, destination.key, copy)
        end
    elseif view and TC.IsThreadEnabled(view, view.byKey[threadKey]) then
        TC.StoreMessage(view, threadKey, message)
        if (event == "CHAT_MSG_WHISPER" or event == "CHAT_MSG_BN_WHISPER")
            and not own and whisperItem and TC.NotifyDetachedMessage then
            TC.NotifyDetachedMessage(event == "CHAT_MSG_BN_WHISPER" and "battlenet" or "whisper", whisperItem, message)
        end
    end
end

local listener = CreateFrame("Frame")
listener:SetScript("OnEvent", receive)
TC.chatReception.dispatch = receive
local registeredEvents = {}
local function register(event)
    if registeredEvents[event] then return end
    local ok, registered = pcall(listener.RegisterEvent, listener, event)
    if not ok or registered == false then TC.chatReception.unavailable[event] = true end
    if ok and registered ~= false then registeredEvents[event] = true end
end
for event in pairs(routes) do register(event) end
function TC.RegisterFilterEvents(events)
    for event in pairs(events) do
        if event:match("^CHAT_MSG_") and not TC.chatReception.unavailable[event] then register(event) end
    end
end
