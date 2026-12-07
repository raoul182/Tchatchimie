local TC = TchatchimieUI

local legacy = {
    SAY = "say", YELL = "yell", EMOTE = "emote", PARTY = "party", RAID = "raid",
    INSTANCE_CHAT = "instance", GUILD = "guild-chat", OFFICER = "officer",
    SYSTEM = "journal-info", COMBAT_XP_GAIN = "journal-xp", LOOT = "journal-loot",
    COMBAT_FACTION_CHANGE = "journal-rep",
}
local defaults = {
    azeroth = "SAY YELL EMOTE", group = "PARTY PARTY_LEADER RAID RAID_LEADER RAID_WARNING INSTANCE_CHAT INSTANCE_CHAT_LEADER",
    guild = "GUILD OFFICER", journal = "SYSTEM COMBAT_XP_GAIN COMBAT_FACTION_CHANGE LOOT MONEY CURRENCY SKILL TRADESKILLS COMBAT_HONOR_GAIN OPENING PET_INFO TARGETICONS CHANNEL",
}
local catalog, events, channelIDs = {}, {}, {}
TC.filterRoutingActive = false

function TC.IsThreadEnabled(view, item)
    if not item or view and view.role == "recovery" or not TC.filterRoutingActive then return true end
    local key = item.isWhisper and (item.isBattleNet and "type:BN_WHISPER" or "type:WHISPER") or item.filterKey
    return not key or type(view.filters) == "table" and view.filters[key] == true
end

local function ensureItem(view, leaf)
    if leaf.chatType == "WHISPER" or leaf.chatType == "BN_WHISPER" then return end
    local key = not leaf.parentFilter and (leaf.legacyKey or legacy[leaf.chatType])
    if leaf.channelName then key = leaf.legacyKey end
    key = key or leaf.key
    local item = view.byKey[key]
    if not item then
        local fallback = view.role == "journal" and
            ((leaf.chatType == "MONEY" or leaf.chatType == "CURRENCY") and "journal-loot" or "journal-info")
        item = { key = key, legacyKey = fallback, icon = "Interface\\AddOns\\Tchatchimie\\Textures\\IconInfo.tga" }
        view.byKey[key] = item
        view.threads[#view.threads + 1] = item
    end
    item.title, item.group, item.filterKey = leaf.label, leaf.group, leaf.key
    item.filter = leaf
end

local function register(node)
    if node.children then
        for _, child in ipairs(node.children) do register(child) end
        return
    end
    catalog[node.key] = node
    if node.channelID then channelIDs[node.channelID] = node end
    for _, event in ipairs(node.events or {}) do
        events[event] = events[event] or {}
        table.insert(events[event], node)
    end
    for _, view in pairs(TC.views) do
        if node.parentFilter and view.filters[node.key] == nil then
            view.filters[node.key] = view.filters[node.parentFilter] == true
                or (node.parentFilter == "type:LOOT" and view.filters["type:TRADESKILLS"] == true)
        end
        if view.filters[node.key] ~= nil or (node.legacyKey and view.byKey[node.legacyKey])
            or (not node.channelName and legacy[node.chatType] and view.byKey[legacy[node.chatType]]) then
            ensureItem(view, node)
        end
    end
end

local function migrate(tree)
    for tabKey, view in pairs(TC.views) do
        local filters = TC.GetFilterDraft(tabKey)
        local updates = {}
        for key, value in pairs(filters) do
            local name = key:match("^channel:(.+)$")
            if name then updates[TC.ChannelFilterKey(name)] = value end
        end
        for key, value in pairs(updates) do
            if filters[key] == nil then filters[key] = value end
        end
        for kind in (defaults[tabKey] or ""):gmatch("%S+") do
            local key = "type:" .. kind
            if filters[key] == nil then filters[key] = true end
        end
        if filters["type:WHISPER"] == nil then
            filters["type:WHISPER"] = view.role ~= nil and view.role ~= "journal" or false
        end
        if filters["type:BN_WHISPER"] == nil then
            filters["type:BN_WHISPER"] = view.role ~= nil and view.role ~= "journal" or false
        end
        if view.role == "general" then
            for _, leaf in ipairs(tree[2].children) do
                if filters[leaf.key] == nil then filters[leaf.key] = true end
            end
        end
    end
    TC.db.configuration.version = 2
end

function TC.RefreshFilterRouting(changedView)
    if not TC.db then return end
    local config = TC.db.configuration
    local tree = TC.GetFilterTree()
    if type(config) ~= "table" or config.version ~= 2 then migrate(tree) end
    config = TC.db.configuration
    if type(config.channelNames) ~= "table" then config.channelNames = {} end
    for _, leaf in ipairs(tree[2].children) do
        if leaf.channelID and not leaf.legacyKey then config.channelNames[leaf.key] = leaf.channelName end
    end
    catalog, events, channelIDs = {}, {}, {}
    for key, view in pairs(TC.views) do
        view.filters = TC.GetFilterDraft(key)
        if view.filters["type:WHISPER"] == nil then
            view.filters["type:WHISPER"] = view.role ~= nil and view.role ~= "journal" or false
        end
        if view.filters["type:BN_WHISPER"] == nil then
            view.filters["type:BN_WHISPER"] = view.role ~= nil and view.role ~= "journal" or false
        end
    end
    local generalTab = TC.GetTabByRole("general")
    local general = generalTab and TC.views[generalTab.key]
    if not general then
        local fallback = TC.GetWritableFallbackTab()
        general = fallback and TC.views[fallback.key]
    end
    if general and not general.byKey["addon-notices"] then
        local item = { key = "addon-notices", title = "Notifications des addons", group = "Informations",
            icon = "Interface\\AddOns\\Tchatchimie\\Textures\\IconInfo.tga" }
        general.byKey[item.key] = item
        general.threads[#general.threads + 1] = item
    end
    for _, node in ipairs(tree) do register(node) end
    TC.IndexEnrichedFilters(tree)
    for _, view in pairs(TC.views) do
        local positions, groups, count = {}, {}, 0
        for index, item in ipairs(view.threads) do
            positions[item] = index
            if not groups[item.group] then count = count + 1; groups[item.group] = count end
        end
        groups["Chuchotements"] = count + 1
        table.sort(view.threads, function(a, b)
            if a.group == b.group then return positions[a] < positions[b] end
            return groups[a.group] < groups[b.group]
        end)
    end
    TC.filterRoutingActive = true
    if TC.RegisterFilterEvents then TC.RegisterFilterEvents(events) end
    if TC.OnFiltersChanged then TC.OnFiltersChanged(changedView) end
end

function TC.FilterTargets(event, channelIndex, channelName, body)
    if not TC.filterRoutingActive then return nil end
    local choices = events[event]
    if event == "CHAT_MSG_CHANNEL" then
        local channel = channelIDs[channelIndex] or (channelName and catalog[TC.ChannelFilterKey(channelName)])
        if not channel and channelName then
            TC.RefreshFilterRouting()
            channel = channelIDs[channelIndex] or catalog[TC.ChannelFilterKey(channelName)]
        end
        choices = channel and { channel } or {}
    end
    if not choices then return nil end
    local detail = TC.ClassifyEnrichedMessage(event, body)
    local targets = {}
    for _, tab in ipairs(TC.tabs) do
        local view = TC.views[tab.key]
        for _, leaf in ipairs(choices) do
            if view.filters[leaf.key] and ((detail and leaf.key == detail) or (not detail and not leaf.parentFilter)) then
                ensureItem(view, leaf)
                local key = (leaf.channelName and leaf.legacyKey)
                    or (not leaf.channelName and not leaf.parentFilter and legacy[leaf.chatType]) or leaf.key
                targets[#targets + 1] = { view = view, key = key, leaf = leaf }
                break
            end
        end
    end
    return targets
end

function TC.GetBattleNetRoutingSettings()
    if not TC.db then return {} end
    if type(TC.db.battleNetRouting) ~= "table" then TC.db.battleNetRouting = {} end
    local settings = TC.db.battleNetRouting
    if type(settings.destination) ~= "string" then
        local guild = TC.GetTabByRole("guild")
        settings.destination = guild and guild.key or nil
    end
    return settings
end

function TC.BattleNetWhisperTab(item)
    if item and item.manualWhisperRoute and item.view and TC.IsWhisperTab(item.view.key, item) then
        return item.view.key
    end
    local settings = TC.GetBattleNetRoutingSettings()
    local destination = settings.destination
    if destination and TC.IsWhisperTab(destination, { isBattleNet = true }) then return destination end
    local guild = TC.GetTabByRole("guild")
    if guild and TC.IsWhisperTab(guild.key, { isBattleNet = true }) then return guild.key end
    for _, tab in ipairs(TC.GetWhisperTabs("BN_WHISPER")) do
        if TC.IsWhisperTab(tab.key, { isBattleNet = true }) then return tab.key end
    end
    return "__recovery"
end

local listener = CreateFrame("Frame")
listener:RegisterEvent("CHANNEL_UI_UPDATE")
listener:SetScript("OnEvent", function()
    if TC.filterRoutingActive then TC.RefreshFilterRouting() end
end)
