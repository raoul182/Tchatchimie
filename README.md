# Tchatchimie — aperçu graphique 0.3.0-alpha8

L’alpha8 intègre le médaillon T à la barre inférieure. Son diamètre reste égal à la hauteur des onglets (78 unités), et la partie sélectionnée garde exactement la largeur de la colonne gauche. Les raccords colorés reposent sur des textures à alpha séparées et une bande extensible qui ne déforme pas la courbe. La planche de prévisualisation des cinq couleurs se trouve dans `References/Tchatchimie_Alpha8_Preview.png`.

Avant toute installation, le script `tools/validate-lua.ps1` à la racine du projet valide chaque module Lua listé par le TOC avec `luac` 5.1.

Cette base est indépendante des anciens modules : son fichier TOC ne charge aucun ancien Lua et déclare une SavedVariable neuve (`TchatchimieV3DB`). Les anciens fichiers restent dans le dépôt et dans l’archive datée.

Les panneaux sont compatibles avec les frames Blizzard qui héritent d’un template de fond. Si les méthodes de fond ne sont pas présentes sur une frame brute, le rendu utilise des textures simples au lieu d’appeler une méthode absente. La fenêtre est construite à la demande par `/tc`; une erreur de construction est interceptée et le cadre partiel est nettoyé.

L’alpha7 simplifie les en-têtes de conversation en affichant uniquement le nom complet et l’heure, avec le nom coloré selon la classe. Les portraits restent des icônes de race et de sexe. Les bulles gardent leur largeur dynamique ; les messages consécutifs d’un même personnage restent rapprochés et les changements d’interlocuteur sont davantage espacés. Le fond est maintenant anthracite opaque avec une colonne latérale légèrement différenciée.

L’aperçu n’écoute aucun événement de chat et n’envoie rien. Les textes, noms, niveaux, heures, onglets et compteurs visibles sont fictifs. Le champ accepte une saisie locale, mais le bouton Envoyer affiche un rappel et ne transmet ni ne conserve de message.

## Modules chargés

- `Bootstrap.lua` : commande `/tc`, démarrage et nouvelle base SavedVariables.
- `DemoData.lua` : contenu d’aperçu séparé de toute future réception réelle.
- `Widgets.lua` : textes, panneaux et défilement.
- `Sidebar.lua` : catégories, canaux, chuchotement et compteurs fictifs.
- `Conversation.lua` : titre, bulles, en-têtes et portraits d’aperçu.
- `BottomBar.lua` : onglets colorés, compteurs, réglages et verrouillage visuels.
- `Window.lua` : assemblage de la fenêtre, composition et logo.

## Ressources

Le panneau et les polices réutilisent les chemins du client déjà cités dans les extraits FrameXML conservés (`GameFontNormal`, `GameFontHighlight`, `Interface\\Tooltips\\UI-Tooltip-Border`, `Interface\\DialogFrame\\UI-DialogBox-Background` et les icônes de portraits). Le paquet alpha3 ajoute neuf textures TGA locales pour les coins, le médaillon T, l’engrenage, le cadenas et l’avion en papier. Elles évitent de dépendre d’identifiants d’icônes dont la présence dans le build Forever n’a pas été vérifiée.

Les chemins d’icônes de conversation restent des ressources candidates à confirmer par la capture en jeu.

## Affichage

Après activation de l’addon, taper `/tc` ou `/tchatchimie` affiche ou masque l’aperçu. Le chat natif n’est ni caché ni modifié.

Cette version est une étape graphique : les menus, le déplacement verrouillé, le redimensionnement, l’envoi, les véritables conversations et le routage seront développés séparément après comparaison de la capture en jeu.
