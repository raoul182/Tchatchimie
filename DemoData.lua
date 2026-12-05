local TC = TchatchimieUI

TC.tabs = {
    { key = "general", title = "Général & Commerce", color = { 1.00, 0.753, 0.753 }, unread = 36 },
    { key = "guild", title = "Guilde & Contacts", color = { 0.251, 1.00, 0.251 }, unread = 28 },
    { key = "journal", title = "Journal", color = { 0.706, 0.706, 0.706 }, unread = 12 },
    { key = "group", title = "Groupe & Équipe", color = { 0.667, 0.667, 1.00 }, unread = 5 },
    { key = "azeroth", title = "Azeroth & Moi", color = { 1.00, 0.502, 0.251 }, unread = 3 },
}

local function icon(name)
    return "Interface\\AddOns\\Tchatchimie\\Textures\\" .. name .. ".tga"
end

local function thread(key, title, group, texture, unread, isWhisper, messages)
    return { key = key, title = title, group = group, icon = icon(texture), unread = unread, isWhisper = isWhisper, messages = messages }
end

local function person(author, class, level, time, portrait, text, own)
    local colors = {
        Paladin = { 0.96, 0.55, 0.73 },
        Chasseur = { 0.67, 0.83, 0.45 },
        Mage = { 0.25, 0.78, 0.92 },
        ["Prêtre"] = { 1.00, 1.00, 1.00 },
        Guerrier = { 0.78, 0.61, 0.43 },
        Voleur = { 1.00, 0.96, 0.41 },
    }
    return {
        author = author, class = class, level = level, time = time,
        classColor = colors[class] or { 0.90, 0.90, 0.90 },
        portrait = portrait, text = text, own = own,
    }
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
            thread("valorian", "Valorian Hammerson", "Chuchotements", "IconWhisper", 2, true, {
                person("Valorian Hammerson", "Paladin", 42, "20:44", "Interface\\Icons\\Achievement_Character_Human_Male", "Tu peux me dire où se trouve la banque ?", false),
                person("Thorgas Briseforge", "Chasseur", 19, "20:45", "Interface\\Icons\\Achievement_Character_Dwarf_Male", "Oui, près de l’hôtel des ventes.", true),
            }),
        },
        messages = {
            person("Valorian Hammerson", "Paladin", 42, "20:42", "Interface\\Icons\\Achievement_Character_Human_Male", "Bonsoir tout le monde !\nQuelqu’un pour les Mortemines ?", false),
            person("Valorian Hammerson", "Paladin", 42, "20:42", "Interface\\Icons\\Achievement_Character_Human_Male", "Je peux aussi apporter des bandages.", false),
            person("Thorgas Briseforge", "Chasseur", 19, "20:43", "Interface\\Icons\\Achievement_Character_Dwarf_Male", "Je suis disponible !", true),
            person("Valorian Hammerson", "Paladin", 42, "20:45", "Interface\\Icons\\Achievement_Character_Human_Male", "Parfait ! On se retrouve à Hurlevent, devant les écuries ?", false),
            person("Thorgas Briseforge", "Chasseur", 19, "20:46", "Interface\\Icons\\Achievement_Character_Dwarf_Male", "Ça marche, j’y suis dans cinq minutes.", true),
        },
    },
    guild = {
        title = "Guilde & Contacts",
        threads = {
            thread("guild-chat", "Guilde", "Discussions", "IconGuild"),
            thread("officer", "Officier", "Discussions", "IconOfficer"),
            thread("guild-whisper", "Valorian Hammerson", "Chuchotements", "IconWhisper", 1, true, {
                person("Valorian Hammerson", "Paladin", 42, "20:55", "Interface\\Icons\\Achievement_Character_Human_Male", "Je t’envoie l’invitation de guilde.", false),
                person("Thorgas Briseforge", "Chasseur", 19, "20:56", "Interface\\Icons\\Achievement_Character_Dwarf_Male", "Merci, je l’accepte !", true),
            }),
        },
        messages = {
            person("Valorian Hammerson", "Paladin", 42, "20:51", "Interface\\Icons\\Achievement_Character_Human_Male", "La guilde part aux Mortemines après la réparation.", false),
            person("Valorian Hammerson", "Paladin", 42, "20:51", "Interface\\Icons\\Achievement_Character_Human_Male", "Rendez-vous devant la banque.", false),
            person("Thorgas Briseforge", "Chasseur", 19, "20:52", "Interface\\Icons\\Achievement_Character_Dwarf_Male", "Je vous rejoins à Hurlevent.", true),
            person("Valorian Hammerson", "Paladin", 42, "20:53", "Interface\\Icons\\Achievement_Character_Human_Male", "Parfait. Je préviens les officiers.", false),
            person("Thorgas Briseforge", "Chasseur", 19, "20:54", "Interface\\Icons\\Achievement_Character_Dwarf_Male", "À tout de suite !", true),
        },
    },
    journal = {
        title = "Journal",
        threads = {
            thread("journal-info", "Informations", "Informations", "IconInfo"),
            thread("journal-xp", "Expérience", "Informations", "IconExperience"),
            thread("journal-loot", "Butin", "Informations", "IconLoot"),
            thread("journal-rep", "Réputation", "Informations", "IconReputation"),
        },
        messages = {
            { system = true, chatType = "COMBAT_XP_GAIN", text = "Vous gagnez 350 points d’expérience." },
            { system = true, chatType = "MONEY", text = "Vous recevez 2 pièces d’argent." },
            { system = true, chatType = "LOOT", text = "Vous recevez : [Potion de soins]." },
            { system = true, chatType = "COMBAT_FACTION_CHANGE", text = "Votre réputation auprès de Hurlevent augmente de 250." },
        },
    },
    group = {
        title = "Groupe & Équipe",
        threads = {
            thread("party", "Groupe", "Discussions", "IconGroup"),
            thread("raid", "Raid", "Discussions", "IconRaid"),
            thread("instance", "Instance", "Discussions", "IconInstance"),
        },
        messages = {
            person("Valorian Hammerson", "Paladin", 42, "21:10", "Interface\\Icons\\Achievement_Character_Human_Male", "Le groupe est prêt. Tout le monde a réparé ?", false),
            person("Thorgas Briseforge", "Chasseur", 19, "21:11", "Interface\\Icons\\Achievement_Character_Dwarf_Male", "Oui, je suis devant l’entrée.", true),
            person("Valorian Hammerson", "Paladin", 42, "21:12", "Interface\\Icons\\Achievement_Character_Human_Male", "On entre ensemble et on reste groupés.", false),
        },
    },
    azeroth = {
        title = "Azeroth & Moi",
        threads = {
            thread("say", "Dire", "Discussions", "IconSay"),
            thread("yell", "Crier", "Discussions", "IconYell"),
            thread("emote", "Emote", "Discussions", "IconEmote"),
        },
        messages = {
            person("Valorian Hammerson", "Paladin", 42, "21:18", "Interface\\Icons\\Achievement_Character_Human_Male", "Bonsoir, aventuriers !", false),
            person("Thorgas Briseforge", "Chasseur", 19, "21:19", "Interface\\Icons\\Achievement_Character_Dwarf_Male", "Bonsoir Valorian.", true),
            person("Valorian Hammerson", "Paladin", 42, "21:20", "Interface\\Icons\\Achievement_Character_Human_Male", "Quelqu’un sait où trouver un maître des paladins ?", false),
            person("Thorgas Briseforge", "Chasseur", 19, "21:21", "Interface\\Icons\\Achievement_Character_Dwarf_Male", "*Thorgas salue les passants.*", true),
        },
    },
}

