local TC = TchatchimieUI

local function icon(name)
    return "Interface\\AddOns\\Tchatchimie\\Textures\\" .. name .. ".tga"
end

local function thread(key, title, group, texture)
    return { key = key, title = title, group = group, icon = icon(texture) }
end

TC.defaultTabOrder = { "general", "guild", "journal", "group", "azeroth" }
TC.defaultTabs = {
    general = { key = "general", title = "Général & Commerce", role = "general", color = { 1.00, 0.753, 0.753 } },
    guild = { key = "guild", title = "Guilde & Contacts", role = "guild", color = { 0.251, 1.00, 0.251 } },
    journal = { key = "journal", title = "Journal", role = "journal", color = { 0.706, 0.706, 0.706 } },
    group = { key = "group", title = "Groupe & Équipe", role = "group", color = { 0.667, 0.667, 1.00 } },
    azeroth = { key = "azeroth", title = "Azeroth & Moi", role = "azeroth", color = { 1.00, 0.502, 0.251 } },
}

TC.baseViews = {
    general = {
        threads = {
            thread("general", "Général", "Canaux", "IconGeneral"),
            thread("commerce", "Commerce", "Canaux", "IconTrade"),
            thread("local-defense", "Défense locale", "Canaux", "IconDefense"),
            thread("local-trade", "Commerce local", "Canaux", "IconTradeLocal"),
            thread("guild-recruit", "Recrutement de guilde", "Canaux", "IconGuildRecruit"),
            thread("lfg", "Recherche de groupe", "Canaux", "IconLfg"),
            thread("roleplay", "Hors Jeux de Rôle", "Canaux", "IconRoleplay"),
        },
    },
    guild = { threads = {
        thread("guild-chat", "Guilde", "Discussions", "IconGuild"),
        thread("officer", "Officier", "Discussions", "IconOfficer"),
    } },
    journal = { threads = {
        thread("journal-info", "Informations", "Informations", "IconInfo"),
        thread("journal-xp", "Expérience", "Informations", "IconExperience"),
        thread("journal-loot", "Butin", "Informations", "IconLoot"),
        thread("journal-rep", "Réputation", "Informations", "IconReputation"),
    } },
    group = { threads = {
        thread("party", "Groupe", "Discussions", "IconGroup"),
        thread("raid", "Raid", "Discussions", "IconRaid"),
        thread("instance", "Instance", "Discussions", "IconInstance"),
    } },
    azeroth = { threads = {
        thread("say", "Dire", "Discussions", "IconSay"),
        thread("yell", "Crier", "Discussions", "IconYell"),
        thread("emote", "Emote", "Discussions", "IconEmote"),
    } },
}

local function copyColor(color, fallback)
    if type(color) == "table" and type(color[1]) == "number" and type(color[2]) == "number"
        and type(color[3]) == "number" then
        return { math.max(0, math.min(1, color[1])), math.max(0, math.min(1, color[2])),
            math.max(0, math.min(1, color[3])) }
    end
    return { fallback[1], fallback[2], fallback[3] }
end

local function makeView(tab)
    local base = tab.role and TC.baseViews[tab.role]
    local view = { key = tab.key, role = tab.role, title = tab.title, color = tab.color,
        threads = {}, byKey = {}, messages = {} }
    for _, original in ipairs(base and base.threads or {}) do
        local item = {}
        for key, value in pairs(original) do item[key] = value end
        item.view = view
        view.threads[#view.threads + 1] = item
        view.byKey[item.key] = item
    end
    return view
end

function TC.InitializeTabs()
    local db = TC.db
    if not db then return false end
    local oldViews = TC.views or {}
    if type(db.customTabs) ~= "table" then db.customTabs = {} end
    if type(db.tabOrder) ~= "table" then
        db.tabOrder = {}
        for _, key in ipairs(TC.defaultTabOrder) do db.tabOrder[#db.tabOrder + 1] = key end
    end
    if type(db.tabNames) ~= "table" then db.tabNames = {} end
    if type(db.tabColors) ~= "table" then db.tabColors = {} end

    local tabs, views, seen = {}, {}, {}
    for _, key in ipairs(db.tabOrder) do
        local base = TC.defaultTabs[key]
        local custom = db.customTabs[key]
        local source = base or custom
        if type(key) == "string" and source and not seen[key] then
            seen[key] = true
            local fallbackTitle = source.title or key
            local title = type(db.tabNames[key]) == "string" and db.tabNames[key] ~= "" and db.tabNames[key]
                or fallbackTitle
            if custom then title = type(custom.title) == "string" and custom.title ~= "" and custom.title or title end
            local tab = { key = key, title = title, role = base and base.role or nil,
                color = copyColor(db.tabColors[key] or source.color, base and base.color or { 0.72, 0.58, 0.34 }) }
            tabs[#tabs + 1] = tab
            local view = oldViews[key] or makeView(tab)
            view.key, view.role, view.title, view.color = key, tab.role, tab.title, tab.color
            views[key] = view
        end
    end
    if #tabs == 0 then
        for _, key in ipairs(TC.defaultTabOrder) do
            local tab = TC.defaultTabs[key]
            tabs[#tabs + 1] = { key = key, title = tab.title, role = tab.role, color = copyColor(tab.color, tab.color) }
            views[key] = oldViews[key] or makeView(tabs[#tabs])
            db.tabOrder[#db.tabOrder + 1] = key
        end
    end
    TC.tabs, TC.views = tabs, views
    local activeValid = false
    for _, tab in ipairs(tabs) do if tab.key == TC.activeTab then activeValid = true; break end end
    if not activeValid then TC.activeTab = tabs[1].key end
    return true
end

function TC.GetTabTitle(entry)
    if type(entry) ~= "table" then return "" end
    return type(entry.title) == "string" and entry.title ~= "" and entry.title or entry.key
end

function TC.GetTabByRole(role)
    for _, tab in ipairs(TC.tabs or {}) do if tab.role == role then return tab end end
end

function TC.GetTab(key)
    for _, tab in ipairs(TC.tabs or {}) do if tab.key == key then return tab end end
end

function TC.GetWritableFallbackTab()
    for _, tab in ipairs(TC.tabs or {}) do if tab.role ~= "journal" then return tab end end
    return TC.tabs and TC.tabs[1]
end

function TC.GetWhisperTabs(kind)
    local result = {}
    for _, tab in ipairs(TC.tabs or {}) do
        local view = TC.views[tab.key]
        local filterKey = kind == "BN_WHISPER" and "type:BN_WHISPER" or "type:WHISPER"
        if view and view.role ~= "journal" and
            (not TC.filterRoutingActive or view.filters and view.filters[filterKey] == true) then
            result[#result + 1] = tab
        end
    end
    return result
end

function TC.GetWhisperTabForRole(role, kind)
    local preferred = TC.GetTabByRole(role)
    local view = preferred and TC.views[preferred.key]
    local filterKey = kind == "BN_WHISPER" and "type:BN_WHISPER" or "type:WHISPER"
    if view and view.role ~= "journal" and (not TC.filterRoutingActive
        or view.filters and view.filters[filterKey] == true) then return preferred.key end
    local eligible = TC.GetWhisperTabs(kind)
    return eligible[1] and eligible[1].key or "__recovery"
end

function TC.SetTabName(tab, name)
    if type(tab) ~= "table" or not TC.db then return false end
    if name ~= nil then
        name = name:match("^%s*(.-)%s*$")
        if name == "" or name:find("[|%c]") or #name > 40 then return false end
        for _, other in ipairs(TC.tabs) do
            if other.key ~= tab.key and TC.GetTabTitle(other):lower() == name:lower() then return false, "duplicate" end
        end
    end
    if type(TC.db.tabNames) ~= "table" then TC.db.tabNames = {} end
    local fallback = TC.defaultTabs[tab.key]
    local custom = TC.db.customTabs and TC.db.customTabs[tab.key]
    local final = name or (fallback and fallback.title) or (custom and (custom.defaultTitle or custom.title))
    if not final then return false end
    TC.db.tabNames[tab.key] = name
    if custom then custom.title = final end
    tab.title = final
    local view = TC.views[tab.key]
    if view then view.title = final end
    if TC.activeTab == tab.key and not TC.activeThread and TC.SetConversationTitle then TC.SetConversationTitle() end
    if TC.RefreshTabs then TC.RefreshTabs() end
    return true
end

function TC.SetTabColor(tab, color)
    if type(tab) ~= "table" or type(color) ~= "table" or not TC.db then return false end
    local nextColor = copyColor(color, tab.color)
    TC.db.tabColors = TC.db.tabColors or {}
    TC.db.tabColors[tab.key] = nextColor
    tab.color = nextColor
    local view = TC.views[tab.key]
    if view then view.color = nextColor end
    if TC.RefreshTabs then TC.RefreshTabs() end
    if TC.ReflowDetachedWindows then TC.ReflowDetachedWindows() end
    return true
end

for key, tab in pairs(TC.defaultTabs) do
    tab.color = copyColor(tab.color, tab.color)
end

TC.db = TC.db or {}
TC.InitializeTabs()

