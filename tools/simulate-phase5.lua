dofile("tools/simulate-alpha10.lua")
local tc = TchatchimieUI
assert(tc.PlainChatText("x |cff00ff00|Hitem:123:4|h[Item]|h|r |A:icon:4:4|a|Ttex:4|t |n||c hello") ==
    "x [Item]  \n|c hello")
assert(tc.PlainChatText("|Khidden|k") == "")
function issecretvalue(value) return value == "secret" end
assert(tc.PlainChatText("secret") == nil)
local view = tc.views.general
local peer = tc.GetWhisperThread("Player-LocalRealm")
view.messages = {
    { threadKey = "general", author = "A", time = "10:20", text = "one" },
    { threadKey = peer.key, author = "B", time = "10:21", text = "two" },
    { threadKey = "general", text = "secret" },
    { threadKey = "general", time = "10:22", text = "three" },
}
assert(tc.GetConversationCopy(view) == "[10:20] A : one\n[10:22] three")
assert(tc.GetConversationCopy(view, peer) == "[10:21] B : two")

local actor = { author = "Name-OtherRealm", authorGUID = "Player-99" }
tc.playerLinkContext[actor] = { 17, "SAY", 0 }
local nativeArgs
function GetPlayerLink(...) nativeArgs = {...}; return "|Hplayer:Name-OtherRealm:17:SAY:0|h[Name]|h" end
local text = tc.PlayerNameLink(actor, "|cff112233Name|r")
assert(nativeArgs[1] == actor.author and nativeArgs[2] == "|cff112233Name|r")
assert(nativeArgs[3] == 17 and nativeArgs[4] == "SAY" and nativeArgs[5] == 0)
tc.playerLinkContext[actor] = nil
tc.PlayerNameLink(actor, "Name")
assert(nativeArgs[3] == nil)
local scripts = {}
local widget = { SetHyperlinksEnabled = function() end,
    SetScript = function(_, name, callback) scripts[name] = callback end }
local captured
DEFAULT_CHAT_FRAME = { OnHyperlinkClick = function(_, ...) captured = {...} end }
local playerMenu = {}
MenuUtil = { CreateContextMenu = function(owner, build)
    build(owner, { CreateButton = function(_, label, callback) playerMenu[label] = callback end })
end }
tc.ShowCopyText = function(name) playerMenu.copied = name end
local primary
tc.IsBlizzardChatMasked = function() return true end
tc.FocusPlayerWhisper = function(name, guid) primary = { name, guid }; return true end
local shift, ctrl = false, false
function IsModifiedClick(action)
    if not action then return shift or ctrl end
    return (action == "CHATLINK" and shift) or (action == "DRESSUP" and ctrl)
end
function StaticPopup_Visible() return nil end
function StaticPopup_Show(dialog, name) playerMenu.ignored = { dialog, name } end
tc.EnableMessageLinks(widget, text, actor)
scripts.OnHyperlinkClick(widget, "player:Name-OtherRealm:17:SAY:0", text, "RightButton")
assert(captured == nil and playerMenu["Copier le nom de personnage"], "player context stays inside Tchatchimie")
playerMenu["Copier le nom de personnage"]()
assert(playerMenu.copied == "Name-OtherRealm")
shift = true
scripts.OnHyperlinkClick(widget, "player:Name-OtherRealm:17:SAY:0", text, "RightButton")
assert(captured[1] == "player:Name-OtherRealm:17:SAY:0" and captured[3] == "RightButton",
    "modified clicks must retain Blizzard hyperlink routing")
shift = false
scripts.OnHyperlinkClick(widget, "player:Name-OtherRealm:17:SAY:0", text, "LeftButton")
assert(primary[1] == actor.author and primary[2] == actor.authorGUID)

local draft, inserted = "draft ", nil
tc.editBox = {
    IsVisible = function() return true end,
    HasFocus = function() return true end,
    GetText = function() return draft end,
    GetMaxBytes = function() return 0 end,
    Insert = function(_, value) inserted = value; draft = draft .. value end,
}
shift = true
scripts.OnHyperlinkClick(widget, "player:Name-OtherRealm:17:SAY:0", text, "LeftButton")
assert(draft == "draft Name-OtherRealm")
local item = "|cffffffff|Hitem:123:4|h[Item]|h|r"
tc.EnableMessageLinks(widget, item)
ctrl = true
scripts.OnHyperlinkClick(widget, "item:123:4", item, "LeftButton")
assert(captured[1] == "item:123:4" and inserted == actor.author)
ctrl = false
MacroFrameText = { HasFocus = function() return true end }
scripts.OnHyperlinkClick(widget, "item:123:4", item, "LeftButton")
assert(inserted == actor.author)
MacroFrameText = nil
scripts.OnHyperlinkClick(widget, "item:123:4", item, "LeftButton")
assert(inserted == item and draft == "draft Name-OtherRealm" .. item)

local native, sent = "", nil
function GetTime() return 1 end
DEFAULT_CHAT_FRAME.editBox = {
    HasFocus = function() return false end, IsShown = function() return false end,
    GetText = function() return native end, SetText = function(_, text) native = text end,
    GetChatType = function() return "SAY" end, GetStickyType = function() return "SAY" end,
    GetTellTarget = function() return nil end, GetAttribute = function() return nil end,
    SetChatType = function() end, SetStickyType = function() end, SetTellTarget = function() end,
    SetChannelTarget = function() end, SetShown = function() end, UpdateHeader = function() end,
    SendText = function() assert(native == "/addoncommand arg") end,
}
C_ChatInfo = { SendChatMessage = function(text) sent = text end }
assert(tc.SendChatDraft("/addoncommand arg", nil, function() end))
assert(native == "" and sent == nil)
assert(tc.SendChatDraft("hello", {kind = "SAY"}, function() end))
assert(sent == "hello")
C_ChatInfo.SendChatMessage = function() error("simulated failure") end
assert(not tc.SendChatDraft("failed", {kind = "SAY"}, function() end))
print("OK: plain copy, privacy, filtering, identity, native actions, link insertion and send dispatch")
