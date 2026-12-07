dofile("tools/simulate-phase642.lua")

local tc = TchatchimieUI
tc.db.detachedInteractions = nil
tc.filterRoutingActive = false
local frames, registeredEvents = {}, {}
local function widget()
    local object = { scripts = {}, events = {}, width = 300, height = 80, shown = false,
        left = 60, bottom = 60, text = "", focused = false }
    function object:SetScript(key, value) self.scripts[key] = value end
    function object:RegisterEvent(event) self.events[event] = true; registeredEvents[event] = true end
    function object:CreateTexture() return widget() end
    function object:CreateFontString() return widget() end
    function object:GetFrameLevel() return 1 end
    function object:GetWidth() return self.width end
    function object:GetHeight() return self.height end
    function object:SetWidth(value) self.width = value; if self.scripts.OnSizeChanged then self.scripts.OnSizeChanged(self) end end
    function object:SetHeight(value) self.height = value; if self.scripts.OnSizeChanged then self.scripts.OnSizeChanged(self) end end
    function object:SetSize(width, height) self.width, self.height = width, height; if self.scripts.OnSizeChanged then self.scripts.OnSizeChanged(self) end end
    function object:GetLeft() return self.left end
    function object:GetBottom() return self.bottom end
    function object:SetPoint(_, _, _, x, y) if type(x) == "number" then self.left = x end; if type(y) == "number" then self.bottom = y end end
    function object:Show() self.shown = true; if self.scripts.OnShow then self.scripts.OnShow(self) end end
    function object:Hide() self.shown = false; if self.scripts.OnHide then self.scripts.OnHide(self) end end
    function object:SetShown(value) if value then self:Show() else self:Hide() end end
    function object:IsShown() return self.shown end
    function object:IsVisible() return self.shown end
    function object:SetText(value) self.text = value or ""; if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end end
    function object:GetText() return self.text end
    function object:HasFocus() return self.focused end
    function object:SetFocus() self.focused = true end
    function object:ClearFocus() self.focused = false end
    function object:SetParent(parent) self.parent = parent end
    frames[#frames + 1] = object
    return setmetatable(object, { __index = function(_, key)
        if key:match("^[A-Z]") then return function() end end
    end })
end

CreateFrame = widget
UIParent = widget(); UIParent:SetSize(1280, 800); UIParent.shown = true
tc.MakeText = widget
tc.MakeLine = widget
tc.MakeButton = function(_, text)
    local button = widget()
    button.label = widget(); button.label:SetText(text or "")
    return button
end
tc.ApplyBackdrop, tc.SetPanelColor, tc.SetPanelBorderColor = function() end, function() end, function() end
tc.AppearanceValue = function() return 14 end
tc.OnChatMessage, tc.RefreshUnread = nil, nil
tc.detachedWindows = {}
tc.detachedWindowsById = tc.detachedWindows
for key in pairs(tc.chatDrafts) do tc.chatDrafts[key] = nil end
tc.draftEditors = {}

local function conversation(parent, width, height, view, color, item, options)
    local scroll = widget()
    scroll.owner, scroll.item, scroll.options = view, item, options
    scroll.rendered, scroll.testVisible, scroll.latest = 0, false, true
    function scroll:Reflow(nextWidth) self.width = nextWidth end
    function scroll:RememberPosition() self.remembered = true end
    function scroll:AppendMessages()
        self.appendCalls = (self.appendCalls or 0) + 1
        local count = #self.owner.messages
        if count > self.rendered then
            self.rendered = count
            if self.testVisible and self.latest and self.options.onRead then self.options.onRead(self.owner, self.item) end
        end
    end
    function scroll:Present(markRead)
        if markRead and self.latest and self.options.onRead then
            self.options.onRead(self.owner, self.item)
        end
    end
    return scroll
end
tc.BuildConversation = conversation
tc.CreateComposer = function(parent, view, item, options)
    local composer = widget()
    composer.view, composer.item, composer.options = view, item, options
    function composer:Layout(width, height) self.width, self.height = width, height end
    return composer
end

local function fixture(kind, key, title, opts)
    local view = { key = "simulation-" .. key, role = nil, title = "Simulation", color = { 0.7, 0.5, 0.3 },
        threads = {}, byKey = {}, messages = {}, filters = {}, isDetachedSimulation = true }
    local item = { key = key, title = title, view = view, unread = 2, isWhisper = opts and opts.whisper,
        isBattleNet = opts and opts.battlenet, icon = "simulation-icon", target = title, guid = "Player-" .. key }
    view.byKey[key], view.threads[1] = item, item
    return view, item
end

local realHistoryCount = 0
for _, view in pairs(tc.views) do realHistoryCount = realHistoryCount + #view.messages end

local whisperView, whisper = fixture("whisper", "whisper:friend", "Friend", { whisper = true })
local id = tc.GetDetachedWindowID("whisper", whisper)
local first = tc.OpenDetachedWindow("whisper", whisper, whisperView, { simulation = true })
assert(first and first.id == id and first.state == "reduced")
assert(first.item.unread == 2, "reduced windows must not mark conversations as read")
assert(tc.OpenDetachedWindow("whisper", whisper, whisperView, { simulation = true }) == first,
    "a conversation may only have one detached window")
tc.SetDetachedWindowState(id, "expanded")
assert(first.state == "expanded" and whisper.unread == nil, "expanding at the latest message should share read state")
whisper.unread = 4
tc.OnDetachedUnreadChanged(whisperView, whisper)
assert(first.unread.text == "4")

local battlenetView, battlenet = fixture("battlenet", "bnet:contact", "BattleNet Friend", { whisper = true, battlenet = true })
local emoteView, emote = fixture("emote", "emote:target", "Targeted player", {})
local second = tc.OpenDetachedWindow("battlenet", battlenet, battlenetView, { simulation = true })
local third = tc.OpenDetachedWindow("emote", emote, emoteView, { simulation = true, state = "expanded" })
assert(second and second.state == "reduced" and third and third.state == "expanded")
assert(second.id ~= third.id and first.id ~= second.id)
assert(tc.GetDetachedSettings("whisper").openAutomatically
    and tc.GetDetachedSettings("whisper").allowInCombat
    and tc.GetDetachedSettings("whisper").notifySound
    and tc.GetDetachedSettings("whisper").startReduced)
assert(tc.GetDetachedSettings("battlenet").startReduced and tc.GetDetachedSettings("emote").startReduced)
assert(tc.GetDetachedSettings("whisper").soundKey ~= tc.GetDetachedSettings("battlenet").soundKey
    and tc.GetDetachedSettings("battlenet").soundKey ~= tc.GetDetachedSettings("emote").soundKey)
assert(first.color[1] == 1 and first.color[2] == 0.502 and first.color[3] == 1)
assert(second.color[2] == 1 and third.color[1] == 1 and third.compose.options.readOnly)
SOUNDKIT = { IG_MAINMENU_OPEN = 1, IG_CHARACTER_INFO_TAB = 2, IG_ABILITY_PAGE_TURN = 3 }
MenuUtil = { CreateContextMenu = function(owner, build)
    local menu = { entries = {} }
    function menu:CreateTitle(label) self.entries[#self.entries + 1] = { type = "title", label = label } end
    function menu:CreateButton(label, callback) self.entries[#self.entries + 1] = { type = "button", label = label, callback = callback } end
    function menu:CreateCheckbox(label, getter, setter) self.entries[#self.entries + 1] = { type = "check", label = label, get = getter, set = setter } end
    function menu:CreateRadio(label, getter, setter) self.entries[#self.entries + 1] = { type = "radio", label = label, get = getter, set = setter } end
    build(owner, menu)
    MenuUtil.lastMenu = menu
    return menu
end }
first.gear.scripts.OnClick(first.gear)
local checks, radios, pageSound = 0, 0, nil
for _, entry in ipairs(MenuUtil.lastMenu and MenuUtil.lastMenu.entries or {}) do
    if entry.type == "check" then checks = checks + 1 end
    if entry.type == "radio" then radios = radios + 1; if entry.label == "Page de grimoire" then pageSound = entry end end
end
assert(checks == 4 and radios == 3 and pageSound, "gear menu must expose behavior toggles and three available native sounds")
pageSound.set()
assert(tc.GetDetachedSettings("whisper").soundKey == "IG_ABILITY_PAGE_TURN")
first.geometry.x, first.geometry.y = 5000, 5000
UIParent:SetSize(800, 600)
first.frame.scripts.OnEvent(first.frame, "DISPLAY_SIZE_CHANGED")
assert(first.geometry.x <= 800 - first.geometry.width and first.geometry.y <= 600 - 38,
    "resolution changes must keep detached windows reachable")
UIParent:SetSize(1280, 800)

local oldGuid = whisper.guid
local stableId = tc.GetDetachedWindowID("whisper", whisper)
whisper.guid = "Player-friend-after-reload"
assert(tc.GetDetachedWindowID("whisper", whisper) == stableId, "stable conversation IDs must not change when a GUID becomes available")
whisper.guid = oldGuid

local draftA, draftB = widget(), widget()
tc.draftEditors[whisper.key] = setmetatable({ [draftA] = true, [draftB] = true }, { __mode = "k" })
tc.SetChatDraft(whisper.key, "shared draft", draftA)
assert(tc.chatDrafts[whisper.key] == "shared draft" and draftB.text == "shared draft")

local beforeStore = #whisperView.messages
tc.StoreMessage(whisperView, whisper.key, { text = "one shared message", own = false, conversation = whisper.key })
assert(#whisperView.messages == beforeStore + 1 and first.scroll.rendered == #whisperView.messages,
    "the detached presentation must reference the one shared history entry")
local storedReference = whisperView.messages[#whisperView.messages]
assert(first.scroll.item == whisper and storedReference.threadKey == whisper.key)

local movedView = { key = "simulation-moved", role = nil, title = "Moved", color = { 0.4, 0.7, 0.3 },
    threads = { whisper }, byKey = { [whisper.key] = whisper }, messages = {}, filters = {}, isDetachedSimulation = true }
tc.views[movedView.key] = movedView
assert(tc.MoveWhisper(whisper, movedView.key, true))
assert(first.view == movedView and first.item == whisper and first.scroll.owner == movedView,
    "moving a private conversation must rebind the same window and shared history")
assert(#whisperView.messages == 0 and movedView.messages[1] == storedReference)

local sounds = 0
PlaySound = function() sounds = sounds + 1 end
assert(tc.PreviewDetachedSound("whisper") and sounds == 1,
    "selected native sounds should be previewable")
sounds = 0
local notice = { sequence = 9001 }
local opened = tc.NotifyDetachedMessage("whisper", whisper, notice, { simulation = true })
assert(opened == first and first.state == "expanded", "a message must not reduce an already expanded window")
tc.NotifyDetachedMessage("whisper", whisper, notice, { simulation = true })
assert(sounds == 1, "one message may not trigger the same sound twice")
local reducedNotice = { sequence = 9002 }
local secondPosition = { second.frame:GetLeft(), second.frame:GetBottom() }
tc.NotifyDetachedMessage("battlenet", battlenet, reducedNotice, { simulation = true })
assert(second.state == "reduced", "new messages must not expand a reduced window")
assert(second.frame:GetLeft() == secondPosition[1] and second.frame:GetBottom() == secondPosition[2],
    "receiving a message must not reposition an already open window")

tc.SetDetachedWindowState(third.id, "closed")
tc.GetDetachedSettings("emote").openAutomatically = false
local closedNotice = { sequence = 9003 }
tc.NotifyDetachedMessage("emote", emote, closedNotice, { simulation = true })
assert(tc.GetDetachedWindow(third.id).state == "closed", "disabled auto-open must leave a closed conversation closed")
tc.GetDetachedSettings("emote").openAutomatically = true
tc.GetDetachedSettings("emote").allowInCombat = false
InCombatLockdown = function() return true end
tc.NotifyDetachedMessage("emote", emote, { sequence = 9004 }, { simulation = true })
assert(tc.GetDetachedWindow(third.id).state == "closed", "combat restriction must prevent automatic opening when configured")
InCombatLockdown = nil

tc.SetDetachedWindowState(id, "closed")
tc.GetDetachedSettings("whisper").startReduced = true
local reopened = tc.NotifyDetachedMessage("whisper", whisper, { sequence = 9005 }, { simulation = true })
assert(reopened == first and first.state == "reduced",
    "an incoming whisper reopens a closed detached window in reduced mode")
assert(first.unread.text == tostring(whisper.unread or 0),
    "the reduced window mirrors the shared unread counter")

assert(tc.DeleteWhisper(whisper))
assert(tc.GetDetachedWindow(id) == nil and whisper.view == nil and #movedView.messages == 0,
    "conversation deletion must close and clean the detached window and stored history")
tc.views[movedView.key] = nil
tc.SetDetachedWindowState(second.id, "closed")
assert(second.state == "closed" and battlenet.unread == 2)

for event in pairs(registeredEvents) do assert(not event:match("^CHAT_MSG_") and event ~= "PLAYER_REGEN_DISABLED") end
local beforeDemo = 0
for _, view in pairs(tc.views) do beforeDemo = beforeDemo + #view.messages end
SlashCmdList.TCHATCHIMIEDETACHEDTEST()
for _, kind in ipairs({ "whisper", "battlenet", "emote" }) do
    local view = tc.detachedSimulationViews[kind]
    local demoItem = view.byKey[kind == "whisper" and "demo:whisper"
        or (kind == "battlenet" and "demo:battlenet" or "demo:emote")]
    local demoWindow = tc.GetDetachedWindow(kind, demoItem)
    assert(demoWindow and demoWindow.simulation and demoWindow.compose.options.readOnly)
    assert(#view.messages == 3 and demoWindow.view == view)
end
local afterHistoryCount = 0
for _, view in pairs(tc.views) do afterHistoryCount = afterHistoryCount + #view.messages end
assert(afterHistoryCount == realHistoryCount and afterHistoryCount == beforeDemo,
    "simulation messages must not enter any real tab history")

local function assertNoOverlap(records, label)
    for i = 1, #records do
        local a = records[i]
        for j = i + 1, #records do
            local b = records[j]
            local separate = a.frame:GetLeft() + a.frame:GetWidth() + 4 <= b.frame:GetLeft()
                or b.frame:GetLeft() + b.frame:GetWidth() + 4 <= a.frame:GetLeft()
                or a.frame:GetBottom() + a.frame:GetHeight() + 4 <= b.frame:GetBottom()
                or b.frame:GetBottom() + b.frame:GetHeight() + 4 <= a.frame:GetBottom()
            assert(separate, label .. ": detached windows overlap")
        end
    end
end

local function exercisePile(count, state, width, height)
    UIParent:SetSize(width, height)
    local records = {}
    for i = 1, count do
        local view, item = fixture("whisper", "pile-" .. state .. "-" .. count .. "-" .. i,
            "Pile " .. i, { whisper = true })
        records[i] = tc.OpenDetachedWindow("whisper", item, view, { simulation = true, state = state })
        assert(records[i] and records[i].state == state, "pile windows must enter their requested state")
        assertNoOverlap(records, count .. " " .. state .. " " .. i)
    end
    for _, record in ipairs(records) do tc.SetDetachedWindowState(record.id, "closed") end
end

local function assertDemoCount(expected)
    local records = {}
    for _, record in pairs(tc.detachedWindows) do
        local key = record.simulation and record.item and record.item.key
        if record.state ~= "closed" and type(key) == "string" and key:match("^demo:") then
            records[#records + 1] = record
        end
    end
    assert(#records == expected, "demo command should leave exactly " .. expected .. " visible test windows")
    assertNoOverlap(records, "in-game demo count " .. expected)
    local reduced, expanded = 0, 0
    for _, record in ipairs(records) do
        if record.state == "reduced" then reduced = reduced + 1 else expanded = expanded + 1 end
    end
    assert(reduced > 0 and expanded > 0, "demo set must include both reduced and expanded windows")
end

assertDemoCount(3)
SlashCmdList.TCHATCHIMIEDETACHEDTEST("5")
assertDemoCount(5)
SlashCmdList.TCHATCHIMIEDETACHEDTEST("10")
assertDemoCount(10)
SlashCmdList.TCHATCHIMIEDETACHEDTEST("3")
assertDemoCount(3)

for _, count in ipairs({ 3, 5, 10 }) do
    exercisePile(count, "reduced", 1280, 800)
    exercisePile(count, "expanded", 1920, 1080)
end

UIParent:SetSize(1920, 1080)
local transitionRecords = {}
for i = 1, 10 do
    local view, item = fixture("whisper", "pile-transition-" .. i, "Transition " .. i, { whisper = true })
    transitionRecords[i] = tc.OpenDetachedWindow("whisper", item, view,
        { simulation = true, state = "reduced" })
end
assertNoOverlap(transitionRecords, "ten reduced")
for index, record in ipairs(transitionRecords) do
    local expanded = tc.SetDetachedWindowState(record.id, "expanded")
    assert(expanded, "an available slot must allow expansion #" .. index)
    assertNoOverlap(transitionRecords, "ten expanded transitions")
end
for _, record in ipairs(transitionRecords) do
    assert(tc.SetDetachedWindowState(record.id, "reduced"), "an expanded window must reduce without overlap")
    assertNoOverlap(transitionRecords, "ten reduced transitions")
end
for _, record in ipairs(transitionRecords) do tc.SetDetachedWindowState(record.id, "closed") end

local manualView, manualItem = fixture("whisper", "manual-placement", "Manual placement", { whisper = true })
local manualWindow = tc.OpenDetachedWindow("whisper", manualItem, manualView,
    { simulation = true, state = "expanded" })
manualWindow.geometry.x, manualWindow.geometry.y = 40, 520
manualWindow.geometry.positionManaged = false
manualWindow.frame:ClearAllPoints()
manualWindow.frame:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 40, 520)
tc.SetDetachedWindowState(manualWindow.id, "reduced")
tc.SetDetachedWindowState(manualWindow.id, "expanded")
assert(manualWindow.geometry.x == 40 and manualWindow.geometry.y == 520,
    "user-chosen saved coordinates must survive reduce/expand transitions")
tc.SetDetachedWindowState(manualWindow.id, "closed")

assert(#tc.tabs == 25 and tc.GetTab("many-1") ~= nil, "detached windows must coexist with dynamic tabs")
print("OK: three detached types, shared history/drafts/unread state, 3/5/10 window packing, 4px spacing, state transitions without overlaps or message-driven movement, persistence, sound, combat gating and simulation isolation")
