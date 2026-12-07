dofile("tools/simulate-alpha9.lua")

local tc = TchatchimieUI
tc.db = TchatchimieV3DB or tc.db or {}
time = time or os.time
GetTime = GetTime or function() return 100 end
tc.BeginBattleNetSession(false)

local accounts = {
    [77] = { bnetAccountID = 77, battleTag = "Aurore#1234", accountName = "Aurore" },
    [78] = { bnetAccountID = 78, battleTag = "Aurore#1234", accountName = "Aurore" },
}
local sent, normalSent = {}, 0
C_AccountInfo = {
    IsGUIDBattleNetAccountType = function(guid) return guid:match("^BattleNetAccount%-") ~= nil end,
    GetIDFromBattleNetAccountGUID = function(guid) return tonumber(guid:match("(%d+)$")) end,
}
C_BattleNet = {
    GetAccountInfoByID = function(id) return accounts[id] end,
    GetFriendAccountInfo = function(index) return accounts[index + 76] end,
    SendWhisper = function(id, text) sent[#sent + 1] = { id, text }; return true end,
}
BNGetNumFriends = function() return 2 end
C_ChatInfo = { SendChatMessage = function() normalSent = normalSent + 1 end }
IsInGuild = function() return true end
C_GuildInfo = { CanSpeakInGuildChat = function() return true end, IsGuildOfficer = function() return true end }
tc.RefreshFilterRouting()

local contact = tc.ResolveBattleNetContact("Guerrier-Dalaran", "BattleNetAccount-77", 77, 100)
assert(contact.identity == "guid:BattleNetAccount-77" and contact.identityKind == "account-guid"
    and contact.displayName == "Aurore#1234", "stable account GUID creates a Battle.net identity")
local tab = tc.BattleNetWhisperTab()
assert(tab == "guild", "the default Battle.net destination is the Guild & Contacts role")
local first = tc.GetWhisperThread(contact.displayName, nil, tab, nil, true, contact)
assert(first.isBattleNet and first.view.key == tab and first.independent ~= false
    and first.icon:find("IconInfo", 1, true), "Battle.net uses a distinct thread and neutral distinguishable icon")

local changedCharacter = tc.ResolveBattleNetContact("Mage-OtherRealm", "BattleNetAccount-77", 77, 101)
assert(changedCharacter.identity == contact.identity
    and tc.GetWhisperThread(changedCharacter.displayName, nil, tab, nil, true, changedCharacter) == first,
    "a character or realm change stays in the same account conversation")
local sameDisplayOtherAccount = tc.ResolveBattleNetContact("Guerrier-Dalaran", "BattleNetAccount-78", 78, 102)
local second = tc.GetWhisperThread(sameDisplayOtherAccount.displayName, nil, tab, nil, true, sameDisplayOtherAccount)
assert(second ~= first and second.key ~= first.key,
    "different Battle.net accounts do not merge even when their display names match")
local regular = tc.GetWhisperThread("Aurore#1234")
assert(regular ~= first and not regular.isBattleNet, "ordinary whispers never merge with Battle.net conversations")

local spy = {}
tc.NotifyDetachedMessage = function(kind, item, message) spy[#spy + 1] = { kind, item, message } end
local dispatch = assert(tc.chatReception and tc.chatReception.dispatch)
local function receive(event, body, sender, lineID, guid, id)
    dispatch(nil, event, body, sender, nil, nil, nil, nil, nil, nil, nil, nil, lineID, guid, id)
end
local countBefore = #tc.views.guild.messages
receive("CHAT_MSG_BN_WHISPER", "Message privé reçu", "Guerrier-Dalaran", 200,
    "BattleNetAccount-77", 77)
assert(#tc.views.guild.messages == countBefore + 1 and #spy == 1 and spy[1][1] == "battlenet"
    and spy[1][2] == first, "incoming messages store once and notify one detached Battle.net window")
local unreadBefore = first.unread
receive("CHAT_MSG_BN_WHISPER", "Message privé reçu", "Guerrier-Dalaran", 200,
    "BattleNetAccount-77", 77)
assert(first.unread == unreadBefore and #spy == 1,
    "replayed native line IDs cannot double-count or notify twice")

local destination
for _, choice in ipairs(tc.GetChatDestinations(tc.views.guild)) do
    if choice.kind == "BN_WHISPER" and choice.key == first.key then destination = choice end
end
assert(destination and destination.target == 77, "the composer resolves the native account ID for Battle.net")
local beforeSend = #tc.views.guild.messages
assert(tc.SendChatDraft("Réponse privée", destination), "native Battle.net send is accepted")
assert(#sent == 1 and sent[1][1] == 77 and sent[1][2] == "Réponse privée"
    and normalSent == 0 and #tc.views.guild.messages == beforeSend,
    "sending uses only C_BattleNet and does not fabricate a local echo")
receive("CHAT_MSG_BN_WHISPER_INFORM", "Réponse privée", "Guerrier-Dalaran", 201,
    "BattleNetAccount-77", 77)
assert(#tc.views.guild.messages == beforeSend + 1 and #spy == 1,
    "the native INFORM event supplies the outgoing line without a detached notification")

local settings = tc.GetDetachedSettings("battlenet")
assert(settings.openAutomatically and settings.startReduced and settings.allowInCombat and settings.notifySound,
    "Battle.net detached-window defaults are independent and follow the approved preferences")
local whisperSettings = tc.GetDetachedSettings("whisper")
assert(settings ~= whisperSettings and settings.soundKey ~= whisperSettings.soundKey,
    "Battle.net and ordinary whispers keep separate window preferences and default sounds")

tc.frame = nil
local customTab = { key = "custom-bnet", title = "BNet personnalisé", color = { 0.1, 0.8, 0.9 } }
tc.tabs[#tc.tabs + 1] = customTab
tc.views[customTab.key] = { key = customTab.key, role = nil, filters = { ["type:BN_WHISPER"] = true },
    threads = {}, byKey = {}, messages = {} }
assert(customTab and tc.views[customTab.key].filters["type:BN_WHISPER"] == true,
    "custom tabs can explicitly receive Battle.net messages")
tc.GetBattleNetRoutingSettings().destination = customTab.key
assert(tc.BattleNetWhisperTab() == customTab.key, "the configurable route accepts a custom tab")
assert(tc.MoveWhisper(second, customTab.key, true, true)
    and second.manualWhisperRoute and second.view.key == customTab.key,
    "an individual Battle.net conversation can be moved manually")
tc.GetBattleNetRoutingSettings().destination = "guild"
assert(second.view.key == customTab.key and second.manualWhisperRoute,
    "changing the default destination does not move an existing manual conversation")

local unresolvedA = tc.ResolveBattleNetContact("Même nom", nil, 900, 301)
local unresolvedB = tc.ResolveBattleNetContact("Autre nom", nil, 900, 302)
assert(unresolvedA.identityKind == "session-id" and unresolvedA.identity == unresolvedB.identity,
    "a temporary account ID is namespaced to the current session, not the display name")
local sessionIdentity = unresolvedA.identity
tc.BeginBattleNetSession(false)
local nextSession = tc.ResolveBattleNetContact("Même nom", nil, 900, 303)
assert(nextSession.identity ~= sessionIdentity,
    "the same temporary ID cannot merge with a conversation after a new session")

for _, view in pairs(tc.views) do view.filters["type:BN_WHISPER"] = false end
assert(tc.BattleNetWhisperTab() == "__recovery", "no eligible tab routes new Battle.net threads to recovery")
local recoveryCount = #tc.GetWhisperRecoveryView().messages
local oldView, existingThreadMessages = first.view, 0
for _, message in ipairs(oldView.messages) do
    if message.threadKey == first.key then existingThreadMessages = existingThreadMessages + 1 end
end
receive("CHAT_MSG_BN_WHISPER", "Conservé dans la récupération", "Guerrier-Dalaran", 401,
    "BattleNetAccount-77", 77)
assert(first.view.role == "recovery" and #tc.GetWhisperRecoveryView().messages
    == recoveryCount + existingThreadMessages + 1,
    "an existing conversation whose filter is disabled moves to recovery without losing its message")
local recoveryContact = tc.ResolveBattleNetContact("Récupération#9999", "BattleNetAccount-999", 999, 400)
local recoveryThread = tc.GetWhisperThread(recoveryContact.displayName, nil, "__recovery", nil, true, recoveryContact)
assert(recoveryThread.view.role == "recovery", "recovery keeps messages when no tab accepts the filter")

tc.SetThreadIcon(first.view, first, "Interface\\Icons\\INV_Misc_QuestionMark")
assert(tc.GetCustomThreadIcon(first.view, first) == "Interface\\Icons\\INV_Misc_QuestionMark",
    "Battle.net thread icons use the existing per-thread customization")
tc.SaveSessionHistory()
local saved
for _, entry in ipairs(TchatchimieSessionHistory.whispers) do
    if entry.key == first.key then saved = entry; break end
end
assert(saved and saved.isBattleNet and saved.battleNetIdentity == first.battleNetIdentity
    and saved.battleNetGUID == first.battleNetGUID and saved.accountID == first.accountID,
    "reload snapshots preserve stable identity and only session-scoped send IDs")

print("OK: stable account identities, changed character/realm, identical display names, custom/manual routing, recovery queue, confirmed native send, detached settings, no duplicate events, icons and reload snapshot")
