dofile("tools/simulate-alpha9.lua")

local tc = TchatchimieUI
local view = tc.views.general
local group = tc.views.group
local guild = tc.views.guild
local peer = tc.GetWhisperThread("DeleteMe", "Player-10")
local other = tc.GetWhisperThread("KeepMe", "Player-20")
tc.frame = nil
tc.SetThreadSetting(view, peer, "independent", false)
tc.SetThreadSetting(view, other, "countUnread", false)
tc.StoreMessage(view, peer.key, { text = "discard" })
tc.StoreMessage(view, other.key, { text = "retain" })
tc.StoreMessage(view, "general", { text = "public" })
assert(tc.MoveWhisper(peer, "guild", true))
assert(tc.GetTabUnread(guild) == 1 and tc.GetTabUnread(view) == 1)

local restoredName = "DeleteMe-NewRealm"
assert(tc.GetWhisperThread(restoredName, "Player-10") == peer)
assert(tc.MoveWhisper(peer, "guild", true) == nil)
assert(tc.db.whisperTabs["deleteme-newrealm"] == "guild")
tc.activeView, tc.activeThread = guild, peer.key
tc.frame = { IsShown = function() return true end }
local rebuilt
tc.RebuildFrame = function(preserveUnread) rebuilt = preserveUnread end
local dialog = StaticPopupDialogs.TCHATCHIMIE_DELETE_WHISPER
assert(dialog.OnCancel == nil and guild.byKey[peer.key] == peer)
dialog.OnAccept(nil, peer)
assert(rebuilt and tc.activeThread == nil and tc.activeView == guild)
assert(not peer.view and not peer.unread and not tc.DeleteWhisper(peer))
assert(not guild.byKey[peer.key] and #guild.messages == 0 and tc.GetTabUnread(guild) == 0)
assert(not tc.db.whisperTabs["Player-10"] and not tc.db.whisperTabs["deleteme-localrealm"]
    and not tc.db.whisperTabs["deleteme-newrealm"])
assert(not tc.GetThreadSettings(guild, peer))
assert(#view.messages == 2 and view.messages[1].text == "retain" and view.messages[2].text == "public")
assert(other.unread == 1 and not tc.CountsUnreadInTab(view, other))
tc.SaveSessionHistory()
assert(#TchatchimieSessionHistory.whispers == 1
    and TchatchimieSessionHistory.whispers[1].key == other.key)

for file in io.lines("Tchatchimie.toc") do
    if file:match("^[%w]+%.lua$") then assert(loadfile(file))("Tchatchimie") end
end
tc = TchatchimieUI
tc.db = TchatchimieV3DB
tc.RestoreSessionHistory(true)
view, group, guild = tc.views.general, tc.views.group, tc.views.guild
assert(#guild.messages == 0 and not view.byKey[peer.key])
local recreated = tc.GetWhisperThread("DeleteMe", "Player-10")
assert(recreated ~= peer and recreated.view == view and not recreated.unread)
assert(tc.IsIndependent(view, recreated) and tc.CountsUnreadInTab(view, recreated))
assert(tc.GetWhisperThread("DeleteMe-LocalRealm") == recreated)
assert(tc.GetWhisperThread(restoredName, "Player-10") == recreated)
tc.StoreMessage(view, recreated.key, { text = "new", own = true })
assert(not recreated.unread and #view.messages == 3)
assert(view.messages[3].text == "new")

local function applyCount(target, key, count)
    target.byKey[key].unread = count
end
local function rank(active)
    local list = {}
    for _, tab in ipairs(tc.RankTabs(active)) do list[#list + 1] = tab.key end
    return table.concat(list, ",")
end
applyCount(group, "party", 8)
applyCount(guild, "guild-chat", 4)
assert(rank("general") == "group,guild,journal,azeroth")
applyCount(guild, "guild-chat", 9)
assert(rank("general") == "guild,group,journal,azeroth")
applyCount(guild, "guild-chat", 8)
assert(rank("general") == "guild,group,journal,azeroth")
tc.SetThreadSetting(guild, guild.byKey["guild-chat"], "countUnread", false)
assert(rank("general") == "group,guild,journal,azeroth")
tc.activeTab = "group"
assert(rank("group") == "general,guild,journal,azeroth" and tc.activeTab == "group")

local function widget()
    local object = { scripts = {}, width = 0 }
    function object:SetScript(key, value) self.scripts[key] = value end
    function object:CreateTexture() return widget() end
    function object:SetSize(width) self.width = width end
    function object:GetWidth() return self.width end
    function object:SetPoint(_, _, _, x) self.x = x end
    function object:GetUnboundedStringWidth() return 12 end
    function object:IsVisible() return true end
    return setmetatable(object, { __index = function(_, key)
        if key:match("^[A-Z]") then return function() end end
    end })
end
CreateFrame, tc.MakeText = widget, widget
tc.ApplyBackdrop, tc.SetPanelColor, tc.SetPanelBorderColor = function() end, function() end, function() end
tc.FitSingleLine, tc.SetFontSize = function() end, function() end
tc.AppearanceValue = function() return 14 end
local timer
C_Timer = { After = function(_, callback) timer = callback end }
local bar = tc.BuildBottomBar(widget())
bar:Layout({ tabHeight = 32, left = 120, commandWidth = 30, barWidth = 400 })
local generalButton, guildButton = tc.tabButtons.general, tc.tabButtons.guild
local oldGeneral, oldGuild = generalButton.x, guildButton.x
assert(tc.tabButtons.group.x == 0 and oldGeneral < oldGuild)
generalButton.scripts.OnMouseDown(generalButton, "LeftButton")
tc.SetThreadSetting(guild, guild.byKey["guild-chat"], "countUnread", true)
bar:RefreshUnread(guild)
assert(generalButton.x == oldGeneral and guildButton.x == oldGuild)
generalButton.scripts.OnMouseUp(generalButton, "LeftButton")
assert(generalButton.x == oldGeneral)
timer()
assert(guildButton.x < generalButton.x and tc.activeTab == "group")
print("OK: deletion, isolation, default recreation, saved history, stable ranking and click lock")
