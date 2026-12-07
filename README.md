# Tchatchimie 0.6.0-alpha22

Addon de conversations pour WoW Forever. Le paquet source correspond à la version installée et validée localement.

L’alpha22 conserve l’état du panneau de configuration lors des reconstructions nécessaires et évite les reconstructions de navigation sans changement de routage. Elle corrige aussi les trois états du médaillon T, l’affichage des icônes de notification, la désactivation réelle des bordures de bulles et les tailles minimales de police.

Le diagnostic, les modifications, les validations et le protocole de vérification en jeu sont décrits dans [CORRECTIF-ALPHA22.md](CORRECTIF-ALPHA22.md).

Avant installation, valider les fichiers Lua déclarés par le TOC avec `tools/validate-lua.ps1` et un compilateur Lua 5.1. La validation hors jeu ne remplace pas les essais dans le client WoW Forever.

La phase 6.5.4 n’a pas commencé; poursuivre après la validation en jeu de l’alpha22.
