# Tchatchimie 0.6.0-alpha22 — conservation du panneau et corrections d'affichage

## Diagnostic

Le panneau de configuration était construit comme enfant de la fenêtre principale. Son écran actif, l'onglet configuré, les catégories ouvertes et les champs temporaires vivaient dans les contrôles Lua de cette instance du panneau. Un appel à `TC.RebuildTabNavigation()` reconstruisait la fenêtre avec `TC.RebuildFrame()`, détruisant donc ces contrôles et réinitialisant leur état.

Le chemin lié aux transitions de zone et de groupe était `ZONE_CHANGED*` / `PLAYER_ENTERING_WORLD` / `GROUP_ROSTER_UPDATE` → `WhisperRouting` → `TC.RerouteWhispers()` → `TC.RebuildTabNavigation()`. La reconstruction n'est pertinente que lorsqu'une conversation est effectivement déplacée par le reroutage automatique. Avant le correctif, elle pouvait aussi être demandée sans déplacement. Dans les SavedVariables sauvegardées pour cette installation, `autoRerouteExisting` était `false`; ce chemin n'expliquait donc pas à lui seul un reset observé avec cette valeur. Les autres actualisations de groupe et de canaux inspectées mettent à jour le contexte, les destinations ou les filtres sans reconstruire le panneau.

## Modifications

- `RerouteWhispers` ne reconstruit plus la navigation si aucune conversation n'a changé de destination.
- Toute reconstruction nécessaire transfère le panneau de configuration et le sélecteur d'icônes existants à la nouvelle fenêtre. Le même arbre de contrôles conserve ainsi sa rubrique, son onglet stable, ses catégories développées, ses défilements, ses champs non validés, ses sélecteurs, sa position et sa visibilité. Le panneau actualise sa référence d'onglet après le transfert sans changer l'onglet du chat.
- Les actualisations de canaux et de couleurs réutilisent la rubrique active et conservent le défilement. Les modifications de filtres restent dans leur brouillon existant.
- Les textures de disque, relief et emblème T sont maintenant explicitement reliées au gestionnaire de médaillons. En mode ouvert et en mode réduit sans messages non lus, l'emblème T original est restauré. Avec des messages non lus, l'emblème est masqué et l'icône sélectionnée de l'onglet est affichée sur le premier médaillon. Les dimensions, les ancrages et la comptabilisation n'ont pas changé. Les textures d'icônes sont rendues opaques et blanches pour préserver leur visibilité; un ID non résolu revient à l'icône par défaut.
- La préférence « bordures dorées » contrôlait l'opacité de la bordure, mais la texture de bordure restait attachée à la bulle. Le nouveau réglage retire réellement la texture de bordure quand l'option est désactivée; l'activer rétablit la bordure native.
- La mise à l'échelle automatique reste calculée depuis les tailles de référence enregistrées et n'écrit pas de tailles déjà réduites dans les réglages. Son plancher est relevé à 0,90; les tailles effectives minimales sont 11 pour les messages/saisie, 10 pour noms/sous-menus/onglets et 12 pour compteurs. Les sous-menus gardent une taille commune et les intitulés longs passent à la ligne au lieu de réduire leur police individuellement. Les portraits restent mesurés sur la hauteur réelle d'une ligne.

## Sauvegarde

Une sauvegarde complète de l'alpha21 installé et des fichiers de réglages du compte et du personnage a été créée en local dans `.backups/alpha21-pre-alpha22-20261208` (73 fichiers, avec les quatre SavedVariables et leurs `.bak`). La sauvegarde reste locale et n'est pas publiée dans le dépôt.

## Validation

- Simulations Lua 5.1.5 existantes exécutées contre la candidate : alpha9/10, phase 5, phases 6.1/6.2/6.4.1/6.4.2, contexte de groupe, routage des chuchotements, Battle.net, fenêtres détachées, masquage natif et médaillons.
- Simulation alpha22 : les quatre rubriques restent sélectionnées comme avant une reconstruction; l'identifiant d'onglet, catégories développées, deux défilements, brouillon de champ, filtres en cours et sélecteur secondaire sont conservés. Les événements de zone/groupe ne provoquent aucun rebuild lorsque le routage ne change pas; un déplacement nécessaire conserve les fenêtres de configuration ouvertes.
- Simulation des médaillons : zéro/un/deux/cinq/dix onglets non lus; exclusivité du T, nombre de cadres, visibilité de l'icône, diamètre et axes, tri, débordement, sélection, déplacement et reconstruction.
- Simulation apparence : échelle bornée, tailles minimales lisibles, stabilité après 50 recalculs, réglages manuels et bordure activable/désactivable.
- Syntaxe : 27 modules Lua compilés avec Lua 5.1.5, dans l'ordre exact du TOC alpha22.
- Ordre de chargement vérifié : `NotificationMedallions.lua` avant `Window.lua`; `Widgets.lua` avant `Conversation.lua`; `WhisperRouting.lua` avant `Configuration.lua`.

## Limites et contrôle en jeu

Les simulations ne reproduisent pas tous les événements de la build Forever ni les valeurs de taille et de bordure résolues par le moteur graphique. Le reset lié au reroutage automatique ne peut pas être reproduit avec les réglages sauvegardés, car cette option y était désactivée. Après installation, il faut vérifier les changements de zone, vol en griffon, entrée/sortie de bâtiment et de donjon, invitation/groupe/raid, arrivée d'un chuchotement, mise à jour des canaux et redimensionnement, avec chacune des quatre rubriques ouverte et avec un champ ou filtre modifié sans validation.

Vérifier également le T fenêtre ouverte, le T réduit sans non-lus et les médaillons réduits avec un ou plusieurs non-lus; personnaliser une icône puis la vérifier immédiatement; désactiver puis activer les bordures; réduire la fenêtre au minimum et contrôler la lisibilité des messages, sous-menus et portraits.

Cette livraison ne commence pas la phase 6.5.4 et ne modifie aucun autre addon.

## Installation effectuée

Installé dans `D:\World of Warcraft\_forever_\Interface\AddOns\Tchatchimie` après fermeture du client. Le TOC installé annonce `0.6.0-alpha22`; les 69 fichiers de la candidate correspondent tous aux fichiers installés selon SHA-256. Les 27 fichiers Lua installés ont également été revalidés avec Lua 5.1.5 dans l'ordre du TOC.
