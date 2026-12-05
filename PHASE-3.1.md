# Phase 3.1 — 0.3.0-alpha10

ChatViews initialise les cinq onglets avec des listes vides. DemoData reste dans les sources et sort du TOC. ChatReception enregistre une fois chaque événement sur sa propre frame. Les messages sont conservés en mémoire jusqu’au rechargement ou à la déconnexion. La fenêtre affiche les nouvelles lignes à partir du dernier index rendu.

| Onglet | Événements (préfixe CHAT_MSG_) |
| --- | --- |
| Général & Commerce | CHANNEL |
| Azeroth & Moi | SAY, YELL, EMOTE, TEXT_EMOTE |
| Groupe & Équipe | PARTY, PARTY_LEADER, RAID, RAID_LEADER, RAID_WARNING, INSTANCE_CHAT, INSTANCE_CHAT_LEADER |
| Guilde & Contacts | GUILD, OFFICER, WHISPER, WHISPER_INFORM |
| Journal | SYSTEM, SKILL, TRADESKILLS, COMBAT_HONOR_GAIN, OPENING, PET_INFO, TARGETICONS, CHANNEL_NOTICE, CHANNEL_NOTICE_USER, COMBAT_XP_GAIN, COMBAT_FACTION_CHANGE, LOOT, MONEY, CURRENCY |

Sources de compatibilité : ChatInfoDocumentation.lua et ChatTypeInfoConstants.lua extraits du build 71139. La documentation donne notamment la position du nom de canal, de lineID et du GUID. RegisterEvent est protégé et les rejets restent en mémoire. Avec issecretvalue, les champs sont contrôlés avant usage. Un texte protégé ou une identité indispensable illisible est omis. Les valeurs lisibles ne sont pas enrichies par déduction. GetPlayerInfoByGUID est une capacité optionnelle contrôlée à l’exécution. La classe est utilisée avec RAID_CLASS_COLORS si disponible. Les portraits de cette alpha couvrent les humains et les nains lorsque le client fournit race et sexe. Le Journal utilise ChatTypeInfo. Les notifications ne reçoivent pas les préfixes ou transformations propres aux fenêtres Blizzard.

Les canaux dont le nom natif correspond à une ligne de la colonne gauche apparaissent aussi dans cette ligne. Tous les canaux reçus, même personnalisés, figurent dans la vue intégrale de Général & Commerce. Cliquer sur l’onglet actif après sélection d’une ligne rétablit la vue intégrale. Les chuchotements partagent une ligne provisoire et sont indexés en mémoire par interlocuteur. Aucun compteur de non-lus opérationnel.

La déduplication utilise événement et lineID positif. Deux messages distincts de même texte restent distincts. Sans identifiant, aucune déduplication par contenu. Les tests hors jeu simulent les événements, les données protégées et la conservation fenêtre fermée. Ils ne valident pas les événements effectivement émis ni les métadonnées retournées par Forever.
