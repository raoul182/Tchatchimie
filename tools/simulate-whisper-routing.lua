dofile("tools/simulate-alpha9.lua")

local tc = TchatchimieUI
local units = {}
local groupSize = 0
local groupQueries = {}
local distances = {}
LE_PARTY_CATEGORY_HOME, LE_PARTY_CATEGORY_INSTANCE = 1, 2
GetNormalizedRealmName = function() return "Briseforge" end
GetNumGroupMembers = function() return groupSize end
IsInRaid = function() return groupQueries.raid == true end
function UnitGUID(token) return units[token] and units[token].guid end
function GetUnitName(token)
    local entry = units[token]
    return entry and entry.getUnitName ~= false and entry.name or nil
end
function UnitFullName(token)
    local entry = units[token]
    return entry and entry.first, entry and entry.second
end
function UnitDistanceSquared(token)
    local distance = distances[token]
    if distance ~= nil then return distance, true end
    return nil, false
end
function UnitIsInMyGuild(token) return units[token] and units[token].guild or false end
local groupGUID
C_PartyInfo = { IsGUIDInGroup = function(guid, category)
    return groupGUID ~= nil and guid == groupGUID
        and (category == LE_PARTY_CATEGORY_HOME or category == LE_PARTY_CATEGORY_INSTANCE)
end }
C_FriendList = { GetNumFriends = function() return 0 end }
C_Club = nil
C_BattleNet = nil

local groupTab = tc.GetTabByRole("group")
assert(groupTab and groupTab.key == "group")
tc.filterRoutingActive = true
tc.views.group.filters = tc.views.group.filters or {}
tc.views.group.filters["type:WHISPER"] = true
tc.views.general.filters = tc.views.general.filters or {}
tc.views.general.filters["type:WHISPER"] = true
tc.views.azeroth.filters = tc.views.azeroth.filters or {}
tc.views.azeroth.filters["type:WHISPER"] = true
tc.views.guild.filters = tc.views.guild.filters or {}
tc.views.guild.filters["type:WHISPER"] = true

-- A manually invited outdoor party remains the priority over proximity/guild.
groupSize = 5
units.party3 = { name = "Belaryn Vivetempête", guid = "Player-party", guild = true }
distances.party3 = 0
assert(tc.ChooseWhisperTab("Belaryn Vivetempête", nil) == "group",
    "a nearby group guildmate with a compound Forever name routes to the group role")

-- Exact GUID wins when readable; if the GUID is unavailable, GetUnitName's full
-- first-name/surname display string is compared without treating the surname as realm.
assert(tc.ChooseWhisperTab("BELARYN   Vivetempête", "Player-party") == "group",
    "GUID and whitespace/case normalization preserve group priority")
units.party3.getUnitName = false
units.party3.first, units.party3.second = "Belaryn", "Vivetempête"
assert(tc.ChooseWhisperTab("Belaryn Vivetempête", nil) == "group",
    "UnitFullName's Forever surname fallback is joined as a name component")

-- Party and raid unit tokens are both checked; raid40 is included.
units, distances, groupSize = {}, {}, 40
groupQueries.raid = true
units.raid40 = { name = "Raoul Hautebrume", guid = "Player-raid40" }
assert(tc.ChooseWhisperTab("Raoul Hautebrume", nil) == "group", "raid40 full name is recognized")
units.raid1 = { name = "Alba Sombrelune" }
assert(tc.ChooseWhisperTab("Alba Sombrelune", nil) == "group", "raid1 is recognized")
groupQueries.raid = false
groupSize = 5
units = { party1 = { name = "Lys Briselune" } }
assert(tc.ChooseWhisperTab("Lys Briselune", nil) == "group", "party1 is recognized")
units.party4 = { name = "Mira Luneclaire" }
assert(tc.ChooseWhisperTab("Mira Luneclaire", nil) == "group", "party4 is recognized")

units, groupSize, groupGUID = {}, 0, "Player-guid-only"
assert(tc.ChooseWhisperTab("Name not exposed", groupGUID) == "group",
    "the native GUID membership API is used when unit names are unavailable")
groupGUID = nil

-- The predefined tab role survives a rename, so role-based routing is stable.
local refreshTabs = tc.RefreshTabs
tc.RefreshTabs = function() end
assert(tc.SetTabName(groupTab, "Équipe renommée"))
tc.RefreshTabs = refreshTabs
units, groupSize = { party4 = { name = "Mira Luneclaire" } }, 5
assert(tc.ChooseWhisperTab("Mira Luneclaire", nil) == "group")
assert(tc.GetTabByRole("group").key == "group")

-- A disabled whisper filter prevents choosing that destination; all other
-- priorities still apply among destinations that accept whisper events.
tc.views.group.filters["type:WHISPER"] = false
units, groupSize = { party2 = { name = "Tali Hautebrume" } }, 5
assert(tc.ChooseWhisperTab("Tali Hautebrume", nil) == "general",
    "disabled group whisper filter uses the first eligible configured destination")
tc.views.group.filters["type:WHISPER"] = true

-- Nearby reliable non-members precede guild; guild/contact precedes general.
units, distances, groupSize = {
    target = { name = "Nara Clairvent", guild = true },
}, { target = 900 }, 0
assert(tc.ChooseWhisperTab("Nara Clairvent", nil) == "guild")
units.target.guild = false
distances.target = 25
assert(tc.ChooseWhisperTab("Nara Clairvent", nil) == "azeroth")
distances.target = 900
assert(tc.ChooseWhisperTab("Nara Clairvent", nil) == "general")

-- Existing conversations keep their tab and object identity; no duplicate is
-- made and user state remains unchanged even if the peer later joins the party.
units, distances, groupSize = {}, {}, 0
local existing = tc.GetWhisperThread("Sola Ventclair", "Player-existing", "group")
tc.StoreMessage(tc.views.group, existing.key, { text = "existing private history", own = false,
    conversation = existing.key })
existing.unread = 4
tc.chatDrafts = tc.chatDrafts or {}
tc.chatDrafts[existing.key] = "draft retained"
assert(tc.MoveWhisper(existing, "general", true), "manual placement should persist")
assert(tc.db.whisperTabs["Player-existing"] == "general")
units.party1 = { name = "Sola Ventclair", guid = "Player-existing" }
groupSize = 5
assert(tc.GetWhisperThread("Sola Ventclair", "Player-existing") == existing)
assert(existing.view == tc.views.general and existing.unread == 4
    and tc.chatDrafts[existing.key] == "draft retained")
assert(tc.views.general.messages[#tc.views.general.messages].text == "existing private history")
local copies = 0
for _, view in pairs(tc.views) do if view.byKey[existing.key] then copies = copies + 1 end end
assert(copies == 1, "an existing whisper remains unique")

local routing = tc.GetWhisperRoutingSettings()
assert(routing.autoRerouteExisting == false, "automatic rerouting of existing conversations defaults off")
assert(table.concat(routing.priority, ",") == "group,nearby,guild,other", "default priority is stable")
local custom = { key = "whisper-custom", title = "Privé personnalisé", role = nil, color = { 0.4, 0.8, 0.9 } }
tc.tabs[#tc.tabs + 1] = custom
tc.views[custom.key] = { key = custom.key, role = nil, title = custom.title,
    threads = {}, byKey = {}, messages = {}, filters = { ["type:WHISPER"] = true } }
routing.destinations.group = custom.key
units = { party1 = { name = "Tessa Voilebrune" }, target = { name = "Tessa Voilebrune", guild = true } }
groupSize, distances = 5, { target = 900 }
assert(tc.ChooseWhisperTab("Tessa Voilebrune") == custom.key,
    "a configured custom tab is an eligible destination")
routing.priority = { "guild", "group", "nearby", "other" }
assert(tc.ChooseWhisperTab("Tessa Voilebrune") == "guild",
    "reordered priorities decide cases matching multiple categories")
routing.priority = { "group", "nearby", "guild", "other" }
routing.destinations.group = "missing-tab"
assert(tc.ChooseWhisperTab("Tessa Voilebrune") == "group",
    "an unavailable custom destination falls back to the predefined role")

-- Manual moves beat the opt-in automatic rerouter; clearing that override
-- returns the same conversation and history to the currently matched tab.
routing.autoRerouteExisting = true
units = { party1 = { name = "Sola Ventclair", guid = "Player-existing" } }
groupSize, distances = 5, {}
tc.RerouteWhisper(existing)
assert(existing.view == tc.views.general and existing.manualWhisperRoute,
    "automatic routing never overrides a manual move")
tc.MoveWhisper(existing, "general", false, false)
assert(not existing.manualWhisperRoute)
tc.RerouteWhisper(existing)
assert(existing.view == tc.views.group and existing.unread == 4
    and tc.chatDrafts[existing.key] == "draft retained",
    "resetting to automatic routing moves the same thread while keeping unread state and draft")
local existingCopies = 0
for _, view in pairs(tc.views) do if view.byKey[existing.key] then existingCopies = existingCopies + 1 end end
assert(existingCopies == 1 and #tc.views.group.messages == 1,
    "automatic rerouting must preserve one conversation and one shared history")

tc.db.whisperTabs = { ["Player-old-manual"] = "general" }
local legacyManual = tc.GetWhisperThread("Ancien Choix", "Player-old-manual")
assert(legacyManual.manualWhisperRoute and legacyManual.view == tc.views.general,
    "pre-alpha17 saved manual destinations migrate as manual overrides")
tc.MoveWhisper(legacyManual, "general", false, false)
assert(not legacyManual.manualWhisperRoute and tc.db.whisperTabs["Player-old-manual"] == nil,
    "resetting to automatic routing removes legacy saved manual destinations")

for _, tab in ipairs(tc.tabs) do
    tc.views[tab.key].filters = tc.views[tab.key].filters or {}
    tc.views[tab.key].filters["type:WHISPER"] = false
end
assert(tc.ChooseWhisperTab("Sans Destination") == "__recovery",
    "no compatible whisper filter routes to the explicit recovery queue")
local recovery = tc.GetWhisperThread("Sans Destination", "Player-recovery")
assert(recovery.view == tc.GetWhisperRecoveryView() and tc.IsThreadEnabled(recovery.view, recovery),
    "recovery conversations remain readable and can later be assigned manually")

-- Old normalized names and saved routing aliases remain resolvable.
assert(tc.WhisperNameKey("Sola Ventclair-Briseforge") == "sola ventclair")
assert(tc.WhisperNameKey("Sola Ventclair") == "sola ventclair")
print("OK: Forever compound names, party/raid unit identity, dynamic roles, filters, priority and existing-thread preservation")
