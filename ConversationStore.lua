local TC = TchatchimieUI
local byName, byGUID, byBattleNet = {}, {}, {}
TC.messageSequence = 0

local function settingKey(view, item)
    if item.isWhisper then return "guild" end -- Keeps phase 4.1 preferences independent of the current tab.
    return view.key
end

function TC.GetThreadSettings(view, item)
    local settings = TC.db and TC.db.threadSettings
    local tab = type(settings) == "table" and settings[settingKey(view, item)]
    return type(tab) == "table" and (tab[item.key] or (item.legacyKey and tab[item.legacyKey])) or nil
end

function TC.IsIndependent(view, item)
    if not item then return false end
    local settings = TC.GetThreadSettings(view, item)
    if type(settings) == "table" and type(settings.independent) == "boolean" then
        return settings.independent
    end
    return item.isWhisper == true
end

function TC.CountsUnreadInTab(view, item)
    local settings = TC.GetThreadSettings(view, item)
    return type(settings) ~= "table" or settings.countUnread ~= false
end

function TC.GetTabUnread(view)
    local total = 0
    for _, item in ipairs(view.threads) do
        if item.unread and TC.IsThreadEnabled(view, item) and TC.CountsUnreadInTab(view, item) then total = total + item.unread end
    end
    return total
end

function TC.RankTabs(activeKey)
    local saved = TC.db and type(TC.db.tabRankOrder) == "table" and TC.db.tabRankOrder or {}
    local rank, seen = {}, {}
    for _, key in ipairs(saved) do
        if not seen[key] and TC.GetTab(key) then seen[key] = true; rank[#rank + 1] = key end
    end
    for _, tab in ipairs(TC.tabs) do
        if not seen[tab.key] then seen[tab.key] = true; rank[#rank + 1] = tab.key end
    end
    local active, remaining, positions, totals = nil, {}, {}, {}
    for index, key in ipairs(rank) do positions[key] = index end
    for _, tab in ipairs(TC.tabs) do
        if tab.key == activeKey then
            active = tab
        else
            remaining[#remaining + 1] = tab
            totals[tab.key] = TC.GetTabUnread(TC.views[tab.key])
        end
    end
    table.sort(remaining, function(a, b)
        if totals[a.key] == totals[b.key] then return positions[a.key] < positions[b.key] end
        return totals[a.key] > totals[b.key]
    end)
    rank = {}
    if active then rank[#rank + 1] = active.key end
    for _, tab in ipairs(remaining) do rank[#rank + 1] = tab.key end
    if TC.db then TC.db.tabRankOrder = rank end
    return remaining
end

function TC.IsReadingView(view)
    return TC.activeView == view and TC.frame and TC.frame:IsVisible()
        and (not TC.messageScroll or not TC.messageScroll.IsAtLatest or TC.messageScroll:IsAtLatest())
end

function TC.MarkCurrentConversationRead()
    local view = TC.activeView
    if not view or not TC.IsReadingView(view) then return end
    local active = view.byKey[TC.activeThread]
    for _, item in ipairs(view.threads) do
        if TC.IsThreadEnabled(view, item) and (item == active or (not active and not TC.IsIndependent(view, item))) then
            item.unread = nil
        end
    end
    if TC.RefreshUnread then TC.RefreshUnread(view) end
    if TC.OnDetachedUnreadChanged then TC.OnDetachedUnreadChanged(view) end
end

function TC.MarkThreadRead(view, item)
    if not view or not item or view.byKey[item.key] ~= item or not TC.IsThreadEnabled(view, item) then return false end
    item.unread = nil
    if TC.RefreshUnread then TC.RefreshUnread(view) end
    if TC.OnDetachedUnreadChanged then TC.OnDetachedUnreadChanged(view, item) end
    return true
end

function TC.SetThreadSetting(view, item, field, enabled)
    local db = TC.db
    if not db then return end
    if type(db.threadSettings) ~= "table" then db.threadSettings = {} end
    local settings = db.threadSettings
    local key = settingKey(view, item)
    if type(settings[key]) ~= "table" then settings[key] = {} end
    local tab = settings[key]
    if type(tab[item.key]) ~= "table" then
        local inherited = TC.GetThreadSettings(view, item)
        tab[item.key] = {}
        if type(inherited) == "table" then
            for name, value in pairs(inherited) do tab[item.key][name] = value end
        end
    end
    tab[item.key][field] = enabled
    if field == "countUnread" and TC.RefreshUnread then TC.RefreshUnread(view) end
end

function TC.IsWhisperTab(key, item)
    local view = TC.views[key]
    if not view or view.role == "journal" then return false end
    if not TC.filterRoutingActive then return true end
    local filter = item and item.isBattleNet and "type:BN_WHISPER" or "type:WHISPER"
    return view.filters and view.filters[filter] == true
end

function TC.GetWhisperRecoveryView()
    if not TC.recoveryView then
        TC.recoveryView = { key = "__recovery", role = "recovery", threads = {}, byKey = {}, messages = {} }
    end
    return TC.recoveryView
end

local function attach(view, item)
    item.view = view
    view.byKey[item.key] = item
    view.threads[#view.threads + 1] = item
end

function TC.GetWhisperThread(peer, guid, restoredTab, restoredKey, battleNet, contact)
    local name = not battleNet and TC.WhisperNameKey(peer)
    local legacyName = not battleNet and TC.LegacyWhisperNameKey and TC.LegacyWhisperNameKey(peer)
    local identity = battleNet and type(contact) == "table" and contact.identity
    if battleNet and type(identity) ~= "string" then
        local session = type(contact) == "table" and contact.sessionNonce or TC.battleNetSessionNonce or "unknown"
        identity = "session:" .. tostring(session) .. ":unresolved:" .. tostring(peer)
    end
    local item
    if battleNet then item = byBattleNet[identity]
    else item = (guid and byGUID[guid]) or (name and byName[name]) or (legacyName and byName[legacyName]) end
    if item then
        if battleNet then
            if contact.accountID then item.accountID, item.accountIDSessionNonce = contact.accountID, contact.sessionNonce end
            item.battleNetGUID = contact.accountGUID or item.battleNetGUID
            item.battleTag = contact.battleTag or item.battleTag
            item.battleNetIdentity = identity
            item.title = contact.displayName or item.title
            item.target = contact.sender or item.target
        else
            if guid then byGUID[guid], item.guid = item, guid end
            byName[name] = item
            if peer:find("-", 1, true) then item.target, item.title = peer, peer end
        end
        return item
    end
    local key = restoredKey or (battleNet and ("bnet:" .. identity) or ("whisper:" .. name))
    local overrides = TC.db and TC.db.whisperTabs
    local overrideKey = battleNet and identity or name
    local tab = type(overrides) == "table" and ((guid and overrides[guid]) or overrides[overrideKey]
        or (legacyName and overrides[legacyName]))
    if restoredTab == "__recovery" then
        tab = "__recovery"
    elseif restoredTab and TC.IsWhisperTab(restoredTab, { isBattleNet = battleNet }) then
        tab = restoredTab
    elseif not TC.IsWhisperTab(tab, { isBattleNet = battleNet }) then
        tab = battleNet and (TC.BattleNetWhisperTab and TC.BattleNetWhisperTab()) or TC.ChooseWhisperTab(name, guid)
    end
    if not tab or (tab ~= "__recovery" and not TC.IsWhisperTab(tab, { isBattleNet = battleNet })) then tab = "__recovery" end
    item = {
        key = key, title = battleNet and (contact.displayName or peer) or peer,
        target = battleNet and (contact.sender or peer) or peer, group = "Chuchotements",
        isWhisper = true, guid = not battleNet and guid or nil,
        isBattleNet = battleNet, battleNetIdentity = identity,
        battleNetIdentityKind = battleNet and contact.identityKind or nil,
        battleNetGUID = battleNet and contact.accountGUID or nil,
        battleTag = battleNet and contact.battleTag or nil,
        accountID = battleNet and contact.accountID or nil,
        accountIDSessionNonce = battleNet and contact.sessionNonce or nil,
        legacyKey = not battleNet and ("whisper:" .. peer:lower()) or nil,
        icon = battleNet and "Interface\\AddOns\\Tchatchimie\\Textures\\IconInfo.tga"
            or "Interface\\AddOns\\Tchatchimie\\Textures\\IconWhisper.tga",
    }
    local routeSettings = TC.db and type(TC.db.whisperRouting) == "table" and TC.db.whisperRouting
    local manualRoutes = routeSettings and type(routeSettings.manual) == "table" and routeSettings.manual
    local legacyManual = overrides and ((guid and overrides[guid]) or overrides[overrideKey]
        or (legacyName and overrides[legacyName])) ~= nil
    item.manualWhisperRoute = (manualRoutes and manualRoutes[key] == true) or legacyManual or false
    if not battleNet and name == TC.WhisperNameKey(peer:match("^([^-]+)") or peer) then
        item.legacyKey = "whisper:" .. (peer:match("^([^-]+)") or peer):lower()
    end
    if battleNet then byBattleNet[identity] = item
    else
        byName[name] = item
        if legacyName and legacyName ~= name then byName[legacyName] = item end
        if guid then byGUID[guid] = item end
    end
    attach(TC.views[tab] or TC.GetWhisperRecoveryView(), item)
    return item
end

function TC.GetBattleNetThreads()
    local result = {}
    for _, item in pairs(byBattleNet) do
        if item and item.isBattleNet then result[#result + 1] = item end
    end
    table.sort(result, function(a, b) return a.key < b.key end)
    return result
end

function TC.GetWhisperThreads()
    local result, seen = {}, {}
    for _, item in pairs(byName) do
        if item and item.isWhisper and not item.isBattleNet and not seen[item] then
            seen[item] = true
            result[#result + 1] = item
        end
    end
    table.sort(result, function(a, b) return a.key < b.key end)
    return result
end

local function detachWhisper(item, destination)
    local source = item.view
    source.byKey[item.key] = nil
    for index, thread in ipairs(source.threads) do
        if thread == item then table.remove(source.threads, index); break end
    end
    local kept = 0
    for _, message in ipairs(source.messages) do
        if message.threadKey ~= item.key then
            kept = kept + 1
            source.messages[kept] = message
        elseif destination then
            destination.messages[#destination.messages + 1] = message
        end
    end
    for index = #source.messages, kept + 1, -1 do source.messages[index] = nil end
end

function TC.MoveWhisper(item, tab, remember, manual)
    if not item.isWhisper or not item.view or
        (tab ~= "__recovery" and not TC.IsWhisperTab(tab, item)) then return end
    if remember and TC.db then
        if type(TC.db.whisperTabs) ~= "table" then TC.db.whisperTabs = {} end
        if item.isBattleNet then
            TC.db.whisperTabs[item.battleNetIdentity or item.key] = tab
            TC.db.whisperTabs[item.key] = tab
        else
            for name, thread in pairs(byName) do
                if thread == item then TC.db.whisperTabs[name] = tab end
            end
            if item.guid then TC.db.whisperTabs[item.guid] = tab end
        end
    end
    if TC.db then
        if type(TC.db.whisperRouting) ~= "table" then TC.db.whisperRouting = {} end
        local routing = TC.db.whisperRouting
        if type(routing.manual) ~= "table" then routing.manual = {} end
        if manual == false then
            item.manualWhisperRoute = false
            routing.manual[item.key] = nil
            if type(TC.db.whisperTabs) == "table" then
                if item.isBattleNet then
                    TC.db.whisperTabs[item.battleNetIdentity or item.key] = nil
                    TC.db.whisperTabs[item.key] = nil
                else
                    for name, thread in pairs(byName) do
                        if thread == item then TC.db.whisperTabs[name] = nil end
                    end
                    for guid, thread in pairs(byGUID) do
                        if thread == item then TC.db.whisperTabs[guid] = nil end
                    end
                end
            end
        elseif manual == true or remember then
            item.manualWhisperRoute = true
            routing.manual[item.key] = true
        end
    end
    local source, destination = item.view, TC.views[tab] or (tab == "__recovery" and TC.GetWhisperRecoveryView())
    if not destination then return end
    if source == destination then return end
    if TC.MoveThreadIcon then TC.MoveThreadIcon(item, source, destination) end
    if source.readPositions then
        destination.readPositions = destination.readPositions or {}
        destination.readPositions[item.key] = source.readPositions[item.key]
        source.readPositions[item.key] = nil
    end
    detachWhisper(item, destination)
    table.sort(destination.messages, function(a, b) return a.sequence < b.sequence end)
    attach(destination, item)
    if TC.OnDetachedConversationMoved then TC.OnDetachedConversationMoved(item, source, destination) end
    return true
end

function TC.DeleteWhisper(item)
    local view = item and item.view
    if not view or not item.isWhisper or view.byKey[item.key] ~= item then return false end
    local db = TC.db
    if TC.RemoveThreadIcons then TC.RemoveThreadIcons(item) end
    local overrides = db and type(db.whisperTabs) == "table" and db.whisperTabs
    local settings = db and type(db.threadSettings) == "table" and db.threadSettings.guild
    if TC.CloseDetachedForThread then TC.CloseDetachedForThread(item, true) end
    if type(settings) == "table" then
        settings[item.key] = nil
        if item.legacyKey then settings[item.legacyKey] = nil end
    end
    for name, thread in pairs(byName) do
        if thread == item then
            byName[name] = nil
            if overrides then overrides[name] = nil end
            if type(settings) == "table" then settings["whisper:" .. name] = nil end
        end
    end
    for guid, thread in pairs(byGUID) do
        if thread == item then
            byGUID[guid] = nil
            if overrides then overrides[guid] = nil end
        end
    end
    if item.isBattleNet then
        byBattleNet[item.battleNetIdentity] = nil
        if overrides then
            overrides[item.battleNetIdentity] = nil
            overrides[item.key] = nil
        end
    end
    local routeSettings = db and type(db.whisperRouting) == "table" and db.whisperRouting
    if routeSettings and type(routeSettings.manual) == "table" then routeSettings.manual[item.key] = nil end
    detachWhisper(item)
    if view.readPositions then view.readPositions[item.key] = nil end
    item.view, item.unread = nil, nil
    if TC.OnWhisperDeleted then TC.OnWhisperDeleted(view, item) end
    return true
end

function TC.StoreMessage(view, threadKey, message)
    TC.messageSequence = TC.messageSequence + 1
    message.sequence = TC.messageSequence
    message.threadKey = threadKey
    view.messages[#view.messages + 1] = message
    local item = view.byKey[threadKey]
    if item and not message.own and not (not TC.messageScroll and TC.IsReadingView(view)
        and TC.IncludesMessage(view, view.byKey[TC.activeThread], message)) then
        item.unread = (item.unread or 0) + 1
        if TC.RefreshUnread then TC.RefreshUnread(view) end
        if TC.OnDetachedUnreadChanged then TC.OnDetachedUnreadChanged(view, item) end
    end
    if TC.OnChatMessage then TC.OnChatMessage(view) end
    if TC.OnDetachedConversationUpdated then TC.OnDetachedConversationUpdated(view, view.byKey[threadKey], message) end
end

function TC.IncludesMessage(view, thread, message)
    local item = view.byKey[message.threadKey]
    if not TC.IsThreadEnabled(view, item) then return false end
    if TC.filterRoutingActive and not item and message.threadKey
        and (message.threadKey:match("^type:") or message.threadKey:match("^channel:"))
        and not view.filters[message.threadKey] then return false end
    if thread then return message.threadKey == thread.key end
    return not TC.IsIndependent(view, item)
end
