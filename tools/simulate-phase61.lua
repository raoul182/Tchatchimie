dofile("tools/simulate-phase5.lua")

local tc = TchatchimieUI
dofile("Appearance.lua")
CHAT, GLOBAL_CHANNELS, OTHER, COMBAT, PVP = "Discussion", "Canaux", "Autre", "Combat", "JcJ"
local called = false
CHAT_CONFIG_CHAT_LEFT = {
    { type = "SAY", text = "Dire", checked = function() called = true end },
    { type = "YELL", text = function() return "Crier" end, func = function() called = true end },
}
CHAT_CONFIG_OTHER_COMBAT = { { type = "LOOT", text = "Butin" } }
CHAT_CONFIG_OTHER_PVP = { { type = "BG_SYSTEM_HORDE", text = "Horde" } }
CHAT_CONFIG_OTHER_SYSTEM = {
    { type = "SYSTEM", text = "Système" },
    { type = "PET_BATTLE_INFO", text = "Pet battles" },
}
CHAT_CONFIG_CHAT_CREATURE_LEFT = { { type = "MONSTER_SAY", text = "Dire" } }
ChatTypeGroup = { SAY = { "CHAT_MSG_SAY" } }
ChatTypeInfo = { SAY = { r = 1 } }
ChatFrameUtil.ResolveChannelName = function(name) return name == "Commerce - Ville" and "Commerce" or name end
function GetChannelList() return 1, "Général", false, 3, "Commerce - Ville", false end
local tree = tc.GetFilterTree()
assert(tree[1].label == CHAT and tree[2].label == GLOBAL_CHANNELS and tree[3].label == OTHER)
local other = tree[3].children
assert(other[1].key == "combat" and other[2].key == "pvp" and other[3].key == "system" and other[4].key == "creatures")
assert(#other[3].children == 1 and other[3].children[1].chatType == "SYSTEM")
assert(tree[1].children[1].events[1] == "CHAT_MSG_SAY" and tree[1].children[1].color.r == 1)
assert(tree[2].children[2].label == "Commerce")

local legacy = { appearance = { message = 21 }, showBlizzardChat = false, window = { x = 30 },
    threadSettings = { guild = { test = { countUnread = false } } }, whispers = { old = true } }
tc.db = legacy
local active = tc.activeTab
local general = tc.GetFilterDraft("general")
local guild = tc.GetFilterDraft("guild")
assert(general ~= guild and tc.GetFilterState(tree[1], general) == "none")
tc.ToggleFilter(tree[1].children[1], general)
assert(tc.GetFilterState(tree[1], general) == "partial")
tc.ToggleFilter(tree[1], general)
assert(tc.GetFilterState(tree[1], general) == "all")
tc.ToggleFilter(tree[1], general)
assert(tc.GetFilterState(tree[1], general) == "none")
tc.ToggleFilter(other[4], general)
assert(tc.GetFilterState(tree[3], general) == "partial" and tc.GetFilterState(tree[3], guild) == "none")
tc.ToggleFilter(tree[3], general)
assert(tc.GetFilterState(tree[3], general) == "all")
assert(not called and tc.activeTab == active)
assert(tc.AppearanceValue("message") == 21 and not legacy.showBlizzardChat and legacy.window.x == 30)
assert(not legacy.threadSettings.guild.test.countUnread and legacy.whispers.old)
assert(legacy.configuration.version == 1)
local firstChannelKey = tree[2].children[2].key
function GetChannelList() return 2, "Commerce - Ville", false end
assert(tc.GetFilterTree()[2].children[1].key == firstChannelKey)
tc.db = legacy
assert(tc.GetFilterState(tc.GetFilterTree()[3], tc.GetFilterDraft("general")) == "all")
local oldFrame = tc.frame
tc.db.appearance = nil
tc.frame = {
    GetWidth = function() return 720 end,
    GetHeight = function() return 460 end,
}
assert(tc.AppearanceValue("autoScale") == true and tc.AppearanceValue("message") == 12
    and tc.AppearanceValue("identity") == 10 and tc.AppearanceValue("sidebar") == 11,
    "automatic sizing defaults on with the requested reference font sizes")
assert(tc.AppearanceValue("bubbleBorder") == false and tc.AppearanceValue("bubblePadding") == 8
    and tc.AppearanceValue("bubblePaddingVertical") == 4,
    "gold borders default off and bubble padding matches the horizontal/vertical references")
assert(tc.GetBubbleBorderAlpha(false, 0.8) == 0 and tc.GetBubbleBorderAlpha(true, 0.8) == 0.8,
    "the border preference fully hides or restores the gold outline")
assert(tc.GetBubbleHorizontalPadding(100, 8, 12) == 8
    and tc.GetBubbleHorizontalPadding(12, 8, 12) <= 5,
    "bubble padding stays at its reference where space permits and clamps safely in narrow rows")
assert(tc.GetBubbleWidth(100, 10, 8, 12) == 28 and tc.GetBubbleWidth(100, 255, 8, 12) == 100,
    "bubble widths include both margins and cap long messages to the available text area")
for _, count in ipairs({ 10, 50, 100, 255 }) do
    local width = tc.GetBubbleWidth(140, count * 6, 8, 12)
    assert(width >= 28 and width <= 140,
        "message length " .. count .. " keeps a padded bubble within the available width")
end
local stackHeight, offsets = tc.GetBubbleStackLayout({ 12, 24, 10 }, 4, 3)
assert(stackHeight == 60 and offsets[1] == 4 and offsets[2] == 19 and offsets[3] == 46,
    "multiline paragraph heights, inner vertical margins and configured spacing add without overlap")
tc.frame.GetWidth = function() return 350 end
tc.frame.GetHeight = function() return 200 end
assert(tc.AppearanceScale() == 0.90 and tc.AppearanceValue("message") == 11,
    "small windows share one bounded scale factor and retain the minimum readable message size")
local repeatedSize = tc.AppearanceValue("message")
for _ = 1, 50 do assert(tc.AppearanceValue("message") == repeatedSize,
    "automatic scaling never compounds across repeated layout passes") end
tc.SetAppearanceValue("message", 20)
assert(tc.AppearanceReferenceValue("message") == 20 and tc.AppearanceValue("message") == 18,
    "appearance sliders persist reference sizes while automatic scaling is active")
tc.SetAppearanceValue("autoScale", false)
assert(tc.AppearanceValue("message") == 20,
    "manual mode uses the saved reference size directly")
tc.frame = oldFrame
print("OK: native ordering and labels, channel identity, pet battle exclusion, tri-state, per-tab migration and isolation")
