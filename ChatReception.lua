local TC = TchatchimieUI
local routes = {}
local function route(tab, thread, kinds)
    for kind in kinds:gmatch("%S+") do
        routes["CHAT_MSG_" .. kind] = { tab = tab, thread = thread, kind = kind }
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
route("guild", "whispers", "WHISPER WHISPER_INFORM")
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

local function identity(guid)
    if not guid or type(GetPlayerInfoByGUID) ~= "function" then return end
    local ok, _, class, _, race, sex = pcall(GetPlayerInfoByGUID, guid)
    if not ok then return end
    class, race, sex = readable(class, "string"), readable(race, "string"), readable(sex, "number")
    local color = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    local portrait
    if (race == "Human" or race == "Dwarf") and (sex == 2 or sex == 3) then
        portrait = "Interface\\Icons\\Achievement_Character_" .. race .. (sex == 2 and "_Male" or "_Female")
    end
    return class, color and { color.r, color.g, color.b }, portrait
end

local seen = {}
TC.chatReception = { unavailable = {}, skipped = 0, whispers = {} }
local function receive(_, event, body, sender, _, channel, _, _, _, _, baseName, _, lineID, guid)
    local target = routes[event]
    body = readable(body, "string")
    if not body or body == "" then
        TC.chatReception.skipped = TC.chatReception.skipped + 1
        return
    end
    local system = target.tab == "journal"
    sender, guid = readable(sender, "string"), readable(guid, "string")
    local outgoing = target.kind == "WHISPER_INFORM"
    local playerGUID = call(UnitGUID, "player")
    local playerName, realm = call(UnitName, "player")
    local fullName = playerName and realm and realm ~= "" and (playerName .. "-" .. realm) or playerName
    local own = not system and (outgoing or (guid and guid ~= "" and guid == playerGUID)
        or ((not guid or guid == "") and sender and (sender == playerName or sender == fullName))) or false
    local author = outgoing and fullName or sender
    if not system and (not author or author == "") then
        TC.chatReception.skipped = TC.chatReception.skipped + 1
        return
    end

    lineID = readable(lineID, "number")
    if lineID and lineID > 0 then
        local key = event .. ":" .. lineID
        if seen[key] then return end
        seen[key] = true
    end

    local class, color, portrait
    if not system then class, color, portrait = identity(own and playerGUID or guid) end
    local view = TC.views[target.tab]
    local threadKey = target.thread
    local conversation = threadKey
    if target.kind == "CHANNEL" then
        conversation = readable(baseName, "string") or readable(channel, "string")
        for _, thread in ipairs(view.threads) do
            if thread.title == conversation then threadKey = thread.key; break end
        end
    elseif threadKey == "whispers" then
        conversation = sender
    end
    local message = {
        text = body, author = author, class = class, classColor = color, portrait = portrait,
        own = own, system = system, chatType = target.kind, time = date("%H:%M"),
        conversation = conversation,
    }
    view.messages[#view.messages + 1] = message
    for _, thread in ipairs(view.threads) do
        if thread.key == threadKey then
            thread.messages[#thread.messages + 1] = message
            break
        end
    end
    if target.thread == "whispers" and conversation and conversation ~= "" then
        local peers = TC.chatReception.whispers
        peers[conversation] = peers[conversation] or {}
        table.insert(peers[conversation], message)
    end
    if TC.OnChatMessage then TC.OnChatMessage(view) end
end

for _, view in pairs(TC.views) do
    for _, thread in ipairs(view.threads) do thread.messages = {} end
end
local listener = CreateFrame("Frame")
listener:SetScript("OnEvent", receive)
for event in pairs(routes) do
    local ok = pcall(listener.RegisterEvent, listener, event)
    if not ok then TC.chatReception.unavailable[event] = true end
end
