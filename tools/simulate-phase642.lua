LE_PARTY_CATEGORY_HOME, LE_PARTY_CATEGORY_INSTANCE = 1, 2
dofile("tools/simulate-phase62.lua")

local tc = TchatchimieUI
tc.frame, tc.activeView, tc.activeThread = nil, nil, nil
tc.OnFiltersChanged, tc.OnChatMessage, tc.RefreshUnread = nil, nil, nil
tc.views, tc.tabs, tc.recoveryView = {}, {}, nil
tc.activeTab = "general"
tc.filterRoutingActive = false
tc.db = {
    tabNames = { general = "Canaux renommés", guild = "Contacts" },
    threadIcons = { general = { raid = "native-icon-id" } },
    threadSettings = { general = { raid = { countUnread = false, independent = true } } },
    configuration = { version = 2, tabs = {
        general = { filters = { ["type:RAID"] = true, ["type:WHISPER"] = true } },
        guild = { filters = { ["type:WHISPER"] = true } },
        group = { filters = { ["type:WHISPER"] = true } },
        azeroth = { filters = { ["type:WHISPER"] = true } },
        journal = { filters = {} },
    } },
}
local db = tc.db
CHAT_CONFIG_CHAT_LEFT[#CHAT_CONFIG_CHAT_LEFT + 1] = { type = "RAID", text = "Raid" }
ChatTypeGroup.RAID = { "CHAT_MSG_RAID" }
assert(tc.InitializeTabs())
assert(#tc.tabs == 5 and tc.GetTabByRole("general").key == "general")
assert(tc.GetTabTitle(tc.GetTab("general")) == "Canaux renommés")
assert(tc.GetTab("general").color[1] == tc.defaultTabs.general.color[1])
tc.RefreshFilterRouting()
assert(tc.views.general.byKey.raid and tc.views.general.byKey.raid.filter.chatType == "RAID")

local activeBefore = tc.activeTab
local custom = tc.CreateCustomTab("Jeu de rôle", { 0.2, 0.8, 0.9 })
assert(custom and custom.role == nil and custom.key ~= "general")
assert(tc.activeTab == activeBefore and #tc.views[custom.key].messages == 0)
for _, item in ipairs(tc.views[custom.key].threads) do assert(not tc.IsThreadEnabled(tc.views[custom.key], item)) end
assert(tc.CreateCustomTab("jeu de rôle", { 1, 0, 0 }) == nil)
assert(tc.SetTabName(custom, "Récits") and tc.GetTabTitle(tc.GetTab(custom.key)) == "Récits")
assert(tc.GetTab(custom.key).role == nil)
assert(tc.SetTabColor(tc.GetTab(custom.key), { 0.1, 0.3, 0.6 }))
assert(tc.GetTab(custom.key).color[3] == 0.6)
tc.GetFilterDraft("general")["type:SAY"] = true
db.threadSettings.general.raid.countUnread = false
local duplicate = tc.DuplicateTab("general", "Canaux copiés")
assert(duplicate and duplicate.role == nil and duplicate.key ~= "general")
assert(db.configuration.tabs[duplicate.key].filters["type:SAY"] == true)
assert(db.configuration.tabs[duplicate.key].filters ~= db.configuration.tabs.general.filters)
assert(tc.GetCustomThreadIcon(tc.views[duplicate.key], tc.views[duplicate.key].byKey.raid) == "native-icon-id")
assert(tc.GetThreadSettings(tc.views[duplicate.key], tc.views[duplicate.key].byKey.raid).countUnread == false)
assert(#tc.views[duplicate.key].messages == 0 and not tc.views[duplicate.key].byKey["whisper:somebody"])

-- Duplicate filters stay separate and RAID becomes a real send destination only while in a raid.
tc.GetFilterDraft("group")["type:RAID"] = true
tc.views.group.filters = tc.GetFilterDraft("group")
tc.views.group.byKey.raid.filter = { key = "type:RAID", chatType = "RAID", events = ChatTypeGroup.RAID }
function IsInRaid(category) return category == LE_PARTY_CATEGORY_HOME and raidAvailable end
raidAvailable = false
local destinations = tc.GetChatDestinations(tc.views.group)
local sawRaid = false
for _, route in ipairs(destinations) do if route.kind == "RAID" then sawRaid = true end end
assert(not sawRaid)
raidAvailable = true
destinations = tc.GetChatDestinations(tc.views.group)
sawRaid = false
for _, route in ipairs(destinations) do if route.kind == "RAID" then sawRaid = true end end
assert(sawRaid, "enabled Raid filter must provide a RAID destination while in a raid")

-- A whisper remains unique and intact when its source tab is removed.
tc.filterRoutingActive = true
tc.GetFilterDraft(custom.key)["type:WHISPER"] = true
tc.views[custom.key].filters = tc.GetFilterDraft(custom.key)
tc.GetFilterDraft("guild")["type:WHISPER"] = true
tc.views.guild.filters = tc.GetFilterDraft("guild")
local private = tc.GetWhisperThread("KeepMe", "Player-custom-1")
assert(tc.MoveWhisper(private, custom.key, true))
tc.StoreMessage(private.view, private.key, { text = "private history", own = false })
private.unread = 3
tc.SetThreadIcon(private.view, private, "private-custom-icon")
local privateKey = private.key
assert(tc.DeleteCustomizableTab(custom.key, "guild"))
assert(tc.GetTab(custom.key) == nil and private.view == tc.views.guild)
assert(private.key == privateKey and private.unread == 3)
assert(tc.GetCustomThreadIcon(tc.views.guild, private) == "private-custom-icon")
assert(tc.views.guild.messages[#tc.views.guild.messages].text == "private history")
assert(db.archivedTabs[custom.key] and db.archivedTabs[custom.key].definition.title == "Récits")

-- When no tab accepts whispers, storage moves to a visible recovery queue without changing filters.
for _, tab in ipairs(tc.tabs) do
    local filters = tc.GetFilterDraft(tab.key)
    filters["type:WHISPER"], filters["type:BN_WHISPER"] = false, false
    tc.views[tab.key].filters = filters
end
local queued = tc.GetWhisperThread("OrphanPeer", "Player-orphan-1")
assert(queued.view == tc.GetWhisperRecoveryView())
tc.StoreMessage(queued.view, queued.key, { text = "queued whisper" })
assert(#tc.recoveryView.threads == 1 and #tc.recoveryView.messages == 1)
assert(tc.GetFilterDraft("guild")["type:WHISPER"] == false)
local recoveryDest = tc.CreateCustomTab("Récupération", { 0.8, 0.4, 0.2 })
tc.GetFilterDraft(recoveryDest.key)["type:WHISPER"] = true
tc.views[recoveryDest.key].filters = tc.GetFilterDraft(recoveryDest.key)
assert(tc.MoveWhisper(queued, recoveryDest.key, true))
assert(queued.view == tc.views[recoveryDest.key] and #tc.recoveryView.threads == 0)
assert(#tc.views[recoveryDest.key].messages == 1 and tc.views[recoveryDest.key].messages[1].text == "queued whisper")

-- Restore defaults archives custom tab data and preserves/moves its private conversation.
local resetTab = tc.CreateCustomTab("À archiver", { 0.6, 0.5, 0.2 })
tc.GetFilterDraft(resetTab.key)["type:WHISPER"] = true
tc.views[resetTab.key].filters = tc.GetFilterDraft(resetTab.key)
local resetPeer = tc.GetWhisperThread("ResetPeer", "Player-reset-1")
assert(tc.MoveWhisper(resetPeer, resetTab.key, true))
tc.StoreMessage(resetPeer.view, resetPeer.key, { text = "survive reset" })
tc.GetFilterDraft("guild")["type:WHISPER"] = true
tc.views.guild.filters = tc.GetFilterDraft("guild")
local map = { [resetTab.key] = "guild", [recoveryDest.key] = "guild" }
local beforeFailedReset = table.concat(db.tabOrder, ",")
local failed = tc.RestoreDefaultTabs({ [resetTab.key] = "journal", [recoveryDest.key] = "guild" })
assert(not failed and table.concat(db.tabOrder, ",") == beforeFailedReset)
assert(resetPeer.view == tc.views[resetTab.key], "a failed reset must not move part of a conversation or alter the tab list")
assert(tc.RestoreDefaultTabs(map))
assert(#tc.tabs == 5 and resetPeer.view == tc.views.guild)
assert(tc.views.guild.messages[#tc.views.guild.messages].text == "survive reset")
assert(db.archivedTabs[resetTab.key] and db.customTabs[resetTab.key] == nil)
assert(tc.GetTabTitle(tc.GetTab("general")) == tc.defaultTabs.general.title)
assert(tc.GetTab("general").role == "general")

-- Twenty tabs overflow into a circular, non-overlapping inactive lane.
local function widget()
    local object = { scripts = {}, width = 0, shown = true }
    function object:SetScript(key, value) self.scripts[key] = value end
    function object:CreateTexture() return widget() end
    function object:SetSize(width, height) self.width, self.height = width, height end
    function object:GetWidth() return self.width end
    function object:SetPoint(_, _, _, x) self.x = x end
    function object:GetUnboundedStringWidth() return 12 end
    function object:IsVisible() return true end
    function object:SetShown(value) self.shown = value end
    function object:Show() self.shown = true end
    function object:Hide() self.shown = false end
    return setmetatable(object, { __index = function(_, key)
        if key:match("^[A-Z]") then return function() end end
    end })
end
CreateFrame = widget
tc.MakeText = widget
tc.ApplyBackdrop, tc.SetPanelColor, tc.SetPanelBorderColor = function() end, function() end, function() end
tc.FitSingleLine, tc.SetFontSize = function() end, function() end
tc.AppearanceValue = function() return 14 end
C_Timer = { After = function(_, callback) callback() end }
for index = 1, 20 do
    local key = "many-" .. index
    db.customTabs[key] = { title = "Onglet " .. index, defaultTitle = "Onglet " .. index,
        color = { 0.4, 0.5, 0.6 } }
    db.tabOrder[#db.tabOrder + 1] = key
end
tc.InitializeTabs()
tc.RefreshFilterRouting()
tc.activeTab = "general"
local bar = tc.BuildBottomBar(widget())
bar:Layout({ tabHeight = 32, left = 120, commandWidth = 28, barWidth = 430 })
assert(#tc.tabs == 25 and bar.previousButton.shown and bar.nextButton.shown)
assert(#bar.visibleTabKeys >= 1 and #bar.visibleTabKeys < #tc.tabs - 1)
local initial = table.concat(bar.visibleTabKeys, ",")
bar:ScrollInactiveTabs(1)
assert(table.concat(bar.visibleTabKeys, ",") ~= initial)
for _ = 1, #tc.tabs - 2 do bar:ScrollInactiveTabs(1) end
assert(table.concat(bar.visibleTabKeys, ",") == initial, "circular tab navigation should return to its starting page")
for _, key in ipairs(bar.visibleTabKeys) do
    local button = tc.tabButtons[key]
    assert(button.x >= 120 and button.x + button.width <= 120 + bar.inactiveLaneWidth)
end
print("OK: alpha9 migration, roles, custom tabs, clone isolation, delete/reset preservation, whisper recovery, RAID destination and 25-tab overflow")
