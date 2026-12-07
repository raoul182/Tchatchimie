local TC = TchatchimieUI

local function readable(value, kind)
    if issecretvalue and issecretvalue(value) then return nil end
    if type(value) == kind then return value end
end

local function safe(api, ...)
    if type(api) ~= "function" then return end
    local ok, a, b, c, d = pcall(api, ...)
    if ok then return a, b, c, d end
end

local function lowerName(name)
    local lower = type(strlower) == "function" and strlower or string.lower
    local ok, value = pcall(lower, name)
    return ok and type(value) == "string" and value or name
end

local function compactName(name)
    return lowerName(name:match("^%s*(.-)%s*$"):gsub("%s+", " "))
end

local function legacyNameKey(name)
    local character, realm = name:match("^([^-]+)%-(.+)$")
    character = character or name
    realm = realm or readable(safe(GetNormalizedRealmName), "string")
    return lowerName(character) .. (realm and realm ~= "" and "-" .. lowerName(realm:gsub("[%s%-']", "")) or "")
end

TC.LegacyWhisperNameKey = legacyNameKey

function TC.WhisperNameKey(name)
    if type(name) ~= "string" then return "" end
    name = compactName(name)

    -- Older clients supplied Name-Realm. Forever chat senders use the complete
    -- first-name + surname display name, so only strip a suffix matching the
    -- actual normalized realm and preserve all other name components.
    local character, realm = name:match("^([^-]+)%-(.+)$")
    local localRealm = readable(safe(GetNormalizedRealmName), "string")
    if character and realm and localRealm and localRealm ~= ""
        and lowerName(realm:gsub("[%s%-']", "")) == lowerName(localRealm:gsub("[%s%-']", "")) then
        name = compactName(character)
    end
    return name
end

local function unitIdentity(unit, peer, guid)
    local unitGUID = readable(safe(UnitGUID, unit), "string")
    if guid and unitGUID and unitGUID ~= "" then return guid == unitGUID end
    local fullName = readable(safe(GetUnitName, unit, true), "string")
    if fullName and fullName ~= "" then return TC.WhisperNameKey(fullName) == peer end

    -- Fallback for clients without GetUnitName: Forever's UnitFullName second
    -- value is a surname; legacy clients may return a realm instead.
    local name, second = safe(UnitFullName, unit)
    name, second = readable(name, "string"), readable(second, "string")
    if not name or name == "" then return false end
    if second and second ~= "" then
        local localRealm = readable(safe(GetNormalizedRealmName), "string")
        if localRealm and localRealm ~= ""
            and lowerName(second:gsub("[%s%-']", "")) == lowerName(localRealm:gsub("[%s%-']", "")) then
            fullName = name .. "-" .. second
        else
            fullName = name .. " " .. second
        end
    else
        fullName = name
    end
    return TC.WhisperNameKey(fullName) == peer
end

local function groupMember(peer, guid)
    local inGroup = C_PartyInfo and C_PartyInfo.IsGUIDInGroup
    if guid and (readable(safe(inGroup, guid, LE_PARTY_CATEGORY_HOME), "boolean")
        or readable(safe(inGroup, guid, LE_PARTY_CATEGORY_INSTANCE), "boolean")) then return true end
    local count = readable(safe(GetNumGroupMembers), "number") or 0
    for index = 1, count do
        if unitIdentity("raid" .. index, peer, guid) or unitIdentity("party" .. index, peer, guid) then return true end
    end
end

local function nearby(unit)
    local distance, checked = safe(UnitDistanceSquared, unit)
    distance, checked = readable(distance, "number"), readable(checked, "boolean")
    if checked and distance then return distance >= 0 and distance <= 625 end
    local x, y, z, map = safe(UnitPosition, unit)
    local px, py, pz, playerMap = safe(UnitPosition, "player")
    x, y, z, map = readable(x, "number"), readable(y, "number"), readable(z, "number"), readable(map, "number")
    px, py, pz, playerMap = readable(px, "number"), readable(py, "number"), readable(pz, "number"), readable(playerMap, "number")
    return x and y and z and map and px and py and pz and map == playerMap
        and (x ~= 0 or y ~= 0) and (px ~= 0 or py ~= 0)
        and (x - px)^2 + (y - py)^2 + (z - pz)^2 <= 625
end

local function isContact(peer, guid)
    if guid and C_FriendList and readable(safe(C_FriendList.IsFriend, guid), "boolean") then return true end
    local friendCount = readable(safe(C_FriendList and C_FriendList.GetNumFriends), "number") or 0
    for index = 1, friendCount do
        local info = readable(safe(C_FriendList.GetFriendInfoByIndex, index), "table")
        local name = info and readable(info.name, "string")
        if name and TC.WhisperNameKey(name) == peer then return true end
    end
    local club = readable(safe(C_Club and C_Club.GetGuildClubId), "number")
    local members = club and readable(safe(C_Club.GetClubMembers, club), "table")
    for _, member in ipairs(members or {}) do
        member = readable(member, "number")
        local info = member and readable(safe(C_Club.GetMemberInfo, club, member), "table")
        if info then
            local memberGUID, name = readable(info.guid, "string"), readable(info.name, "string")
            if guid and memberGUID and memberGUID ~= "" then
                if guid == memberGUID then return true end
            elseif name and TC.WhisperNameKey(name) == peer then return true end
        end
    end
    if not C_BattleNet then return end
    local accounts = readable(safe(BNGetNumFriends), "number") or 0
    for index = 1, accounts do
        local games = readable(safe(C_BattleNet.GetFriendNumGameAccounts, index), "number") or 0
        for game = 1, games do
            local info = readable(safe(C_BattleNet.GetFriendGameAccountInfo, index, game), "table")
            if info and readable(info.clientProgram, "string") == BNET_CLIENT_WOW then
                local name, realm = readable(info.characterName, "string"), readable(info.realmName, "string")
                local accountGUID = readable(info.playerGuid, "string")
                if guid and accountGUID and accountGUID ~= "" then
                    if guid == accountGUID then return true end
                elseif name and realm and realm ~= "" and TC.WhisperNameKey(name .. "-" .. realm) == peer then return true end
            end
        end
    end
end

local routeCategories = {
    group = { label = "Membre du groupe, de l’instance ou du raid", role = "group" },
    nearby = { label = "Personnage proche identifié", role = "azeroth" },
    guild = { label = "Membre de la guilde ou ami", role = "guild" },
    other = { label = "Autre personnage", role = "general" },
}
local defaultPriority = { "group", "nearby", "guild", "other" }

local function routeSettings()
    if type(TC.db) ~= "table" then
        return { priority = { "group", "nearby", "guild", "other" }, destinations = {},
            autoRerouteExisting = false, manual = {} }
    end
    if type(TC.db.whisperRouting) ~= "table" then TC.db.whisperRouting = {} end
    local settings = TC.db.whisperRouting
    if type(settings.priority) ~= "table" then
        settings.priority = {}
        for index, key in ipairs(defaultPriority) do settings.priority[index] = key end
    end
    local used, cleaned = {}, {}
    for _, key in ipairs(settings.priority) do
        if routeCategories[key] and not used[key] then used[key] = true; cleaned[#cleaned + 1] = key end
    end
    for _, key in ipairs(defaultPriority) do
        if not used[key] then cleaned[#cleaned + 1] = key end
    end
    settings.priority = cleaned
    if type(settings.destinations) ~= "table" then settings.destinations = {} end
    if type(settings.autoRerouteExisting) ~= "boolean" then settings.autoRerouteExisting = false end
    if type(settings.manual) ~= "table" then settings.manual = {} end
    return settings
end

TC.GetWhisperRoutingSettings = routeSettings
TC.WhisperRouteCategories = routeCategories

function TC.GetWhisperRouteDestination(category)
    local settings, definition = routeSettings(), routeCategories[category]
    if not definition then return "__recovery" end
    local preferred = settings.destinations[category]
    if preferred and TC.IsWhisperTab(preferred) then return preferred end
    local roleTab = TC.GetTabByRole(definition.role)
    if roleTab and TC.IsWhisperTab(roleTab.key) then return roleTab.key end
    local eligible = TC.GetWhisperTabs("WHISPER")
    return eligible[1] and eligible[1].key or "__recovery"
end

local function classify(peer, guid)
    peer = TC.WhisperNameKey(peer)
    local matches = { group = groupMember(peer, guid) == true }
    local function inspect(unit)
        if not unitIdentity(unit, peer, guid) then return false end
        matches.guild = matches.guild or readable(safe(UnitIsInMyGuild, unit), "boolean") == true
        return nearby(unit) == true
    end
    matches.nearby = inspect("target") or inspect("mouseover")
    if not matches.nearby then
        for unit in pairs(TC.whisperNameplates) do
            if inspect(unit) then matches.nearby = true; break end
        end
    end
    matches.guild = matches.guild or isContact(peer, guid) == true
    matches.other = true
    local settings = routeSettings()
    for _, category in ipairs(settings.priority) do
        if matches[category] then return category, TC.GetWhisperRouteDestination(category) end
    end
    return "other", TC.GetWhisperRouteDestination("other")
end

function TC.ChooseWhisperTab(peer, guid)
    local _, tab = classify(peer, guid)
    return tab
end

function TC.RerouteWhisper(item)
    if not item or not item.isWhisper or item.isBattleNet then return false end
    local settings = routeSettings()
    if not settings.autoRerouteExisting or item.manualWhisperRoute then return false end
    local category, destination = classify(item.target or item.title or "", item.guid)
    item.whisperRouteCategory = category
    if destination ~= "__recovery" and not TC.IsWhisperTab(destination, item) then destination = "__recovery" end
    if destination == "__recovery" then
        if item.view ~= TC.GetWhisperRecoveryView() then return TC.MoveWhisper(item, destination, false, false) end
        return false
    end
    if item.view and item.view.key ~= destination then return TC.MoveWhisper(item, destination, false, false) end
    return false
end

function TC.RerouteWhispers()
    local settings = routeSettings()
    if not settings.autoRerouteExisting or not TC.GetWhisperThreads then return end
    local moved = false
    for _, item in ipairs(TC.GetWhisperThreads()) do
        if TC.RerouteWhisper(item) then moved = true end
    end
    -- Zone and roster events are frequent. Rebuild only when routing actually
    -- moved a conversation; otherwise the menu and main window need no refresh.
    if moved and TC.RebuildTabNavigation then TC.RebuildTabNavigation() end
end

TC.whisperNameplates = {}
local plates = CreateFrame("Frame")
plates:RegisterEvent("NAME_PLATE_UNIT_ADDED")
plates:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
plates:SetScript("OnEvent", function(_, event, unit)
    unit = readable(unit, "string")
    if unit then
        TC.whisperNameplates[unit] = event == "NAME_PLATE_UNIT_ADDED" or nil
        TC.RerouteWhispers()
    end
end)

local routeEvents = CreateFrame("Frame")
for _, event in ipairs({ "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED",
    "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED_INDOORS", "GUILD_ROSTER_UPDATE", "FRIENDLIST_UPDATE" }) do
    pcall(routeEvents.RegisterEvent, routeEvents, event)
end
routeEvents:SetScript("OnEvent", function() TC.RerouteWhispers() end)
