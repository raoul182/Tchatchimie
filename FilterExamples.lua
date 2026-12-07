local TC = TchatchimieUI

local enriched = {
    { parent = "SYSTEM", key = "friend-online", label = "Connexions de personnages", events = { "CHAT_MSG_SYSTEM" },
        formats = { "ERR_FRIEND_ONLINE_SS" }, args = { "Machin", "Machin" } },
    { parent = "SYSTEM", key = "friend-offline", label = "Déconnexions de personnages", events = { "CHAT_MSG_SYSTEM" },
        formats = { "ERR_FRIEND_OFFLINE_S" }, args = { "Machin" } },
    { parent = "SYSTEM", key = "quest-accepted", label = "Acceptations de quêtes", events = { "CHAT_MSG_SYSTEM" },
        formats = { "ERR_QUEST_ACCEPTED_S" }, args = { "Une quête" } },
    { parent = "SYSTEM", key = "quest-completed", label = "Quêtes terminées", events = { "CHAT_MSG_SYSTEM" },
        formats = { "ERR_QUEST_COMPLETE_S" }, args = { "Une quête" } },
    { parent = "SYSTEM", key = "roll", label = "Jets de dés", events = { "CHAT_MSG_SYSTEM" },
        formats = { "RANDOM_ROLL_RESULT" }, args = { "Machin", 42, 1, 100 } },
    { parent = "LOOT", key = "craft-self", label = "Mes créations artisanales",
        events = { "CHAT_MSG_LOOT", "CHAT_MSG_TRADESKILLS" },
        formats = { "LOOT_ITEM_CREATED_SELF", "LOOT_ITEM_CREATED_SELF_MULTIPLE" }, args = { "Un objet", 2 } },
    { parent = "LOOT", key = "craft-other", label = "Créations artisanales des autres joueurs",
        events = { "CHAT_MSG_LOOT", "CHAT_MSG_TRADESKILLS" },
        formats = { "LOOT_ITEM_CREATED", "LOOT_ITEM_CREATED_MULTIPLE" }, args = { "Machin", "Un objet", 2 } },
}

local function escape(value)
    return (value:gsub("([^%w])", "%%%1"))
end

-- Only handle the substitutions used by the verified chat templates.
local function expand(template, args)
    if type(template) ~= "string" or template == "" or template:find("|[14]") then return end
    local sample, pattern, index, nextArgument, literal = {}, { "^" }, 1, 1, 0
    while index <= #template do
        local start = template:find("%", index, true)
        local part = template:sub(index, start and start - 1 or #template)
        sample[#sample + 1], pattern[#pattern + 1] = part, escape(part)
        literal = literal + #part
        if not start then break end
        local rest = template:sub(start)
        local position, conversion = rest:match("^%%(%d+)%$([sd])")
        if not conversion then conversion = rest:match("^%%([sd%%])") end
        if not conversion then return end
        if conversion == "%" then
            sample[#sample + 1], pattern[#pattern + 1] = "%", "%%"
        else
            local value = args[tonumber(position) or nextArgument]
            if value == nil then return end
            sample[#sample + 1] = tostring(value)
            pattern[#pattern + 1] = conversion == "d" and "%d+" or ".+"
            if not position then nextArgument = nextArgument + 1 end
        end
        index = start + (position and #position + 3 or 2)
    end
    pattern[#pattern + 1] = "$"
    if literal < 4 then return table.concat(sample) end
    return table.concat(sample), table.concat(pattern)
end

local byEvent = {}
function TC.GetEnrichedLeaves(parent)
    local children = {}
    for _, spec in ipairs(enriched) do
        if spec.parent == parent.chatType then
            local leaf = {
                key = "detail:" .. spec.key, label = spec.label, chatType = parent.chatType,
                parentFilter = parent.key, group = parent.group, color = parent.color, events = spec.events,
                patterns = {},
            }
            for _, constant in ipairs(spec.formats) do
                local example, pattern = expand(_G[constant], spec.args)
                if example and pattern then
                    leaf.example = leaf.example or example
                    leaf.patterns[#leaf.patterns + 1] = pattern
                end
            end
            if leaf.example then children[#children + 1] = leaf end
        end
    end
    return children
end

function TC.IndexEnrichedFilters(tree)
    byEvent = {}
    local function visit(node)
        if node.patterns then
            for _, event in ipairs(node.events) do
                byEvent[event] = byEvent[event] or {}
                table.insert(byEvent[event], node)
            end
        end
        for _, child in ipairs(node.children or {}) do visit(child) end
    end
    for _, node in ipairs(tree) do visit(node) end
end

function TC.ClassifyEnrichedMessage(event, text)
    if (issecretvalue and issecretvalue(text)) or type(text) ~= "string" then return end
    for _, leaf in ipairs(byEvent[event] or {}) do
        for _, pattern in ipairs(leaf.patterns) do
            if text:match(pattern) then return leaf.key end
        end
    end
end

local examples = {
    SYSTEM = { "ERR_CHAT_PLAYER_NOT_FOUND_S", "Machin" },
    COMBAT_XP_GAIN = { "COMBATLOG_XPGAIN_FIRSTPERSON_UNNAMED", 100 },
    COMBAT_FACTION_CHANGE = { "FACTION_STANDING_INCREASED", "Une faction", 25 },
    LOOT = { "LOOT_ITEM_SELF", "Un objet" },
    MONEY = { "YOU_LOOT_MONEY", "12" },
    SKILL = { "SKILL_RANK_UP", "Une compétence", 42 },
}

function TC.GetFilterExample(leaf)
    if leaf.example then return leaf.example end
    local spec = examples[leaf.chatType]
    if spec then return (expand(_G[spec[1]], { unpack(spec, 2) })) end
    if leaf.channelName then
        local prefix = expand(CHAT_CHANNEL_GET, { "Machin" })
        if prefix then return "[" .. leaf.label .. "] " .. prefix .. "Bonjour !" end
        return
    end
    if leaf.dialogue then
        local prefix = expand(_G["CHAT_" .. leaf.chatType .. "_GET"], { "Machin" })
        if prefix then return prefix .. "Bonjour !" end
    end
end
