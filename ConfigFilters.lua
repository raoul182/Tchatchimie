local TC = TchatchimieUI

local function readable(value, kind)
    if issecretvalue and issecretvalue(value) then return nil end
    if type(value) == kind then return value end
end

local function nativeLeaves(definitions, group, dialogue)
    local leaves = {}
    for _, entry in ipairs(definitions or {}) do
        local kind = entry.type
        if kind ~= "PET_BATTLE_COMBAT_LOG" and kind ~= "PET_BATTLE_INFO" then
            local label = entry.text or _G[kind]
            if type(label) == "function" then
                local ok, value = pcall(label)
                label = ok and value or nil
            end
            label = readable(label, "string")
            if label and label ~= "" then
                local leaf = {
                    key = "type:" .. kind, label = kind == "CHANNEL" and "Notifications de canal" or label,
                    chatType = kind, group = dialogue and group or "Informations", dialogue = dialogue,
                    events = ChatTypeGroup and ChatTypeGroup[kind],
                    color = ChatTypeInfo and ChatTypeInfo[kind],
                }
                local children = TC.GetEnrichedLeaves(leaf)
                if #children > 0 then
                    local branchLabel = leaf.label
                    leaf.label = kind == "SYSTEM" and "Autres messages système" or "Autres messages de butin"
                    table.insert(children, 1, leaf)
                    leaves[#leaves + 1] = { key = "family:" .. kind, label = branchLabel, children = children }
                else
                    leaves[#leaves + 1] = leaf
                end
            end
        end
    end
    return leaves
end

local knownChannels = {
    { "general", "Général", "General" }, { "commerce", "Commerce", "Trade" },
    { "local-defense", "Défense locale", "LocalDefense" }, { "local-trade", "Commerce local", "LocalTrade" },
    { "guild-recruit", "Recrutement de guilde", "GuildRecruitment" },
    { "lfg", "Recherche de groupe", "LookingForGroup" }, { "roleplay", "Hors Jeux de Rôle" },
}
local aliases = {}
local function aliasKey(value)
    return value:lower():gsub("é", "e"):gsub("É", "e"):gsub("ô", "o"):gsub("[%s%-]", "")
end
for _, known in ipairs(knownChannels) do
    aliases[aliasKey(known[2])] = known
    if known[3] then aliases[aliasKey(known[3])] = known end
end

local function knownChannel(name)
    return aliases[aliasKey(name)] or aliases[aliasKey(name:match("^(.-)%s+%-%s+") or name)]
end

function TC.ChannelFilterKey(name)
    local known = knownChannel(name)
    return "channel:" .. (known and known[1] or name:lower())
end

local function nativeChannels(...)
    local leaves, seen = {}, {}
    local function add(id, name, disabled, community)
        id, name = readable(id, "number"), readable(name, "string")
        if name and name ~= "" then
            local key = TC.ChannelFilterKey(name)
            if seen[key] then return end
            seen[key] = true
            local label = name
            if ChatFrameUtil and ChatFrameUtil.ResolveChannelName then
                local ok, resolved = pcall(ChatFrameUtil.ResolveChannelName, name)
                if ok then label = readable(resolved, "string") or name end
            end
            local known = knownChannel(name)
            label = known and known[2] or label
            leaves[#leaves + 1] = { key = key, label = label, channelName = name,
                channelID = id and id > 0 and id or nil, channelWritable = not disabled and not community,
                legacyKey = known and known[1], group = GLOBAL_CHANNELS or "Canaux",
                chatType = "CHANNEL", dialogue = true,
                color = ChatTypeInfo and (id and ChatTypeInfo["CHANNEL" .. id] or ChatTypeInfo.CHANNEL),
            }
        end
    end
    local nativeIds = {}
    for index = 1, select("#", ...), 3 do
        local id = readable(select(index, ...), "number")
        if id and id > 0 then
            local disabled, community = readable(select(index + 2, ...), "boolean"), nil
            if GetChannelName then
                local ok, _, _, _, isCommunity = pcall(GetChannelName, id)
                if ok then community = readable(isCommunity, "boolean") end
            end
            add(id, select(index + 1, ...), disabled, community)
            nativeIds[id] = true
        end
    end
    local max = Constants and Constants.ChatFrameConstants and Constants.ChatFrameConstants.MaxChatChannels
    if GetChannelName and max then
        for index = 1, max do
            local ok, id, name, _, community = pcall(GetChannelName, index)
            id = readable(id, "number")
            if ok and id and id > 0 and not nativeIds[id] then add(id, name, false, readable(community, "boolean")) end
        end
    end
    for _, known in ipairs(knownChannels) do add(nil, known[2], true) end
    local config = TC.db and TC.db.configuration
    local saved = type(config) == "table" and config.channelNames
    if type(saved) == "table" then
        for _, name in pairs(saved) do add(nil, name, true) end
    end
    return leaves
end

function TC.GetFilterTree()
    local ok, channels = pcall(function() return nativeChannels(GetChannelList()) end)
    return {
        { key = "discussion", label = CHAT or "Discussion", children = nativeLeaves(CHAT_CONFIG_CHAT_LEFT, CHAT or "Discussion", true) },
        { key = "channels", label = GLOBAL_CHANNELS or "Canaux", children = ok and channels or {} },
        { key = "other", label = OTHER or "Autre", children = {
            { key = "combat", label = COMBAT or "Combat", children = nativeLeaves(CHAT_CONFIG_OTHER_COMBAT, COMBAT or "Combat") },
            { key = "pvp", label = PVP or "JcJ", children = nativeLeaves(CHAT_CONFIG_OTHER_PVP, PVP or "JcJ") },
            { key = "system", label = OTHER or "Autre", children = nativeLeaves(CHAT_CONFIG_OTHER_SYSTEM, OTHER or "Autre") },
            { key = "creatures", label = CREATURE_MESSAGES or "Messages des créatures",
                children = nativeLeaves(CHAT_CONFIG_CHAT_CREATURE_LEFT, CREATURE_MESSAGES or "Messages des créatures", true) },
        } },
    }
end

function TC.GetFilterDraft(tabKey)
    if type(TC.db.configuration) ~= "table" then TC.db.configuration = {} end
    local config = TC.db.configuration
    config.version = config.version or 1
    if type(config.tabs) ~= "table" then config.tabs = {} end
    if type(config.tabs[tabKey]) ~= "table" then config.tabs[tabKey] = {} end
    local tab = config.tabs[tabKey]
    if type(tab.filters) ~= "table" then tab.filters = {} end
    return tab.filters
end

local function count(node, filters)
    if not node.children then return filters[node.key] == true and 1 or 0, 1 end
    local selected, total = 0, 0
    for _, child in ipairs(node.children) do
        local childSelected, childTotal = count(child, filters)
        selected, total = selected + childSelected, total + childTotal
    end
    return selected, total
end

function TC.GetFilterState(node, filters)
    local selected, total = count(node, filters)
    if selected == 0 then return "none", total end
    return selected == total and "all" or "partial", total
end

local function set(node, filters, selected)
    if not node.children then
        filters[node.key] = selected
        return
    end
    for _, child in ipairs(node.children) do set(child, filters, selected) end
end

function TC.ToggleFilter(node, filters)
    set(node, filters, TC.GetFilterState(node, filters) ~= "all")
end
