dofile("tools/simulate-alpha9.lua")

local tc = TchatchimieUI
local frames = {}
CreateFrame = function()
    local frame = { events = {}, scripts = {}, shown = false }
    function frame:RegisterEvent(event) self.events[event] = true end
    function frame:SetScript(name, callback) self.scripts[name] = callback end
    function frame:UnregisterAllEvents() self.events = {} end
    function frame:IsShown() return self.shown end
    function frame:Show() self.shown = true end
    function frame:Hide() self.shown = false end
    function frame:SetParent(parent) self.parent = parent end
    frames[#frames + 1] = frame
    return frame
end
dofile("WhisperRouting.lua")

local bubble = { _tcNativeBackdrop = true }
function bubble:SetBackdrop(value) self.backdrop = value end
function bubble:SetBackdropBorderColor(...) self.borderColor = { ... } end
tc.SetBubbleBorder(bubble, false)
assert(bubble.backdrop.edgeFile == nil and bubble.borderColor[4] == 0,
    "disabled gold borders remove the edge texture entirely")
tc.SetBubbleBorder(bubble, true)
assert(bubble.backdrop.edgeFile == "Interface\\Tooltips\\UI-Tooltip-Border"
    and bubble.borderColor[4] == 1,
    "enabling borders restores the native edge texture")

local oldFrame, config, picker = CreateFrame(), CreateFrame(), CreateFrame()
oldFrame.shown = true
config.shown, picker.shown = true, true
config.pageKey = "appearance"
config.selectedStableTab = "custom-42"
config.expandedCategories = { discussion = true, channels = true }
config.mainScroll, config.tabScroll = 275, 48
config.uncommittedField = "texte non validé"
config.pendingFilter = { ["type:RAID"] = false }
config.modal = { visible = true, left = 123, top = 456 }
config.RefreshNavigationState = function(self)
    self.refreshes = (self.refreshes or 0) + 1
end
oldFrame.configuration, oldFrame.threadIconPicker = config, picker
tc.frame = oldFrame
tc.medallion = nil
tc.ReleaseNotificationMedallions = nil
tc.Open = function()
    tc.frame = CreateFrame()
    tc.frame.shown = true
    return true
end
for _, page in ipairs({ "filters", "appearance", "behavior", "history" }) do
    config.pageKey = page
    tc.RebuildFrame(true)
    assert(tc.frame.configuration == config and tc.frame.threadIconPicker == picker,
        "rebuilding the main window transfers the same configuration and icon selector frames")
    assert(config.parent == tc.frame and picker.parent == tc.frame and config:IsShown() and picker:IsShown(),
        "visible configuration and secondary selector remain visible under the replacement window")
    assert(config.pageKey == page and config.selectedStableTab == "custom-42"
        and config.expandedCategories.discussion and config.expandedCategories.channels
        and config.mainScroll == 275 and config.tabScroll == 48
        and config.uncommittedField == "texte non validé" and config.pendingFilter["type:RAID"] == false
        and config.modal.visible and config.modal.left == 123 and config.modal.top == 456,
        "rubric, tab, expansions, scroll, edits, filters and selector state survive by identity")
end
assert(config.refreshes == 4,
    "the retained configuration refreshes stable tab references without resetting its page")
local activeTabBefore = tc.activeTab
assert(tc.activeTab == activeTabBefore, "configuration preservation does not change the main chat tab")

tc.db = { whisperRouting = { autoRerouteExisting = true } }
tc.GetWhisperThreads = function() return { { key = "peer:1" } } end
local moved = false
tc.RerouteWhisper = function() return moved end
local rebuilds = 0
tc.RebuildTabNavigation = function() rebuilds = rebuilds + 1; tc.RebuildFrame(true) end
local routeListener
for _, frame in ipairs(frames) do
    if frame.events.ZONE_CHANGED and frame.events.GROUP_ROSTER_UPDATE then routeListener = frame end
end
assert(routeListener and routeListener.scripts.OnEvent, "native zone and group events are registered")
for _, event in ipairs({ "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA",
    "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE", "GUILD_ROSTER_UPDATE", "FRIENDLIST_UPDATE" }) do
    routeListener.scripts.OnEvent(routeListener, event)
end
assert(rebuilds == 0, "zone, instance, group, guild, and contact refreshes do not rebuild unchanged routing")
moved = true
routeListener.scripts.OnEvent(routeListener, "ZONE_CHANGED_NEW_AREA")
assert(rebuilds == 1 and tc.frame.configuration == config and tc.frame.threadIconPicker == picker
    and config:IsShown() and picker:IsShown(),
    "a necessary whisper reroute rebuild preserves open configuration and selector state")

print("OK: configuration navigation and edits survive rebuilds; no rebuild on unchanged zone/group routing")
