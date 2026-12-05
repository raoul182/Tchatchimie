# Tchatchimie 0.3.0-alpha8 — compte rendu

## Intégration du médaillon

- L’alpha7 installée, sa source et les fichiers SavedVariables `Tchatchimie.lua*` ont été archivés avant modification dans `backups/Tchatchimie-before-alpha8-20261204-044210`.
- Le médaillon mesure maintenant 78 × 78, comme la hauteur des onglets. Il est ancré exactement au bord inférieur gauche de la barre d’onglets.
- L’onglet sélectionné conserve sa largeur `leftWidth`, qui est également la position du séparateur vertical. Sa partie proche du médaillon utilise une découpe incurvée fixe de 78 px ; le corps horizontal s’étend par texture étirable, sans étirer la courbe.
- Le bandeau lumineux associe une courbe et une bande basse séparées. La courbe garde ses proportions et se teinte avec l’onglet actif.
- Le médaillon sépare son disque teintable, son cerclage doré et sa lettre T blanche inclinée avec relief. Le raccord lumineux reprend la couleur active.
- Les cinq variantes ont été composées dans `References/Tchatchimie_Alpha8_Preview.png` puis inspectées avant leur intégration. Le générateur des textures est conservé dans `source/phase2-graphical/tools/build-alpha8-medallion-preview.ps1`.
- Seuls `Bootstrap.lua`, `BottomBar.lua`, `Window.lua`, le TOC, le README et les ressources du médaillon/raccord changent dans le paquet runtime. Les autres éléments de l’alpha7 restent inchangés.

## Validation technique

- `luac` 5.1.5 valide les sept modules Lua déclarés dans le TOC, dans l’ordre du TOC.
- Les huit nouvelles textures sont des TGA true-color 32 bits avec alpha. Les dimensions sont fixes pour le disque et les courbes ; les bandes horizontales étirables ne portent pas de détail courbe.
- Les échantillons de transparence confirment un centre transparent pour le cerclage, un disque colorable opaque au centre et des coins transparents autour du disque.
- Le chargement des modules et les dépendances restent dans le même ordre que l’alpha7. Aucun nouveau module Lua n’est ajouté.

## Limites

Ces contrôles ne prouvent pas le rendu exact avec l’échelle UI ni la disponibilité de chaque méthode graphique dans le client Forever. La vérification finale des proportions, de la continuité avec le cadre et du clic sur chaque onglet doit être faite en jeu. L’aperçu reste hors phase 3 : aucun événement de chat ni envoi de message n’est ajouté.
