dofile("tools/simulate-phase642.lua")

local tc = TchatchimieUI
LE_PARTY_CATEGORY_HOME, LE_PARTY_CATEGORY_INSTANCE = 1, 2
local state = { homeGroup = false, homeRaid = false, instanceGroup = false,
    instanceRaid = false, inInstance = false, instanceType = "none" }
function IsInGroup(category)
    if category == LE_PARTY_CATEGORY_HOME then return state.homeGroup or state.homeRaid end
    if category == LE_PARTY_CATEGORY_INSTANCE then return state.instanceGroup or state.instanceRaid end
    return false
end
function IsInRaid(category)
    if category == LE_PARTY_CATEGORY_HOME then return state.homeRaid end
    if category == LE_PARTY_CATEGORY_INSTANCE then return state.instanceRaid end
    return false
end
function IsInInstance() return state.inInstance, state.instanceType end

tc.db.groupBehavior = nil
local settings = tc.GetGroupBehavior()
assert(settings.detectContext and settings.adaptName and settings.autoSelectChannel,
    "all three group-context preferences default to enabled")

local groupView = tc.views.group
local party = groupView.byKey.party
local raid = groupView.byKey.raid
local instance = groupView.byKey.instance
party.filter, raid.filter, instance.filter = { chatType = "PARTY" }, { chatType = "RAID" }, { chatType = "INSTANCE_CHAT" }
groupView.filters = { party = true, raid = true, instance = true }

local function destination(kind)
    local entries = tc.GetChatDestinations(groupView)
    return tc.ResolveChatDestination(groupView, nil, nil, entries), entries
end

tc.filterRoutingActive = false
tc.RefreshGroupContext()
local route = destination()
assert(tc.groupContext and tc.groupContext.label == "Aucun groupe" and not route)

state.homeGroup = true
tc.RefreshGroupContext()
assert(tc.groupContext.label == "Groupe")
route = destination()
assert(route and route.kind == "PARTY", "an outdoor home group must use PARTY")

state.inInstance, state.instanceType = true, "party"
tc.RefreshGroupContext()
assert(tc.groupContext.label == "Instance", "a manually invited home party inside a dungeon has instance context")
route = destination()
assert(route and route.kind == "PARTY", "dungeon presence must not force INSTANCE_CHAT")
local label, icon = tc.GetGroupRoutePresentation(groupView, route)
assert(label == "Instance" and icon:find("IconInstance", 1, true) and route.kind == "PARTY",
    "context presentation must not change the actual send route")
local discussionTitle, discussionIcon, discussionHint = tc.GetGroupThreadPresentation(groupView, party)
assert(discussionTitle == "Instance · Groupe" and discussionIcon:find("IconInstance", 1, true)
    and discussionHint:find("filtre Groupe", 1, true) and party.filter.chatType == "PARTY",
    "the discussion row may show context while retaining its real party filter")

state.homeGroup, state.instanceGroup = false, true
tc.RefreshGroupContext()
route = destination()
assert(route and route.kind == "INSTANCE_CHAT", "a real instance-category party must prefer INSTANCE_CHAT")

state.homeRaid, state.instanceGroup, state.instanceRaid = true, false, false
state.inInstance, state.instanceType = false, "none"
tc.RefreshGroupContext()
route = destination()
assert(tc.groupContext.label == "Raid" and route and route.kind == "RAID")

state.inInstance, state.instanceType = true, "raid"
tc.RefreshGroupContext()
assert(tc.groupContext.label == "Raid en instance")
route = destination()
assert(route and route.kind == "RAID", "raid context does not imply an available instance chat channel")

state.instanceRaid = true
route = destination()
assert(route and route.kind == "INSTANCE_CHAT", "an available instance channel outranks raid chat")

tc.filterRoutingActive = true
party.filterKey, raid.filterKey, instance.filterKey = "filter:party", "filter:raid", "filter:instance"
groupView.filters = { ["filter:party"] = true, ["filter:raid"] = true, ["filter:instance"] = false }
route = destination()
assert(route and route.kind == "RAID", "automatic selection must respect the disabled Instance filter")
groupView.filters["filter:instance"] = true
route = destination()
assert(route and route.kind == "INSTANCE_CHAT", "enabling the filter restores the higher priority destination")
tc.filterRoutingActive = false
groupView.filters = { party = true, raid = true, instance = true }

state.homeRaid, state.instanceRaid, state.instanceGroup, state.inInstance, state.instanceType = true, false, false, true, "party"
tc.RefreshGroupContext()
assert(tc.groupContext.label == "Raid en instance", "a raid inside an instance keeps raid context")

local manualEntries = tc.GetChatDestinations(groupView)
local manual = tc.ResolveChatDestination(groupView, nil, "RAID", manualEntries)
assert(manual and manual.kind == "RAID", "a valid manual route overrides automatic priority")
state.instanceRaid = false
manual = tc.ResolveChatDestination(groupView, nil, "INSTANCE_CHAT", tc.GetChatDestinations(groupView))
assert(manual and manual.kind == "RAID", "an unavailable manual route falls back to the best available route")

state.homeRaid, state.homeGroup, state.inInstance, state.instanceType = false, true, false, "none"
tc.RefreshGroupContext()
assert(tc.groupContext.label == "Groupe" and destination().kind == "PARTY",
    "returning to a classic outdoor party restores its context and route")
tc.SetGroupBehavior("autoSelectChannel", false)
assert(tc.ResolveChatDestination(groupView, nil, nil, tc.GetChatDestinations(groupView)) == nil,
    "disabling auto-selection leaves a route for the user to choose")
assert(tc.ResolveChatDestination(groupView, party, nil, tc.GetChatDestinations(groupView)).kind == "PARTY",
    "a selected discussion thread remains a valid manual destination")
assert(tc.ResolveChatDestination(groupView, nil, "PARTY", tc.GetChatDestinations(groupView)).kind == "PARTY",
    "a valid manual route remains usable when automatic selection is disabled")
tc.SetGroupBehavior("autoSelectChannel", true)
tc.SetGroupBehavior("adaptName", false)
label, icon = tc.GetGroupRoutePresentation(groupView, route)
assert(label == route.label and icon == nil, "context name and icon can be disabled independently")
assert(tc.GetGroupThreadPresentation(groupView, party) == nil,
    "the discussion name and icon adapt independently of the context detector")
tc.SetGroupBehavior("adaptName", true)
tc.SetGroupBehavior("detectContext", false)
assert(tc.groupContext == nil, "context detection can be disabled independently")
label, icon = tc.GetGroupRoutePresentation(groupView, route)
assert(label == route.label and icon == nil, "presentation does not invent context when detection is off")
tc.SetGroupBehavior("detectContext", true)

local draftBefore = tc.chatDrafts and tc.chatDrafts[groupView.key]
tc.chatDrafts = tc.chatDrafts or {}
tc.chatDrafts[groupView.key] = "draft retained during route change"
draftBefore = tc.chatDrafts[groupView.key]
tc.RefreshGroupContext()
assert((tc.chatDrafts and tc.chatDrafts[groupView.key]) == draftBefore, "context refresh must not touch the draft")

print("OK: solo, outdoor party, manually invited party in dungeon, instance party, outdoor raid, raid in instance, available-channel priority, manual-route fallback and independent preferences")
