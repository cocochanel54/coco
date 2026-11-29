# Boutique de modèles Excel / Google Sheets

Objectif : vendre des modèles de tableurs sur Etsy et ajouter des produits régulièrement.
Chaque produit en ligne continue de se vendre, donc les ventes s'additionnent au fil des mois.

## Produits

| Produit | Fichier à vendre | Prix conseillé | État |
|---|---|---|---|
| Planificateur de budget 2027 | `budget/Budget_2027.xlsx` | 5,90 € | Prêt |
| Menus de la semaine & liste de courses | `menus/Menus_et_courses.xlsx` | 4,90 € | Prêt |
| Objectifs d'épargne & défi 52 semaines | `epargne/Epargne_defi_52_semaines.xlsx` | 3,90 € | Prêt |
| Comptes à deux | `comptes/Comptes_a_deux.xlsx` | 4,90 € | Prêt |
| Organisation de mariage | `mariage/Organisation_mariage.xlsx` | 7,90 € | Prêt |
| Pack des 4 modèles | `pack/Pack_4_modeles.zip` | 12,90 € | Prêt |

- Les textes des annonces (titres, descriptions, mots-clés) sont dans [`annonces.md`](annonces.md).
- Chaque dossier contient aussi une version `_exemple` remplie, offerte en bonus avec le fichier vierge.
- `photos/` : les photos des annonces (2700 × 2025 px), régénérées par `python3 photos/make_photos.py`.
- `pack/build_pack.py` : refait le ZIP du pack après une modification d'un modèle.
- `commun.py` : couleurs, police et mode d'emploi partagés, pour que tous les produits se ressemblent.
- Pour tout refabriquer (français, $ et £, pack) : `python3 build_all.py`.
- Pour régénérer un produit : `python3 <dossier>/build_<produit>.py` (le budget accepte une année : `python3 budget/build_budget.py 2028`).

## Versions en anglais (`en/`)

| Product | Fichiers | Photos | État |
|---|---|---|---|
| Budget Planner 2027 | `en/budget/` ($ et £, + exemples) | `photos/en/budget/` | Prêt |
| 52-Week Money Challenge & Savings Goals | `en/epargne/` | `photos/en/epargne/` | Prêt |
| Shared Expenses for Two | `en/comptes/` | `photos/en/comptes/` | Prêt |
| Weekly Meal Planner & Grocery List | `en/menus/` (mesures US et métriques) | `photos/en/menus/` | Prêt |
| Wedding Planner | `en/mariage/` | `photos/en/mariage/` | Prêt |

- Textes des annonces en anglais : [`en/listings.md`](en/listings.md).
- Fabriquer une version anglaise : `BOUTIQUE_LANG=en BOUTIQUE_CUR=USD python3 budget/build_budget.py` (ou `GBP`).
- Photos en anglais : `BOUTIQUE_LANG=en python3 photos/make_photos.py`.
- Les textes des modèles sont écrits `T("français", "English")` : la même logique sert aux deux langues.

## Prochaines étapes

1. Ouvrir la boutique Etsy et publier les annonces (avant janvier, la meilleure période).
2. Publier les 5 annonces en anglais (voir `en/listings.md`).
3. Nouveaux produits possibles : suivi des dettes, planning ménage, suivi d'habitudes,
   planificateur de voyage, pack anglais des 4 modèles « maison ».
