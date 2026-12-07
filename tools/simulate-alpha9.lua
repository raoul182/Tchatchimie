local frames = {}
function CreateFrame()
    local frame = { events = {}, scripts = {} }
    function frame:RegisterEvent(event) self.events[event] = true end
    function frame:SetScript(name, callback) self.scripts[name] = callback end
    frames[#frames + 1] = frame
    return frame
end
SlashCmdList = {}
StaticPopupDialogs = {}
date = os.date
function GetNormalizedRealmName() return "LocalRealm" end
function UnitFullName(token) if token == "player" then return "Self", "LocalRealm" end end
function UnitGUID(token) if token == "player" then return "Player-self" end end
local function loadModules()
    for file in io.lines("Tchatchimie.toc") do
        if file:match("^[%w]+%.lua$") then assert(loadfile(file))("Tchatchimie") end
    end
    local tc = TchatchimieUI
    tc.db = TchatchimieV3DB or {}
    return tc
end

local tc = loadModules()
TchatchimieV3DB = tc.db
tc.db.detachedInteractions = { whisper = { openAutomatically = false, notifySound = false } }
local view = tc.views.general
local regular = view.byKey.general
local whisper = tc.GetWhisperThread("Friend", "Player-1")
local visible = false
tc.frame = {
    IsVisible = function() return visible end, IsShown = function() return visible end,
    Show = function() visible = true end, Hide = function() visible = false end,
}
tc.activeView = view
local listener
for _, frame in ipairs(frames) do
    if frame.events.CHAT_MSG_WHISPER then listener = frame end
end
local detachedNotices = {}
tc.NotifyDetachedMessage = function(kind, item, message)
    detachedNotices[#detachedNotices + 1] = { kind = kind, item = item, message = message }
end
local function receive(event, body, sender, id, guid, channel)
    listener.scripts.OnEvent(listener, event, body, sender, nil, nil, nil, nil, nil, nil, channel, nil, id, guid)
end

receive("CHAT_MSG_CHANNEL", "hidden", "Friend", 1, "Player-1", "unknown")
receive("CHAT_MSG_CHANNEL", "hidden", "Friend", 1, "Player-1", "unknown")
receive("CHAT_MSG_CHANNEL", "mine", "Self", 2, "Player-self", "unknown")
receive("CHAT_MSG_WHISPER", "incoming", "Friend-LocalRealm", 3, "Player-1")
receive("CHAT_MSG_WHISPER_INFORM", "outgoing", "Friend", 4, "Player-self")
assert(#detachedNotices == 1 and detachedNotices[1].kind == "whisper"
    and detachedNotices[1].item == whisper and detachedNotices[1].message.text == "incoming",
    "only a real incoming whisper should trigger detached-window notification")
assert(#view.messages == 4 and regular.unread == 1 and whisper.unread == 1)
assert(not visible and tc.activeThread == nil and tc.GetTabUnread(view) == 2)
tc.SetThreadSetting(view, whisper, "countUnread", false)
assert(tc.GetTabUnread(view) == 1 and whisper.unread == 1)
assert(tc.Open() and regular.unread == nil and whisper.unread == 1)
receive("CHAT_MSG_CHANNEL", "seen", "Friend", 5, "Player-1", "unknown")
assert(regular.unread == nil and whisper.unread == 1)
tc.activeThread = whisper.key
tc.MarkCurrentConversationRead()
assert(whisper.unread == nil)
receive("CHAT_MSG_WHISPER", "seen", "Friend", 6, "Player-1")
receive("CHAT_MSG_CHANNEL", "unseen", "Friend", 7, "Player-1", "unknown")
assert(whisper.unread == nil and regular.unread == 1)
tc.Close()
receive("CHAT_MSG_WHISPER", "closed", "Friend", 8, "Player-1")
assert(whisper.unread == 1 and not visible and tc.activeThread == whisper.key)
assert(tc.MoveWhisper(whisper, "guild", true))
assert(tc.GetTabUnread(view) == 1 and tc.GetTabUnread(tc.views.guild) == 0 and whisper.unread == 1)
tc.SetThreadSetting(tc.views.guild, whisper, "countUnread", true)
assert(tc.GetTabUnread(tc.views.guild) == 1)
tc.SaveSessionHistory()
tc = loadModules()
tc.RestoreSessionHistory(true)
assert(tc.GetTabUnread(tc.views.guild) == 1 and tc.GetTabUnread(tc.views.general) == 1)
assert(#tc.views.guild.messages == 4 and #tc.views.general.messages == 4)
tc.SaveSessionHistory()
tc = loadModules()
tc.RestoreSessionHistory(false)
assert(tc.GetTabUnread(tc.views.guild) == 0 and #tc.views.general.messages == 0)

local x, y, held = 100, 100, false
function GetCursorPosition() return x, y end
function IsMouseButtonDown() return held end
UIParent = {
    GetEffectiveScale = function() return 2 end,
    GetWidth = function() return 800 end,
    GetHeight = function() return 600 end,
}
local left, bottom = 20, 30
local window = {
    GetLeft = function() return left end, GetBottom = function() return bottom end,
    GetWidth = function() return 350 end, GetHeight = function() return 200 end,
    ClearAllPoints = function() end,
    SetPoint = function(_, _, _, _, a, b) left, bottom = a, b end,
}
local logo = CreateFrame()
function logo:IsMouseOver() return true end
local clicks, saves = 0, 0
tc.Toggle = function() clicks = clicks + 1 end
tc.locked = true
tc.AttachMedallionDrag(logo, window, function() saves = saves + 1 end)
logo.scripts.OnMouseDown(logo, "LeftButton")
x = 103
logo.scripts.OnMouseUp(logo, "LeftButton")
assert(clicks == 1 and saves == 0 and not logo.scripts.OnUpdate)
logo.scripts.OnMouseDown(logo, "LeftButton")
held = true
x, y = 143, 140
logo.scripts.OnUpdate()
logo.scripts.OnMouseUp(logo, "LeftButton")
assert(clicks == 1 and saves == 1 and left == 40 and bottom == 50 and not logo.scripts.OnUpdate)
logo.scripts.OnMouseDown(logo, "LeftButton")
x, y = -1000, -1000
logo.scripts.OnUpdate()
held = false
logo.scripts.OnUpdate()
assert(clicks == 1 and saves == 2 and left == 0 and bottom == 0 and not logo.scripts.OnUpdate)

local link = "|cffffffff|Hitem:123:2|h[Objet]|h|r"
assert(tc.IsStandaloneChatLink(link))
local widget = CreateFrame()
local clicked
C_Timer = { After = function(_, callback) callback() end }
function widget:SetHyperlinksEnabled(enabled) assert(enabled) end
DEFAULT_CHAT_FRAME = { OnHyperlinkClick = function(_, ...) clicked = {...} end }
function IsModifiedClick() return false end
tc.EnableMessageLinks(widget, link)
widget.scripts.OnHyperlinkClick(widget, "item:123:2", link, "RightButton")
assert(clicked[1] == "item:123:2" and clicked[2] == link and clicked[3] == "RightButton")

local playerActions, playerButtons = {}, {}
MenuUtil = { CreateContextMenu = function(owner, build)
    assert(owner == widget)
    build(owner, { CreateButton = function(_, label, callback)
        playerButtons[label] = callback
    end })
end }
C_PartyInfo = { InviteUnit = function(name) playerActions.invite = name end }
function StaticPopup_Show(dialog, name) playerActions.ignore = { dialog, name } end
tc.FocusPlayerWhisper = function(name) playerActions.whisper = name; return true end
tc.ShowCopyText = function(name) playerActions.copy = name end
local playerLink = "|Hplayer:Raoul-Briseforge:12:GUILD|h[Raoul]|h"
tc.EnableMessageLinks(widget, playerLink)
widget.scripts.OnHyperlinkClick(widget, "player:Raoul-Briseforge:12:GUILD", playerLink, "RightButton")
assert(clicked[1] == "item:123:2", "player right-click must not enter the native protected copy route")
assert(playerButtons["Chuchoter"] and playerButtons["Inviter"] and playerButtons["Ignorer"]
    and playerButtons["Copier le nom de personnage"], "the local player menu should preserve the four requested actions")
playerButtons["Chuchoter"]()
playerButtons["Inviter"]()
playerButtons["Ignorer"]()
playerButtons["Copier le nom de personnage"]()
assert(playerActions.whisper == "Raoul-Briseforge")
assert(playerActions.invite == "Raoul-Briseforge")
assert(playerActions.ignore[1] == "ADD_IGNORE" and playerActions.ignore[2] == "Raoul-Briseforge")
assert(playerActions.copy == "Raoul-Briseforge", "copy must use the plain full character name")

local focusOverride
ChatFrameUtil = {
    ForEachChatFrame = function() end,
    GetChatFocusOverride = function() return focusOverride end,
    SetChatFocusOverride = function(value) focusOverride = value end,
    ClearChatFocusOverride = function() focusOverride = nil end,
}
function hooksecurefunc() end
DEFAULT_CHAT_FRAME.editBox = { SendText = function() end }
local focus = false
tc.frame = {
    IsVisible = function() return visible end, IsShown = function() return visible end,
    Show = function() visible = true end, Hide = function() visible = false end,
}
tc.activeView = tc.views.general
tc.editBox = { SetFocus = function() focus = true end, ClearFocus = function() focus = false end }
assert(tc.Open() and tc.ShowBlizzardChat(false) and focusOverride)
local worldClick
for _, frame in ipairs(frames) do
    if frame.events.GLOBAL_MOUSE_DOWN then worldClick = frame.scripts.OnEvent end
end
WorldFrame = {}
function GetMouseFoci() return { WorldFrame } end
worldClick(nil, nil, "RightButton")
assert(visible and focusOverride, "a world right-click must not close Tchatchimie")
worldClick(nil, nil, "LeftButton")
assert(not visible and not focus)
focusOverride:SetFocus()
assert(visible and focus)
SlashCmdList.TCHATCHIMIEBLIZZARD()
assert(not focusOverride and visible)
print("OK: load order, counters, reload, medallion, native links, world clicks and focus")
