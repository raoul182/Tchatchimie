local TC = TchatchimieUI

function TC.RestoreSessionHistory(reloading)
    local saved = TchatchimieSessionHistory
    TchatchimieSessionHistory = nil
    if reloading ~= true or type(saved) ~= "table" or (saved.version ~= 2 and saved.version ~= 3 and saved.version ~= 4)
        or type(saved.views) ~= "table" or type(saved.whispers) ~= "table" then return end

    local startup, restored, startupWhispers = {}, {}, {}
    local last = tonumber(saved.sequence) or 0
    local recovery = TC.GetWhisperRecoveryView()
    local startupRecovery = recovery.messages
    recovery.messages = {}
    for key, view in pairs(TC.views) do
        startup[key], view.messages = view.messages, {}
        for _, item in ipairs(view.threads) do
            if item.isWhisper then startupWhispers[item.key] = item end
        end
    end
    for _, entry in ipairs(saved.whispers) do
        if type(entry.target) == "string" and type(entry.key) == "string" then
            local restoredTab = entry.tab
            if restoredTab ~= "__recovery" and (not TC.views[restoredTab]
                or not TC.IsWhisperTab(restoredTab, { isBattleNet = entry.isBattleNet })) then
                restoredTab = "__recovery"
            end
            local contact = entry.isBattleNet and {
                identity = entry.battleNetIdentity, identityKind = entry.battleNetIdentityKind,
                accountGUID = entry.battleNetGUID, battleTag = entry.battleTag,
                accountID = entry.accountID, sessionNonce = entry.accountIDSessionNonce,
                displayName = entry.displayName or entry.target, sender = entry.target,
            } or nil
            if entry.isBattleNet and (not contact.identity or contact.identity == "")
                and TC.ResolveBattleNetContact then
                contact = TC.ResolveBattleNetContact(entry.target, entry.guid, entry.accountID, nil)
            end
            local item = TC.GetWhisperThread(entry.target, entry.guid, restoredTab, entry.key,
                entry.isBattleNet, contact)
            if restoredTab ~= "__recovery" then TC.MoveWhisper(item, restoredTab) end
            restored[entry.key] = item
        end
    end
    for key, counts in pairs(saved.unread or {}) do
        local view = key == "__recovery" and recovery or TC.views[key]
        if view then
            for threadKey, count in pairs(counts) do
                local item = restored[threadKey] or view.byKey[threadKey]
                if item and type(count) == "number" and count > 0 then
                    item.unread = (item.unread or 0) + count
                end
            end
        end
    end
    local function append(key, message, offset, threads)
        message.sequence = message.sequence + offset
        local item = message.threadKey and threads[message.threadKey]
        local view = item and item.view or (key == "__recovery" and recovery or TC.views[key])
        if not view then return end
        if item and item.isWhisper then
            message.threadKey, message.conversation = item.key, item.key
        end
        if message.direct and view.byKey["addon-notices"] then message.threadKey = "addon-notices" end
        view.messages[#view.messages + 1] = message
    end
    for key, view in pairs(TC.views) do
        for _, message in ipairs(saved.views[key] or {}) do append(key, message, 0, restored) end
        for _, message in ipairs(startup[key]) do append(key, message, last, startupWhispers) end
    end
    for _, message in ipairs(saved.recovery or {}) do append("__recovery", message, 0, restored) end
    for _, message in ipairs(startupRecovery) do append("__recovery", message, last, startupWhispers) end
    for _, view in pairs(TC.views) do
        table.sort(view.messages, function(a, b) return a.sequence < b.sequence end)
    end
    table.sort(recovery.messages, function(a, b) return a.sequence < b.sequence end)
    TC.messageSequence = TC.messageSequence + last
end

function TC.SaveSessionHistory()
    local recovery = TC.GetWhisperRecoveryView()
    local snapshot = { version = 4, sequence = TC.messageSequence, views = {}, recovery = recovery.messages,
        whispers = {}, unread = {} }
    for key, view in pairs(TC.views) do
        snapshot.views[key] = view.messages
        snapshot.unread[key] = {}
        for _, item in ipairs(view.threads) do
            snapshot.unread[key][item.key] = item.unread
            if item.isWhisper then
                snapshot.whispers[#snapshot.whispers + 1] = {
                    key = item.key, target = item.target, guid = item.guid, tab = key, isBattleNet = item.isBattleNet,
                    displayName = item.title, battleNetIdentity = item.battleNetIdentity,
                    battleNetIdentityKind = item.battleNetIdentityKind, battleNetGUID = item.battleNetGUID,
                    battleTag = item.battleTag, accountID = item.accountID,
                    accountIDSessionNonce = item.accountIDSessionNonce,
                }
            end
        end
    end
    snapshot.unread.__recovery = {}
    for _, item in ipairs(recovery.threads) do snapshot.unread.__recovery[item.key] = item.unread end
    for _, item in ipairs(recovery.threads) do
        snapshot.whispers[#snapshot.whispers + 1] = {
            key = item.key, target = item.target, guid = item.guid, tab = "__recovery", isBattleNet = item.isBattleNet,
            displayName = item.title, battleNetIdentity = item.battleNetIdentity,
            battleNetIdentityKind = item.battleNetIdentityKind, battleNetGUID = item.battleNetGUID,
            battleTag = item.battleTag, accountID = item.accountID,
            accountIDSessionNonce = item.accountIDSessionNonce,
        }
    end
    TchatchimieSessionHistory = snapshot
end
