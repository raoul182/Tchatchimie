# Référence graphique obligatoire

La maquette graphique officielle et définitive de Tchatchimie est la référence de conception obligatoire pour chaque élément d’interface :

`References/Tchatchimie_Maquette_Officielle.png`

Consulter l’image avant chaque création ou modification graphique et comparer régulièrement le résultat à cette référence. La reproduire aussi fidèlement que possible dans WoW Forever ; ce n’est pas une simple inspiration. Ne prendre aucune liberté graphique importante sans autorisation explicite.

Respecter le style classique de WoW : bordures dorées, fonds sombres, ornements sobres, proportions et disposition de la maquette, couleurs emblématiques des onglets, logo circulaire T, avatars, bulles de conversation symétriques, champ de saisie et bouton Envoyer. Privilégier les textures, polices, bordures et icônes natives du client lorsqu’elles conviennent.

En cas de contradiction avec des travaux antérieurs, la maquette prévaut. Ne pas réintroduire les anciens effets de parchemin, d’enveloppe ou de fumée ni les anciennes interfaces expérimentales. Ne pas masquer définitivement le chat natif avant validation en jeu de son remplacement. Ne pas publier sur GitHub sans autorisation.

Ne commencer la refondation qu’après réception du cahier des charges fonctionnel complet.

## Validation Lua obligatoire avant installation

Avant chaque installation ou mise à jour de Tchatchimie dans le dossier AddOns, lire le fichier TOC de la version candidate et valider syntaxiquement chacun des fichiers `.lua` qu’il déclare, dans le même ordre de chargement, avec un validateur configuré pour Lua 5.1 (ou le dialecte effectivement utilisé par WoW Forever). Ne pas se contenter d’un contrôle d’accolades ou d’une inspection visuelle.

Rapporter séparément : (1) le résultat de l’analyse syntaxique hors jeu, (2) le contrôle des dépendances et de l’ordre des modules, et (3) les limites restantes concernant les API et le comportement réel dans le client Forever. La validation syntaxique ne prouve pas la disponibilité d’une API ni le bon fonctionnement en jeu.
