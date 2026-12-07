local TC = TchatchimieUI

local function safe(value, expected)
    if type(issecretvalue) == "function" then
        local ok, secret = pcall(issecretvalue, value)
        if not ok or secret then return nil end
    end
    if type(value) == expected then return value end
end

local function field(object, key, expected)
    if safe(object, "table") == nil then return nil end
    local ok, value = pcall(function() return object[key] end)
    if not ok then return nil end
    return safe(value, expected)
end

local function newNonce()
    local stamp = type(GetServerTime) == "function" and GetServerTime() or time()
    local sequence = tonumber(TC.db.battleNetSessionSequence) or 0
    sequence = sequence + 1
    TC.db.battleNetSessionSequence = sequence
    return tostring(stamp) .. "-" .. tostring(sequence)
end

function TC.BeginBattleNetSession(reloading)
    if type(TC.db) ~= "table" then return nil end
    local previous = safe(TC.db.battleNetSessionNonce, "string")
    if reloading == true and previous then
        TC.battleNetSessionNonce = previous
    else
        TC.battleNetSessionNonce = newNonce()
        TC.db.battleNetSessionNonce = TC.battleNetSessionNonce
    end
    return TC.battleNetSessionNonce
end

local function friendCount()
    if type(BNGetNumFriends) ~= "function" then return 0 end
    local ok, count = pcall(BNGetNumFriends)
    return ok and safe(count, "number") or 0
end

local function friendInfo(index)
    local api = C_BattleNet and C_BattleNet.GetFriendAccountInfo
    if type(api) ~= "function" then return nil end
    local ok, info = pcall(api, index)
    if ok then return safe(info, "table") end
end

local function accountInfo(accountID)
    if not accountID or not C_BattleNet then return nil end
    local api = C_BattleNet.GetAccountInfoByID
    if type(api) ~= "function" then return nil end
    local ok, info = pcall(api, accountID)
    if ok then return safe(info, "table") end
end

local function findFriendByTag(tag)
    if not tag then return nil end
    local wanted = tag:lower()
    for index = 1, friendCount() do
        local info = friendInfo(index)
        local friendTag = field(info, "battleTag", "string")
        if friendTag and friendTag:lower() == wanted then
            return safe(field(info, "bnetAccountID", "number"), "number"), info
        end
    end
end

local function usableAccountGUID(guid)
    guid = safe(guid, "string")
    local api = C_AccountInfo and C_AccountInfo.IsGUIDBattleNetAccountType
    if not guid or type(api) ~= "function" then return nil end
    local ok, result = pcall(api, guid)
    if ok and safe(result, "boolean") == true then return guid end
end

local function idFromGUID(guid)
    local api = C_AccountInfo and C_AccountInfo.GetIDFromBattleNetAccountGUID
    if not guid or type(api) ~= "function" then return nil end
    local ok, id = pcall(api, guid)
    if ok then
        id = safe(id, "number")
        if id and id > 0 then return id end
    end
end

function TC.ResolveBattleNetContact(sender, guid, accountID, lineID)
    local safeSender = safe(sender, "string")
    if safeSender then safeSender = safeSender:gsub("^%s+", ""):gsub("%s+$", "") end
    local stableGUID = usableAccountGUID(guid)
    local id = safe(accountID, "number")
    if id and id <= 0 then id = nil end
    if not id then id = idFromGUID(stableGUID) end

    local info = accountInfo(id)
    local battleTag = field(info, "battleTag", "string")
    local accountName = field(info, "accountName", "string")
    if not id then
        local candidateTag = battleTag or (safeSender and safeSender:match("^.+#%d+$"))
        if candidateTag then
            local matchedID, matchedInfo = findFriendByTag(candidateTag)
            if matchedID then
                id, info = matchedID, matchedInfo
                battleTag = field(info, "battleTag", "string") or battleTag
                accountName = field(info, "accountName", "string") or accountName
            end
        end
    end

    local session = TC.battleNetSessionNonce or (TC.BeginBattleNetSession and TC.BeginBattleNetSession(true))
    local identity, identityKind
    if stableGUID then
        identity, identityKind = "guid:" .. stableGUID, "account-guid"
    elseif battleTag and battleTag ~= "" then
        identity, identityKind = "tag:" .. battleTag:lower(), "battle-tag"
    elseif id then
        -- The client documents bnetAccountID as temporary for this session.
        identity, identityKind = "session:" .. tostring(session) .. ":" .. tostring(id), "session-id"
    else
        -- Without an account id, GUID or BattleTag, do not merge on a display
        -- name. Keep the line visible in its own recovery conversation.
        local line = safe(lineID, "number") or 0
        TC.unresolvedBattleNetSequence = (TC.unresolvedBattleNetSequence or 0) + 1
        identity = "unresolved:" .. tostring(session) .. ":" .. tostring(line)
            .. ":" .. tostring(TC.unresolvedBattleNetSequence)
        identityKind = "unresolved"
    end

    local displayName = battleTag or safeSender or accountName
    if not displayName or displayName == "" then displayName = "Contact Blizzard" end
    return {
        identity = identity,
        identityKind = identityKind,
        accountGUID = stableGUID,
        battleTag = battleTag,
        accountID = id,
        sessionNonce = session,
        displayName = displayName,
        sender = safeSender,
    }
end

function TC.ResolveBattleNetAccountID(item)
    if type(item) ~= "table" or not item.isBattleNet then return nil end
    local currentSession = TC.battleNetSessionNonce
    local id = safe(item.accountID, "number")
    if id and id > 0 and item.accountIDSessionNonce == currentSession then return id end

    id = idFromGUID(safe(item.battleNetGUID, "string"))
    if id then
        item.accountID, item.accountIDSessionNonce = id, currentSession
        return id
    end

    local tag = safe(item.battleTag, "string")
    local matchedID = findFriendByTag(tag)
    if matchedID then
        item.accountID, item.accountIDSessionNonce = matchedID, currentSession
        return matchedID
    end
end
