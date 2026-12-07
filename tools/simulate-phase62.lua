dofile("tools/simulate-phase61.lua")

local listeners = {}
function CreateFrame()
    local frame = { events = {}, scripts = {} }
    function frame:RegisterEvent(event) self.events[event] = true end
    function frame:SetScript(name, callback) self.scripts[name] = callback end
    listeners[#listeners + 1] = frame
    return frame
end
for file in io.lines("Tchatchimie.toc") do
    if file:match("^[%w]+%.lua$") then assert(loadfile(file))("Tchatchimie") end
end
local tc = TchatchimieUI
tc.db = { configuration = { version = 1, tabs = {
    guild = { filters = { ["type:SAY"] = true } },
    general = { filters = { ["channel:Commerce - Ville"] = true } },
} }, showBlizzardChat = false }
tc.db.detachedInteractions = { whisper = { openAutomatically = false, notifySound = false } }
Constants = { ChatFrameConstants = { MaxChatChannels = 10 } }
function GetChannelName(index)
    if index == 9 then return 9, "CustomChannel", nil, false end
end
function GetChannelList() return 2, "Commerce - Ville", false, 4, "DefenseLocale", false, 5, "CommerceLocal", false end
CHAT_CONFIG_CHAT_LEFT[#CHAT_CONFIG_CHAT_LEFT + 1] = { type = "WHISPER", text = "Chuchoter" }
ChatTypeGroup.WHISPER = { "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM" }
CHAT_CONFIG_OTHER_SYSTEM[#CHAT_CONFIG_OTHER_SYSTEM + 1] = { type = "CHANNEL", text = "Canal" }
CHAT_CONFIG_OTHER_SYSTEM[#CHAT_CONFIG_OTHER_SYSTEM + 1] = { type = "TARGETICONS", text = "Icônes de cible" }
CHAT_CONFIG_OTHER_COMBAT[#CHAT_CONFIG_OTHER_COMBAT + 1] = { type = "COMBAT_XP_GAIN", text = "Expérience" }
ChatTypeGroup.CHANNEL = { "CHAT_MSG_CHANNEL_NOTICE", "CHAT_MSG_CHANNEL_NOTICE_USER" }
tc.RefreshFilterRouting()
local azeroth, guild, general = tc.views.azeroth, tc.views.guild, tc.views.general
assert(tc.db.configuration.version == 2 and tc.db.showBlizzardChat == false)
assert(guild.filters["type:SAY"] and azeroth.filters["type:SAY"] and general.filters["channel:commerce"])
assert(general.filters["channel:customchannel"] and general.filters["channel:local-defense"])
assert(general.byKey["local-defense"].title:match(" locale$") and general.byKey["local-trade"].title == "Commerce local")
assert(general.byKey["channel:customchannel"].filter.channelID == 9)
local journalFilters = tc.GetFilterTree()[3].children
assert(journalFilters[1].children[1].chatType == "LOOT")
assert(journalFilters[1].children[2].chatType == "COMBAT_XP_GAIN")
assert(journalFilters[3].children[2].label == "Notifications de canal")
assert(journalFilters[3].children[3].chatType == "TARGETICONS")
for _, key in ipairs({ "journal-info", "type:CHANNEL", "type:TARGETICONS", "journal-xp", "journal-loot" }) do
    assert(tc.views.journal.byKey[key].group == "Informations")
end
assert(general.byKey.commerce.group == GLOBAL_CHANNELS and #tc.GetChatDestinations(tc.views.journal) == 0)
for _, dest in ipairs(tc.GetChatDestinations(general)) do
    if dest.kind == "CHANNEL" then assert(dest.target ~= nil and dest.key:match("^channel:")) end
end
local receiver
for _, frame in ipairs(listeners) do if frame.events.CHAT_MSG_WHISPER then receiver = frame.scripts.OnEvent end end
local function receive(event, body, sender, id, guid, channel, base)
    receiver(nil, event, body, sender, nil, channel, nil, nil, nil, base and 2 or nil, base, nil, id, guid)
end
receive("CHAT_MSG_SAY", "hello", "Friend", 1, "Player-1")
receive("CHAT_MSG_SAY", "hello", "Friend", 1, "Player-1")
assert(#azeroth.messages == 1 and #guild.messages == 1 and azeroth.messages[1] ~= guild.messages[1])
assert(tc.GetTabUnread(azeroth) == 1 and tc.GetTabUnread(guild) == 1)
guild.filters["type:SAY"] = false
tc.RefreshFilterRouting(guild)
assert(not tc.IncludesMessage(guild, nil, guild.messages[1]) and tc.GetTabUnread(guild) == 0)
receive("CHAT_MSG_SAY", "again", "Friend", 2, "Player-1")
assert(#azeroth.messages == 2 and #guild.messages == 1)
guild.filters["type:SAY"] = true
tc.RefreshFilterRouting(guild)
assert(tc.IncludesMessage(guild, nil, guild.messages[1]) and tc.GetTabUnread(guild) == 1)
receive("CHAT_MSG_CHANNEL", "trade", "Friend", 3, "Player-1", "2. Commerce - Ville", "Commerce")
assert(general.messages[1].threadKey == "commerce")
receive("CHAT_MSG_WHISPER", "private", "Friend", 4, "Player-1")
assert(#general.messages == 2 and #azeroth.messages == 2 and #guild.messages == 1)
local whisper = tc.GetWhisperThread("Friend", "Player-1")
assert(tc.MoveWhisper(whisper, "guild", true))
assert(#general.messages == 1 and #guild.messages == 2)
tc.SaveSessionHistory()
assert(TchatchimieSessionHistory.unread.guild[whisper.key] == 1)

local pending = {}
C_Timer = { After = function(_, callback) pending[#pending + 1] = callback end }
local function flush()
    local jobs = pending
    pending = {}
    for _, callback in ipairs(jobs) do callback() end
end
local function widget()
    local f = { scripts = {}, visible = true, width = 300, height = 50, value = 0, upper = 0 }
    function f:SetScript(name, callback) self.scripts[name] = callback end
    function f:HookScript(name, callback) self.scripts[name] = callback end
    function f:CreateTexture() return widget() end
    function f:CreateFontString() return widget() end
    function f:GetHeight() return self.height end
    function f:SetHeight(value) self.height = value end
    function f:SetSize(width, height) self.width, self.height = width, height end
    function f:IsVisible() return self.visible end
    function f:Hide() self.visible = false; if self.scripts.OnHide then self.scripts.OnHide(self) end end
    function f:Show() self.visible = true end
    function f:GetLineHeight() return 14 end
    function f:GetFrameLevel() return 0 end
    function f:GetUnboundedStringWidth() return 30 end
    function f:SetMinMaxValues(_, upper) self.upper = upper end
    function f:GetMinMaxValues() return 0, self.upper end
    function f:GetValue() return self.value end
    function f:SetValue(value)
        if self.value == value then return end
        self.value = value
        if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self, value) end
    end
    function f:SetVerticalScroll(value) self.nativeOffset = value end
    function f:UpdateScrollChildRect() self.rectUpdated = (self.rectUpdated or 0) + 1 end
    return setmetatable(f, { __index = function(_, key)
        if key:match("^[A-Z]") then return function() end end
    end })
end
CreateFrame, tc.MakeText, tc.MakeLine = widget, widget, widget
tc.AttachCopyMenu = function() end
tc.LayoutWrappedText = function() return 18 end
local parent = widget()
local read = 0
tc.MarkCurrentConversationRead = function() read = read + 1 end
local journal = tc.views.journal
journal.messages = {}
for i = 1, 200 do
    journal.messages[i] = { system = true, text = "Line " .. i, threadKey = "journal-info" }
end
local function open(view, thread)
    local scroll = tc.BuildConversation(parent, 300, 50, view, {1, 1, 1}, thread)
    tc.messageScroll = scroll
    scroll:Present(true)
    return scroll
end
local old = open(journal)
assert(old.nativeOffset > 0 and old.rectUpdated and read == 0)
flush()
assert(read == 1 and old:IsAtLatest())
old.slider:SetValue(30)
old:Hide()
local fresh = open(journal)
assert(fresh.nativeOffset == 30)
flush()
assert(read == 1 and not fresh:IsAtLatest())
fresh.nativeOffset = -1
fresh:Present(true)
assert(fresh.nativeOffset == 30)
local empty = open({ key = "test", title = "Empty", messages = {}, filters = {}, byKey = {} })
fresh:Hide()
flush()
assert(empty.nativeOffset == 0 and empty:IsAtLatest() and read == 2)
local private = open(guild, whisper)
flush()
assert(private.nativeOffset == private.slider.upper and private:IsAtLatest() and read == 3)
print("OK: migration, joined channels, multi-tab deduplication, opt-out, whisper isolation, first paint, old reading position and rapid switches")

local headers, paragraphs = 0, {}
tc.EnableMessageLinks = function(_, _, author) if author then headers = headers + 1 end end
tc.AttachCopyMenu = function(_, _, _, message) if message then paragraphs[#paragraphs + 1] = message end end
local mixed = { key = "test", title = "Mixed", filters = {}, byKey = {}, messages = {} }
local linked = "|Hitem:1|h[Objet]|h"
mixed.messages[1] = { author = "A", conversation = "one", text = "short" }
mixed.messages[2] = { author = "A", conversation = "one", text = "long line\n" .. linked }
mixed.messages[3] = { author = "A", conversation = "two", text = "different channel" }
mixed.messages[4] = { author = "B", conversation = "two", text = "other person", own = true }
mixed.messages[5] = { system = true, text = "system separator" }
mixed.messages[6] = { author = "B", conversation = "two", text = "after system", own = true }
local grouped = open(mixed)
flush()
assert(headers == 4 and #paragraphs == 6 and paragraphs[2].text:find(linked, 1, true))
mixed.messages[7] = { author = "B", conversation = "two", text = "continued", own = true }
grouped:AppendMessages()
flush()
assert(headers == 4 and #paragraphs == 7)
grouped:Reflow(115)
flush()
assert(grouped:IsAtLatest())

ERR_FRIEND_ONLINE_SS = "%1$s [%2$s] vient de se connecter."
ERR_FRIEND_OFFLINE_S = "%s vient de se deconnecter."
ERR_QUEST_ACCEPTED_S = "Quete acceptee : %s"
RANDOM_ROLL_RESULT = "%s obtient %d (%d-%d)."
LOOT_ITEM_CREATED_SELF = "Vous creez %s."
LOOT_ITEM_CREATED = "%s cree %s."
ChatTypeGroup.SYSTEM = { "CHAT_MSG_SYSTEM" }
ChatTypeGroup.LOOT = { "CHAT_MSG_LOOT" }
tc.RefreshFilterRouting()
assert(tc.ClassifyEnrichedMessage("CHAT_MSG_SYSTEM", "Machin [Machin] vient de se connecter.") == "detail:friend-online")
assert(tc.ClassifyEnrichedMessage("CHAT_MSG_SYSTEM", "Machin obtient 42 (1-100).") == "detail:roll")
assert(tc.ClassifyEnrichedMessage("CHAT_MSG_LOOT", "Machin obtient 42 (1-100).") == nil)
assert(tc.ClassifyEnrichedMessage("CHAT_MSG_TRADESKILLS", "Vous creez Un objet.") == "detail:craft-self")
assert(tc.ClassifyEnrichedMessage("CHAT_MSG_LOOT", "Machin cree Un objet.") == "detail:craft-other")
local accepted = tc.FilterTargets("CHAT_MSG_SYSTEM", nil, nil, "Quete acceptee : Un exemple")
assert(#accepted == 1 and accepted[1].key == "detail:quest-accepted")
local unknown = tc.FilterTargets("CHAT_MSG_SYSTEM", nil, nil, "Information inconnue")
assert(#unknown == 1 and unknown[1].key == "journal-info")
journal.filters["detail:quest-accepted"] = false
assert(#tc.FilterTargets("CHAT_MSG_SYSTEM", nil, nil, "Quete acceptee : Un exemple") == 0)
local tree = tc.GetFilterTree()
local system
for _, node in ipairs(tree[3].children[3].children) do
    if node.key == "family:SYSTEM" then system = node end
end
assert(tc.GetFilterState(system, journal.filters) == "partial")
tc.ToggleFilter(system, journal.filters)
assert(tc.GetFilterState(system, journal.filters) == "all")
tc.ToggleFilter(system, journal.filters)
assert(tc.GetFilterState(system, journal.filters) == "none")
print("OK: grouped paragraphs, individual links and copy, enriched routing, native remainder and tri-state")
