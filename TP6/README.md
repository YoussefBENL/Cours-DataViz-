# Émissions de CO2 par pays : une même donnée, plusieurs interprétations

Analyse réalisée en R sur les données de Our World in Data (`owid-co2-data.csv`, https://github.com/owid/co2-data) pour voir comment le choix d'un indicateur ou d'une période change la lecture des résultats.

Problématique : quels pays émettent le plus de CO2, et comment l'interprétation évolue-t-elle selon ce qu'on choisit de représenter ?

Application Shiny en ligne : https://ben-ltaief.shinyapps.io/co2-goldenviz/

## Données

J'ai utilisé l'année complète la plus récente du jeu de données (2025).
Le CSV brut mélange les pays avec des agrégats régionaux (World, Asia, OECD, etc.). J'ai donc gardé uniquement les lignes avec un code ISO à 3 lettres (hors `OWID_`) pour éviter les doubles comptes. Pour les calculs par habitant, j'ai filtré les pays d'au moins 1 million d'habitants pour ne pas fausser le classement avec des micro-États.

## 1. Volume total vs émissions par habitant (2025)

![Top 10 émissions totales](images/01_top10_total.png)

En volume brut, la Chine (12 418 Mt), les États-Unis (5 036 Mt) et l'Inde (3 203 Mt) sont loin devant. Ce classement reflète surtout la taille de la population et le poids industriel.

![Top 10 émissions par habitant](images/02_top10_per_capita.png)

Quand on rapporte les émissions au nombre d'habitants, le classement change complètement : le Qatar (31,5 t/hab), Bahreïn (22,5 t/hab) et le Koweït (22,5 t/hab) passent en tête. L'Inde (2,2 t/hab) disparaît du top 10 et la Chine (8,8 t/hab) passe nettement sous les États-Unis (14,5 t/hab).

## 2. Impact de la période : 2025 vs cumul depuis 1850

![Cumul historique depuis 1850](images/03_cumul_historique_1850.png)

Sur une seule année, la Chine émet plus du double des États-Unis. Mais si on regarde le cumul depuis 1850, les États-Unis restent premiers (439 Gt) devant la Chine (298 Gt) et l'Allemagne (96 Gt). Le choix de la période change donc la lecture de la responsabilité historique.

## 3. Limites des données et biais

- Émissions territoriales uniquement : le fichier principal ne réattribue pas les émissions importées via les biens manufacturés (fabriqués dans un pays, consommés dans un autre).
- Effet des petits États : sans seuil de population, quelques micro-États dominent artificiellement les ratios par habitant.
- Agrégats mélangés : si on oublie de filtrer les lignes sans code ISO-3, les totaux et classements sont faux.
- Séries incomplètes : certains pays ont des années manquantes.
- Effet d'échelle : tronquer l'axe Y ou zoomer sur une courte période donne l'illusion d'une variation beaucoup plus forte qu'elle ne l'est.

## 4. Version améliorée (GoldenViz)

![Graphique GoldenViz](images/04_goldenviz_synthese.png)

Ce graphique regroupe les trois dimensions ensemble (population en échelle log, émissions par habitant à base 0, et volume total représenté par l'aire des bulles) en appliquant les règles GoldenViz (https://goldenviz.org/fr/) :

- Titre qui donne directement le message principal, avec l'année et le filtre en sous-titre / note.
- Axes et unités explicites, échelle logarithmique annoncée sur X et axe Y démarrant à 0.
- Palette Okabe-Ito (lisible pour les personnes daltoniennes) sur les 5 pays suivis, et gris neutre transparent pour le reste afin d'éviter le bruit visuel.
- Étiquetage direct des pays mis en avant pour ne pas avoir à lire une légende.

## Lancer le projet

- `app.R` : application Shiny interactive (4 onglets).
- `generate_plots.R` : script qui génère les 4 images dans `images/`.

```r
shiny::runApp("app.R")
```
