# Consommation d'électricité et de gaz en France (Agence ORE)

Application en ligne : https://ben-ltaief.shinyapps.io/ProjetDataVizYoussefBENLTAIEF/

Application R Shiny réalisée à partir des données ouvertes de l'Agence ORE pour analyser l'évolution de la consommation d'électricité et de gaz selon les territoires, les secteurs d'activité et les années.

## Exécuter l'application en local

1. Télécharger le fichier app.R depuis ce dépôt.
2. Ouvrir app.R dans RStudio (packages requis : shiny, dplyr, ggplot2, scales, jsonlite).
3. Cliquer sur Run App en haut à droite de l'éditeur.

## Démarche et résultats principaux

- Évolution temporelle : L'électricité reste la première source d'énergie sur l'ensemble de la période. On observe un creux ponctuel en 2020 lié au ralentissement d'activité, puis une baisse nette à partir de 2022 sur les deux filières, particulièrement marquée sur le gaz naturel.
- Répartition sectorielle : Le résidentiel et l'industrie concentrent la majorité de la demande. L'industrie consomme surtout du gaz pour ses procédés thermiques, alors que le résidentiel et le tertiaire reposent principalement sur l'électricité.
- Disparités territoriales : En volume brut (GWh), les départements les plus peuplés ou fortement industrialisés arrivent en tête. Ramener la consommation au nombre de sites (MWh/site) permet de corriger l'effet démographique et de mettre en avant les territoires à forte densité industrielle.

## Règles d'intégrité graphique appliquées (GoldenViz)

1. Règle 17 (Axe Y démarrant à zéro) : Les axes verticaux démarrent à 0 afin de préserver la proportionnalité visuelle des variations.
2. Règle 18 (Suppression des doubles axes Y) : L'électricité et le gaz sont exprimés dans une unité commune (TWh ou GWh) sur une échelle verticale unique.
3. Règle 20 (Alternative aux diagrammes circulaires) : La répartition sectorielle utilise un diagramme en barres horizontales triées plutôt qu'un camembert.
4. Règle 21 (Historique complet par défaut) : Le filtre temporel couvre par défaut toutes les années disponibles pour éviter tout découpage biaisé.
5. Règle 22 (Normalisation relative) : Un sélecteur permet de basculer du volume total (GWh) à la consommation moyenne par site (MWh/site) afin de neutraliser l'effet de taille démographique entre départements.
6. Règle 23 (Choix des couleurs) : Utilisation d'un contraste bleu/orange accessible aux personnes daltoniennes et d'un dégradé monochrome bleu pour le classement départemental.
