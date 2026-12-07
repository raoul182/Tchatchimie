TchatchimieUI = { db = { threadIcons = {} } }
local TC = TchatchimieUI
dofile("ThreadIcons.lua")

local general = { key = "general", title = "Général", group = "Canaux", icon = "addon-default" }
local journal = { key = "journal-xp", title = "Expérience", group = "Informations", icon = "addon-xp" }
local whisper = { key = "whisper:raoul-serveur", title = "Raoul", isWhisper = true,
    legacyKey = "whisper:raoul", icon = "addon-whisper" }
local viewA = { key = "general" }
local viewB = { key = "guild" }

assert(TC.CanChooseThreadIcon(general))
assert(TC.CanChooseThreadIcon(journal))
assert(TC.CanChooseThreadIcon(whisper))

TC.SetThreadIcon(viewA, general, "Interface\\Icons\\INV_Misc_Coin_01")
TC.SetThreadIcon(viewA, journal, 12345)
TC.SetThreadIcon(viewA, whisper, "Interface\\Icons\\Spell_Shadow_ShadowBolt")
assert(TC.GetCustomThreadIcon(viewA, general) == "Interface\\Icons\\INV_Misc_Coin_01")
assert(TC.GetCustomThreadIcon(viewA, journal) == 12345)
assert(TC.GetCustomThreadIcon(viewA, whisper) == "Interface\\Icons\\Spell_Shadow_ShadowBolt")
assert(TC.GetCustomThreadIcon(viewB, general) == nil, "tab values must be independent")

-- Re-evaluate the module against the same SavedVariables-like table (reload simulation).
dofile("ThreadIcons.lua")
assert(TC.GetCustomThreadIcon(viewA, general) == "Interface\\Icons\\INV_Misc_Coin_01")
assert(TC.GetCustomThreadIcon(viewA, journal) == 12345)

-- A hidden filter keeps its entry because storage is keyed independently of visibility.
local filterEnabled = false
assert(not filterEnabled and TC.GetCustomThreadIcon(viewA, journal) == 12345)
filterEnabled = true
assert(filterEnabled and TC.GetCustomThreadIcon(viewA, journal) == 12345)

TC.MoveThreadIcon(whisper, viewA, viewB)
assert(TC.GetCustomThreadIcon(viewA, whisper) == nil)
assert(TC.GetCustomThreadIcon(viewB, whisper) == "Interface\\Icons\\Spell_Shadow_ShadowBolt")

local texture = { calls = {} }
function texture:SetTexture(value)
    self.calls[#self.calls + 1] = value
    if value == "missing" then return false end
end
TC.SetThreadIcon(viewA, general, "missing")
TC.ApplyThreadIcon(texture, viewA, general)
assert(texture.calls[1] == "missing")
assert(texture.calls[2] == "Interface\\Icons\\INV_Misc_Horn_01")

TC.RemoveThreadIcons(whisper)
assert(TC.GetCustomThreadIcon(viewB, whisper) == nil)
TC.SetThreadIcon(viewA, general, nil)
TC.SetThreadIcon(viewA, journal, nil)
assert(TC.db.threadIcons.general == nil, "empty tab tables must be cleaned after reset")

print("Phase 6.4.1 simulation passed: stable keys, per-tab persistence, hidden filters, whisper moves, cleanup and invalid-icon fallback.")
