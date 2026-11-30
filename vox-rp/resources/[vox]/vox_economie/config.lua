Config = {}

---------------------------------------------------------------------------
-- Blanchiment : tenu par UN groupe (le cartel par défaut).
-- Seuls ses membres font tourner la machine. Les autres criminels doivent passer par eux
-- et négocier leur prix en RP (conseil : 15 %, pour ~35 % de perte au total).
---------------------------------------------------------------------------
Config.Blanchiment = {
    Groupe = 'cartel',                                -- gang ou métier Qbox
    Position = vector3(1121.90, -3195.34, -40.40),    -- la machine, dans la blanchisserie cachée (vox_labos)
    Rayon = 4.0,
    ArgentSale = 'black_money',
    Frais = 20,               -- % perdus en frais de « société écran »
    PlafondJour = 100000,     -- argent sale blanchi maximum par 24 h, pour tout le groupe
    Minimum = 1000,           -- par opération
    Tranches = 6,             -- l'argent propre arrive en 6 versements…
    IntervalleTranches = 5,   -- …un toutes les 5 minutes, sur le compte en banque
}

---------------------------------------------------------------------------
-- Réputation criminelle : on commence petit, les gros coups se débloquent avec l'expérience
---------------------------------------------------------------------------
Config.Reputation = {
    -- Expérience nécessaire pour chaque niveau (1 à 6)
    Niveaux = { 0, 100, 300, 700, 1500, 3000 },
    Noms = { 'Petite frappe', 'Dealer', 'Braqueur', 'Pro', 'Caïd', 'Parrain' },
    -- Niveau minimum pour chaque activité (le deal et les supérettes sont ouverts à tous)
    Activites = { labo = 2, armes = 3, bijouterie = 3, banque = 4, commissariat = 5 },
    Labels = {
        labo = 'le labo de synthèse',
        armes = 'le trafic d\'armes',
        bijouterie = 'la bijouterie',
        banque = 'les banques',
        commissariat = 'la descente au commissariat',
    },
    -- Expérience gagnée
    Gains = {
        vente = 1,          -- par unité vendue dans la rue
        superette = 10,
        convoi = 5,         -- par sac du convoi
        largage = 10,
        synthese = 8,
        assemblage = 5,
        livraison = 10,     -- livraison d'armes récupérée
        bijouterie = 40,    -- pour chaque braqueur présent
        banque = 80,
        commissariat = 100,
    },
}
