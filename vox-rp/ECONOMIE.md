# Vox RP : l'économie

L'objectif : une économie **réaliste et progressive**. Personne ne devient millionnaire en une soirée.
Tous les chiffres du serveur sont ici, avec le fichier où les régler.

## Le principe

- **L'argent propre** (liquide et banque) vient des métiers légaux : salaires Qbox et primes.
- **L'argent sale** (`black_money`) vient de l'illégal. Il sert à payer l'indic, le fournisseur d'armes, le marchand
  mystère… mais pas à acheter une voiture ou une maison.
- **Pour le rendre propre, il faut le blanchir**, et le blanchiment est tenu par **un groupe** (le cartel par défaut).
  Les autres criminels doivent passer par lui.
- **La réputation criminelle** : on commence petit, les gros coups se débloquent avec l'expérience.

## Le blanchiment (`vox_economie/config.lua`)

| Règle | Valeur |
|---|---|
| Qui | Les membres du groupe `cartel` (gang ou métier Qbox), dans leur blanchisserie cachée |
| Frais du système | 20 % (le groupe ajoute sa part en RP : conseil 15 %, donc ~35 % de perte au total) |
| Plafond | 100 000 $ d'argent sale par 24 h, pour tout le groupe |
| Minimum | 1 000 $ par opération |
| Versements | L'argent propre arrive en 6 versements, un toutes les 5 minutes, sur le compte en banque |

Exemple : 60 000 $ sales → 48 000 $ propres versés en 30 minutes (8 000 $ toutes les 5 min).

## La réputation criminelle (`vox_economie/config.lua`)

| Niveau | Nom | Points | Débloque |
|---|---|---|---|
| 1 | Petite frappe | 0 | Deal de rue, supérettes, plantations, enlèvements |
| 2 | Dealer | 100 | Le labo de synthèse |
| 3 | Braqueur | 300 | Le trafic d'armes, la bijouterie |
| 4 | Pro | 700 | Les banques |
| 5 | Caïd | 1 500 | La descente au commissariat |
| 6 | Parrain | 3 000 | (le respect) |

Points gagnés : 1 par unité vendue dans la rue, 10 par supérette, 5 par sac de convoi, 10 par largage,
8 par cuisson, 5 par arme assemblée, 10 par livraison d'armes récupérée, et pour chaque braqueur présent
40 (bijouterie), 80 (banque), 100 (commissariat). `/reputation` affiche son niveau.

En pratique : il faut une à deux semaines de jeu régulier pour atteindre les banques.

## Ce que rapporte l'illégal (argent sale)

| Activité | Gain | Limite | Coût de préparation |
|---|---|---|---|
| Vente de rue | Cannabis 60-110 $/unité, cristal 180-300 $/unité (+20 % sur son territoire, +50 % en soirée bonus) | Un même passant toutes les 10 min, 1 policier minimum | Produire ou acheter la marchandise |
| Plantation | 3 à 8 cannabis par plant (selon la qualité), en 2 h | 8 plants par personnage | Graines, eau, engrais |
| Synthèse | Jusqu'à 10 cristal par cuisson | 1 cuisson à la fois par labo | 2 800 $ d'ingrédients + clé du labo (15 000 $) |
| Supérette | 1 500 à 3 500 $ | 3 par 24 h sur le serveur, 2 policiers | Une arme |
| Convoi de fonds | 4 sacs de 2 500 à 4 000 $ | Événement rare, 3 policiers | — |
| Largage | 4 000 à 9 000 $ ou du matériel | Événement rare | — |
| Bijouterie | 12 vitrines de 1 500 à 3 000 $ (à partager) | 1 par 24 h, 4 policiers, équipe de 3 | Repérage 8 000 $ + carte d'accès |
| Banque | 6 casiers de 8 000 à 14 000 $ (à partager) | 1 par semaine, 5 policiers, équipe de 4 | Repérage 20 000 $ + thermite 6 000 $ + perceuse 10 000 $ + carte |
| Commissariat | 3 saisies au hasard | 1 par mois, 6 policiers, équipe de 4 | Plan 30 000 $ + carte d'accès |
| Armes | Revente aux joueurs (RP) | 1 commande / 30 min | Caisse de pièces 6 000 $ ou 12 000 $ |

Exemple d'une banque réussie à 4 : environ 66 000 $ sales en moyenne, moins ~36 000 $ de préparation,
soit ~7 500 $ sales chacun… puis ~35 % de perte au blanchiment. Gros risque, gain correct, pas de fortune.

## Ce que rapportent les métiers légaux (argent propre)

| Prime | Montant | Fichier |
|---|---|---|
| Ambulancier : patient stabilisé / transporté à l'hôpital | 200 $ / 150 $ | `vox_ems/config.lua` |
| Accident : soin / épave dégagée / zone sécurisée | 300 $ / 250 $ / 150 $ | `vox_events/config.lua` |
| Feu de forêt : foyer éteint (police) | 200 $ | `vox_events/config.lua` |
| Saisies police : plant / largage / livraison d'armes | 100 $ / 500 $ / 750 $ | `vox_plantations`, `vox_events`, `vox_armes` |
| Colis mystère | 500 à 1 500 $ | `vox_events/config.lua` |

**Les salaires** se règlent dans Qbox (`qbx_core/shared/jobs.lua`, montant par grade, versé à intervalle régulier).
Conseil : viser **300 à 900 $ par heure de service** selon le grade, et des prix de véhicules et de logements
cohérents (une voiture d'occasion = quelques jours de travail, une voiture de sport = plusieurs semaines).

## Pour équilibrer

1. Commence avec ces valeurs pendant la bêta.
2. Regarde combien d'argent circule au bout d'une semaine (le plus riche, la moyenne).
3. Si ça va trop vite : baisse les butins et les prix de vente de rue de 10-20 %, ou monte les frais de blanchiment.
   Si ça va trop lentement : fais l'inverse. Change peu à la fois.
