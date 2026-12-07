dofile("tools/simulate-alpha9.lua")

local tc = TchatchimieUI
assert(type(tc.OpenTabIconPicker) == "function", "tab icon customization uses the existing native icon picker")
local function widget()
    local object = { scripts = {}, shown = true, width = 0, height = 0, x = 0, y = 0,
        textures = {}, text = "", vertex = nil }
    function object:SetScript(key, value) self.scripts[key] = value end
    function object:GetScript(key) return self.scripts[key] end
    function object:CreateTexture() local t = widget(); t.parent = self; self.textures[#self.textures + 1] = t; return t end
    function object:SetTexture(value) self.texture = value end
    function object:SetVertexColor(...) self.vertex = { ... } end
    function object:SetTexCoord(...) self.texCoord = { ... } end
    function object:SetAllPoints() end
    function object:SetPoint(point, relative, relativePoint, x, y)
        self.point = { point, relative, relativePoint, x, y }
        if self == UIParent then return end
        if relative == UIParent and point == "BOTTOMLEFT" then self.x, self.y = x or 0, y or 0 end
        if relative and relative.GetLeft and point == "BOTTOMLEFT" then
            self.x, self.y = (relative.x or 0) + (x or 0), (relative.y or 0) + (y or 0)
        end
        if relative and relative.GetLeft and point == "LEFT" then
            self.x, self.y = (relative.x or 0) + (x or 0), relative.y or 0
        end
        if relative and relative.GetLeft and point == "TOP" then
            self.x, self.y = (relative.x or 0) + (x or 0), (relative.y or 0) + (y or 0)
        end
    end
    function object:ClearAllPoints() self.point = nil end
    function object:SetSize(w, h) self.width, self.height = w, h or w end
    function object:SetWidth(w) self.width = w end
    function object:GetWidth() return self.width end
    function object:GetHeight() return self.height end
    function object:GetLeft() return self.x end
    function object:GetBottom() return self.y end
    function object:SetFrameStrata(value) self.strata = value end
    function object:SetFrameLevel(value) self.level = value end
    function object:SetAlpha(value) self.alpha = value end
    function object:SetScale(value) self.scale = value end
    function object:GetFrameLevel() return self.level or 1 end
    function object:SetClipsChildren(value) self.clips = value end
    function object:EnableMouse(value) self.mouse = value end
    function object:SetShown(value) self.shown = value end
    function object:Show() self.shown = true end
    function object:Hide() self.shown = false end
    function object:IsShown() return self.shown end
    function object:IsVisible()
        if not self.shown or (self.alpha ~= nil and self.alpha <= 0) then return false end
        return not self.parent or type(self.parent.IsVisible) ~= "function" or self.parent:IsVisible()
    end
    function object:SetText(value) self.text = value end
    function object:SetTextColor(...) self.textColor = { ... } end
    function object:SetFont(path, size, flags) self.font = { path, size, flags }; self.fontSize = size end
    function object:SetJustifyH() end
    function object:SetWordWrap() end
    function object:GetEffectiveScale()
        local own = self.scale or 1
        return own * (self.parent and self.parent.GetEffectiveScale and self.parent:GetEffectiveScale() or 1)
    end
    function object:SetParent(value) self.parent = value end
    function object:GetParent() return self.parent end
    return object
end

UIParent = widget()
UIParent:SetSize(320, 600)
function UIParent:GetEffectiveScale() return 1 end
GameFontNormal = { GetFont = function() return "Fonts\\FRIZQT__.TTF", 12, "" end }
CreateFrame = function(_, _, parent) local result = widget(); result.parent = parent; return result end
TC_MAKE_TEXT_OLD = tc.MakeText
tc.MakeText = function(parent, _, text, size, color)
    local result = widget()
    result.parent = parent
    result.text, result.fontSize, result.color = text, size, color
    return result
end
tc.SetFontSize = function(frame, size) frame.fontSize = size end
tc.colors = tc.colors or { goldBright = { 1, 0.75, 0.3 } }
GameTooltip = widget()
function GameTooltip:SetOwner() end
function GameTooltip:SetText(text) self.text = text end
function GameTooltip:AddLine(text) self.line = text end
function GameTooltip:IsOwned() return false end
function GameTooltip:Show() end
function GameTooltip:Hide() end
GetCursorPosition = function() return cursorX or 0, cursorY or 0 end
IsMouseButtonDown = function() return leftDown == true end

local oldTabs, oldViews = tc.tabs, tc.views
local oldEnabled, oldRefresh = tc.IsThreadEnabled, tc.RefreshTabs
tc.IsThreadEnabled = function() return true end
tc.RefreshTabs = function() end
tc.db = tc.db or {}
tc.db.tabRankOrder = { "general", "guild", "journal", "group", "azeroth" }
tc.db.notificationBar = { x = 10, y = 20 }
tc.tabs, tc.views = {}, {}
local function addTab(key, title, color, count)
    local tab = { key = key, title = title, color = color }
    local item = { key = "item-" .. key, unread = count }
    tc.tabs[#tc.tabs + 1] = tab
    tc.views[key] = { key = key, threads = { item }, byKey = { [item.key] = item }, filters = {} }
    return tab, item
end
local colors = {
    { 1, 0.75, 0.75 }, { 0.25, 1, 0.25 }, { 0.7, 0.7, 0.7 },
    { 0.67, 0.67, 1 }, { 1, 0.5, 0.25 },
}
local keys = { "general", "guild", "journal", "group", "azeroth" }
local titles = { "Général & Commerce", "Guilde & Contacts", "Journal", "Groupe & Équipe", "Azeroth & Moi" }
local items = {}
for index, key in ipairs(keys) do
    local _, item = addTab(key, titles[index], colors[index], nil)
    items[key] = item
end
for index = 1, 10 do
    local tab, item = addTab("custom-" .. index, "Personnalisé " .. index,
        { (index % 3) / 3, 0.4, 0.7 }, nil)
    items[tab.key] = item
    tc.db.tabRankOrder[#tc.db.tabRankOrder + 1] = tab.key
end
function tc.GetTab(key) for _, tab in ipairs(tc.tabs) do if tab.key == key then return tab end end end
function tc.GetTabUnread(view)
    local total = 0
    for _, item in ipairs(view and view.threads or {}) do
        if item.unread and item.countUnread ~= false then total = total + item.unread end
    end
    return total
end
function tc.RankTabs(activeKey)
    local rank, seen, position = {}, {}, {}
    for _, key in ipairs(tc.db.tabRankOrder) do
        if not seen[key] and tc.GetTab(key) then seen[key] = true; rank[#rank + 1] = key end
    end
    for _, tab in ipairs(tc.tabs) do if not seen[tab.key] then rank[#rank + 1] = tab.key end end
    for index, key in ipairs(rank) do position[key] = index end
    table.sort(rank, function(a, b)
        local ca, cb = tc.GetTabUnread(tc.views[a]), tc.GetTabUnread(tc.views[b])
        if ca == cb then return position[a] < position[b] end
        return ca > cb
    end)
    tc.db.tabRankOrder = rank
    local result = {}
    for _, key in ipairs(rank) do if key ~= activeKey then result[#result + 1] = tc.GetTab(key) end end
    return result
end

local function testLogo()
    local result = widget()
    local fill, relief, emblem = widget(), widget(), widget()
    fill.parent, relief.parent, emblem.parent = result, result, result
    tc.BindNotificationLogoArtwork(result, fill, relief, emblem)
    assert(result.fill == fill and result.relief == relief and result.emblem == emblem,
        "the main window binds all three artwork layers to the notification manager")
    result.emblem:Show()
    return result
end
local logo = testLogo()
logo.level = 10
logo:SetSize(48, 48)
logo:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 10, 20)
tc.frame = { IsShown = function() return false end }
tc.SetupNotificationMedallions(logo, 48, function() end)
local state = tc.notificationMedallionState
assert(logo:IsShown() and state.root:IsShown() and logo:GetParent() == state.root,
    "zero unread shows the original T as the sole child of the reduced-mode container")
assert(state.root:GetWidth() == 48 and state.root:GetHeight() == 48
    and logo:GetWidth() == 48 and logo:GetHeight() == 48,
    "the empty reduced-mode container and original logo have the same diameter")
tc.frame.IsShown = function() return true end
tc.RefreshNotificationMedallions()
assert(logo:IsShown() and logo.emblem:IsVisible()
    and not (logo.notificationIcon and logo.notificationIcon:IsVisible())
    and not state.root:IsShown(),
    "the open window shows only its original T medallion")
tc.frame.IsShown = function() return false end
tc.RefreshNotificationMedallions()
local function countVisibleCoins()
    if state.logoMode ~= "notifications" then return 0 end
    local count = state.logo and state.logo:IsVisible() and 1 or 0
    for _, button in pairs(state.buttons) do if button:IsVisible() then count = count + 1 end end
    return count
end
local function coinFor(key)
    for slot, visibleKey in ipairs(state.visibleKeys or {}) do
        if visibleKey == key then return state.visibleButtons[slot] end
    end
end
assert(countVisibleCoins() == 0, "zero unread creates no visible notification coins")
assert(state.root.scripts.OnUpdate == nil, "the notification bar does not poll outside an active drag")

items.general.unread = 2
tc.RefreshNotificationMedallions()
assert(logo:IsShown() and state.root:IsShown() and table.concat(state.visibleKeys, ",") == "general")
assert(countVisibleCoins() == 1,
    "the original logo button itself becomes the only visible coin; no separate T or first badge exists")
local firstCoin = coinFor("general")
assert(firstCoin == logo and not logo.emblem:IsVisible(),
    "the T emblem is hidden on the single frame reused as the first notification coin")
assert(logo.notificationIcon:IsVisible() and logo.notificationIcon.alpha == 1,
    "the first notification medallion shows its selected icon fully opaque")
assert(logo:GetParent() == state.root and firstCoin:IsVisible(),
    "one unread tab produces exactly one visible coin inside the shared container")
assert(firstCoin.count.text == "2")
assert(firstCoin.fill.vertex[1] == colors[1][1])
assert(table.concat(firstCoin.count.textColor, ",") == "1,1,1,1"
    and firstCoin.count.font[3] == "OUTLINE",
    "unread count is white, bold outlined, and readable")
assert(firstCoin.count.point[1] == "CENTER"
    and firstCoin.count.point[3] == "CENTER"
    and firstCoin.count.point[5] < 0 and firstCoin.icon.texture,
    "each notification coin shows its selected tab icon above the centered count")
assert(type(firstCoin.scripts.OnEnter) == "function" and type(firstCoin.scripts.OnClick) == "function",
    "the reused logo badge retains the tab tooltip and direct tab-opening interaction")
assert(firstCoin.width == 48 and firstCoin.height == 48,
    "the first notification coin keeps the original logo diameter")
assert(firstCoin:GetEffectiveScale() == logo:GetEffectiveScale()
    and firstCoin.width * firstCoin:GetEffectiveScale() == 48,
    "the first medallion's effective on-screen diameter matches the original T frame")
assert(state.root.width == 48 and state.root.height == 48
    and firstCoin.x == state.root.x and firstCoin.y == state.root.y,
    "the first coin starts at the exact original logo position with no scale offset")
assert(#state.visibleButtons == 1 and state.visibleButtons[1] == logo,
    "the visible frame registry contains one frame and that frame is the original T button")

items.general.unread, items.guild.unread = 5, 5
tc.RefreshNotificationMedallions()
assert(table.concat(state.unreadOrder, ",") == "general,guild")
assert(table.concat(state.visibleKeys, ",") == "general,guild", "equal counters keep previous stable order")
assert(countVisibleCoins() == 2, "two unread tabs produce exactly two visible coins")
assert(coinFor("guild").x - coinFor("general").x == 48
    and coinFor("guild").y == coinFor("general").y,
    "two notification coins share one horizontal axis and do not overlap")
assert(logo.emblem:IsVisible() == false and #state.visibleButtons == 2,
    "exactly two button frames are visible for two unread tabs; the original T artwork is absent")

items.general.unread, items.guild.unread, items.journal.unread, items.group.unread, items.azeroth.unread = 8, 7, 6, 5, 4
tc.RefreshNotificationMedallions()
assert(#state.visibleKeys == 5 and state.unreadOrder[1] == "general" and state.unreadOrder[5] == "azeroth")
assert(countVisibleCoins() == 5, "five unread tabs produce exactly five visible coins")
assert(#state.visibleButtons == 5 and not logo.emblem:IsVisible(),
    "five unread tabs map to exactly five visible frames with no T artwork")
for index, key in ipairs(state.visibleKeys) do
    local button = coinFor(key)
    assert(button.width == 48 and button.height == 48
        and button.x == state.root.x + (index - 1) * 48 and button.y == state.root.y,
        "every coin has the logo diameter and an adjacent non-overlapping horizontal anchor")
    assert(button:GetEffectiveScale() == logo:GetEffectiveScale()
        and button.width * button:GetEffectiveScale() == logo.width * logo:GetEffectiveScale(),
        "every coin has the same effective diameter and scale as the original T")
end

for index = 1, 10 do items["custom-" .. index].unread = index <= 5 and (10 - index) or nil end
tc.RefreshNotificationMedallions()
assert(#state.unreadOrder == 10, "ten unread tabs include default and custom tabs")
tc.SetThreadIcon(tc.views["custom-1"], { key = "__tab_icon__", title = "Personnalisé 1" },
    "Interface\\Icons\\INV_Misc_QuestionMark")
assert(tc.GetTabIcon(tc.GetTab("custom-1")) == "Interface\\Icons\\INV_Misc_QuestionMark",
    "the custom tab icon remains the saved default choice for that tab")
tc.SetThreadIcon(tc.views["custom-1"], { key = "__tab_icon__", title = "Personnalisé 1" }, nil)
assert(tc.GetTabIcon(tc.GetTab("custom-1")) == "Interface\\AddOns\\Tchatchimie\\Textures\\IconGeneral.tga",
    "resetting a custom tab icon restores its role default")
tc.SetThreadIcon(tc.views["custom-1"], { key = "__tab_icon__", title = "Personnalisé 1" },
    "Interface\\Icons\\INV_Misc_QuestionMark")
items["custom-1"].unread = 20
UIParent:SetSize(1200, 600)
tc.RefreshNotificationMedallions()
assert(countVisibleCoins() == 10 and #state.visibleButtons == 10,
    "ten unread tabs fit as exactly ten visible medallion frames on a wide screen")
local uniqueFrames = {}
for index, button in ipairs(state.visibleButtons) do
    assert(button:IsVisible() and not uniqueFrames[button], "every visible slot maps to one distinct shown frame")
    uniqueFrames[button] = true
    assert(button.width == 48 and button.height == 48
        and button.x == state.root.x + (index - 1) * 48 and button.y == state.root.y,
        "ten-tab layout has exact diameters, shared baseline, and non-overlapping positions")
end
assert(coinFor("custom-1").icon.texture == tc.GetTabIcon(tc.GetTab("custom-1")),
    "notification coins use the icon currently selected for the tab")
UIParent:SetSize(320, 600)
tc.RefreshNotificationMedallions()
assert(state.previous:IsShown() and state.next:IsShown(), "overflow controls appear when ten-plus badges exceed screen width")
assert(countVisibleCoins() == #state.visibleKeys and countVisibleCoins() < 10,
    "screen overflow shows only the paged coin count and never leaves extra coin frames visible")
items["custom-1"].countUnread = false
tc.RefreshNotificationMedallions()
assert(#state.unreadOrder == 9, "per-thread unread opt-out is respected by the medallion source")
items["custom-1"].countUnread = true
tc.RefreshNotificationMedallions()
local firstPage = table.concat(state.visibleKeys, ",")
state.next.scripts.OnClick(state.next)
local secondPage = table.concat(state.visibleKeys, ",")
assert(firstPage ~= secondPage, "overflow navigation changes the visible page")

-- Clicking a badge opens its tab; a dragged badge moves the row regardless of lock state.
tc.RebuildFrame = function() tc.rebuiltTab = tc.activeTab end
local targetKey = state.visibleKeys[1]
coinFor(targetKey).scripts.OnClick(coinFor(targetKey))
assert(tc.rebuiltTab == targetKey)
tc.locked = true
local button = coinFor(state.visibleKeys[1])
cursorX, cursorY, leftDown = 100, 100, true
button.scripts.OnMouseDown(button, "LeftButton")
cursorX, cursorY = 500, 300
state.root.scripts.OnUpdate()
leftDown = false
state.root.scripts.OnUpdate()
assert(tc.db.notificationBar.x > 10 and tc.db.notificationBar.y > 20,
    "the whole notification row can be moved while the main window is locked")
assert(tc.db.notificationBar.x <= UIParent:GetWidth() - state.root:GetWidth()
    and tc.db.notificationBar.y <= UIParent:GetHeight() - state.size, "the row stays on screen")
assert(state.root.scripts.OnUpdate == nil, "dragging clears its temporary update handler")
local before = tc.rebuiltTab
button.scripts.OnClick(button)
assert(tc.rebuiltTab == before, "dragging must not trigger an unintended tab click")

-- Reading/removing counts returns to the original addon medallion.
for _, item in pairs(items) do item.unread = nil end
tc.RefreshNotificationMedallions()
assert(logo:IsShown() and logo.alpha == 1 and state.root:IsShown() and logo.emblem:IsVisible(),
    "zero unread restores the visible T logo in the shared reduced-mode container")
assert(logo:GetParent() == state.root and countVisibleCoins() == 0,
    "the sole visible logo is restored and all notification coins are hidden")
tc.frame.IsShown = function() return true end
items.general.unread = 1
tc.RefreshNotificationMedallions()
assert(logo:IsShown() and not state.root:IsShown() and logo:GetParent() == UIParent,
    "opening the main window restores one standalone T and hides the reduced container")
logo:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 40, 50)
tc.frame.IsShown = function() return false end
tc.RefreshNotificationMedallions()
assert(state.root:GetLeft() == logo:GetLeft() and state.root:GetBottom() == logo:GetBottom(),
    "the first notification medallion remains aligned with the main logo after closing")
assert(logo:IsShown() and state.root:IsShown() and not logo.emblem:IsVisible(),
    "closing with unread items shows the original frame as a replacement coin with no T emblem")

items.guild.unread = 1
tc.RefreshNotificationMedallions()
assert(countVisibleCoins() == 2 and logo:IsShown() and not logo.emblem:IsVisible(),
    "receiving in a second tab adds exactly one additional coin")
tc.frame.IsShown = function() return true end
tc.RefreshNotificationMedallions()
assert(not state.root:IsShown() and logo:IsShown() and logo:GetParent() == UIParent
    and logo.emblem:IsVisible(),
    "reopening hides the reduced composition and restores one main-window T")
tc.frame.IsShown = function() return false end
tc.RefreshNotificationMedallions()
assert(countVisibleCoins() == 2 and logo:IsShown() and not logo.emblem:IsVisible(),
    "reducing again reconstructs exactly the two unread coins without a residual T")
items.guild.unread = nil
tc.RefreshNotificationMedallions()
assert(countVisibleCoins() == 1 and logo:IsShown() and not logo.emblem:IsVisible(),
    "reading one tab removes only its coin")
items.general.unread = nil
tc.RefreshNotificationMedallions()
assert(countVisibleCoins() == 0 and logo:IsShown(),
    "reading the last tab leaves only one original T")

local oldRoot, oldLogo = state.root, logo
items.general.unread = 1
tc.RefreshNotificationMedallions()
tc.ReleaseNotificationMedallions(oldLogo)
assert(not oldRoot:IsShown() and not oldLogo:IsVisible(),
    "reconstruction releases old root contents and detaches the old logo")
local replacementLogo = widget()
replacementLogo.fill, replacementLogo.relief, replacementLogo.emblem = widget(), widget(), widget()
replacementLogo.fill.parent, replacementLogo.relief.parent, replacementLogo.emblem.parent = replacementLogo,
    replacementLogo, replacementLogo
replacementLogo:SetSize(48, 48)
replacementLogo:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 40, 50)
tc.SetupNotificationMedallions(replacementLogo, 48)
assert(state.root == oldRoot and state.logo == replacementLogo and not oldLogo:IsShown()
    and replacementLogo:GetParent() == state.root and replacementLogo:IsShown()
    and not replacementLogo.emblem:IsVisible()
    and countVisibleCoins() == 1,
    "repeated setup reuses one manager and leaves no previous visible logo or duplicate badge")
assert(coinFor("general").width == 48 and coinFor("general").x == state.root.x
    and coinFor("general").y == state.root.y,
    "reload-style reconstruction retains exact diameter and first-coin placement")

tc.tabs, tc.views, tc.IsThreadEnabled, tc.RefreshTabs = oldTabs, oldViews, oldEnabled, oldRefresh
tc.MakeText = TC_MAKE_TEXT_OLD
print("OK: 0/1/2/5/10 unread tabs, exact coin counts, logo exclusivity, diameter, anchors, selected icons, sorting, overflow, click, drag and reconstruction")
