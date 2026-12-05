local TC = TchatchimieUI

TC.tabs = {
    { key = "general", title = "Général & Commerce", color = { 1.00, 0.753, 0.753 } },
    { key = "guild", title = "Guilde & Contacts", color = { 0.251, 1.00, 0.251 } },
    { key = "journal", title = "Journal", color = { 0.706, 0.706, 0.706 } },
    { key = "group", title = "Groupe & Équipe", color = { 0.667, 0.667, 1.00 } },
    { key = "azeroth", title = "Azeroth & Moi", color = { 1.00, 0.502, 0.251 } },
}

local function icon(name)
    return "Interface\\AddOns\\Tchatchimie\\Textures\\" .. name .. ".tga"
end

local function thread(key, title, group, texture, unread, isWhisper, messages)
    return { key = key, title = title, group = group, icon = icon(texture), unread = unread, isWhisper = isWhisper, messages = messages }
end

TC.views = {
    general = {
        title = "Général & Commerce",
        threads = {
            thread("general", "Général", "Canaux", "IconGeneral"),
            thread("commerce", "Commerce", "Canaux", "IconTrade"),
            thread("local-defense", "Défense locale", "Canaux", "IconDefense"),
            thread("local-trade", "Commerce local", "Canaux", "IconTradeLocal"),
            thread("guild-recruit", "Recrutement de guilde", "Canaux", "IconGuildRecruit"),
            thread("lfg", "Recherche de groupe", "Canaux", "IconLfg"),
            thread("roleplay", "Hors Jeux de Rôle", "Canaux", "IconRoleplay"),
            
        },
        messages = {},
    },
    guild = {
        title = "Guilde & Contacts",
        threads = {
            thread("guild-chat", "Guilde", "Discussions", "IconGuild"),
            thread("officer", "Officier", "Discussions", "IconOfficer"),
            thread("whispers", "Chuchotements", "Chuchotements", "IconWhisper"),
        },
        messages = {},
    },
    journal = {
        title = "Journal",
        threads = {
            thread("journal-info", "Informations", "Informations", "IconInfo"),
            thread("journal-xp", "Expérience", "Informations", "IconExperience"),
            thread("journal-loot", "Butin", "Informations", "IconLoot"),
            thread("journal-rep", "Réputation", "Informations", "IconReputation"),
        },
        messages = {},
    },
    group = {
        title = "Groupe & Équipe",
        threads = {
            thread("party", "Groupe", "Discussions", "IconGroup"),
            thread("raid", "Raid", "Discussions", "IconRaid"),
            thread("instance", "Instance", "Discussions", "IconInstance"),
        },
        messages = {},
    },
    azeroth = {
        title = "Azeroth & Moi",
        threads = {
            thread("say", "Dire", "Discussions", "IconSay"),
            thread("yell", "Crier", "Discussions", "IconYell"),
            thread("emote", "Emote", "Discussions", "IconEmote"),
        },
        messages = {},
    },
}


