Config = {}

---------------------------------------------------------------------------
-- Le directeur : il choisit tout seul quand lancer un événement
---------------------------------------------------------------------------
Config.Directeur = {
    Auto = true,          -- false = seulement quand le staff lance un événement (/event)
    PremierDelai = 10,    -- minutes après le démarrage du serveur avant le premier événement
    IntervalleMin = 15,   -- minutes minimum entre deux tentatives
    IntervalleMax = 30,   -- minutes maximum entre deux tentatives
    MaxEnMemeTemps = 2,   -- événements en même temps au maximum
}

---------------------------------------------------------------------------
-- Qui compte comme policier, ambulancier ou mécano (type ou nom du métier Qbox)
---------------------------------------------------------------------------
Config.Metiers = {
    police = { types = { 'leo' }, noms = { 'police', 'sheriff' } },
    ems = { types = { 'ems' }, noms = { 'ambulance' } },
    mecano = { types = { 'mechanic' }, noms = { 'mechanic', 'bennys' } },
}

-- Compte où l'argent des récompenses est versé ('cash' = liquide, 'bank' = banque)
Config.TypeArgent = 'cash'

-- Ressource qui gère la météo du serveur :
--   'auto'           = détection automatique
--   'qb-weathersync' = utilise ses fonctions pour la tempête et la panne
--   'vox'            = vox_events force lui-même la météo et la panne chez chaque joueur
Config.Meteo = { Ressource = 'auto' }

---------------------------------------------------------------------------
-- Lieux de départ des événements. Le jeu cherche ensuite la rue ou le
-- trottoir le plus proche. Ajoute les tiens avec /coords en jeu.
---------------------------------------------------------------------------
Config.Lieux = {
    { nom = 'Legion Square', coords = vector3(195.17, -933.77, 30.69) },
    { nom = 'Alta', coords = vector3(-269.40, -955.30, 31.22) },
    { nom = 'Pillbox Hill', coords = vector3(298.62, -584.54, 43.26) },
    { nom = 'Strawberry', coords = vector3(340.97, -1396.33, 32.51) },
    { nom = 'l\'aéroport', coords = vector3(-1037.74, -2738.04, 20.17) },
    { nom = 'Sandy Shores', coords = vector3(1839.44, 3672.71, 34.28) },
    { nom = 'Paleto Bay', coords = vector3(-247.76, 6331.23, 32.43) },
}

---------------------------------------------------------------------------
-- Les événements (durées et recharges en minutes)
--   Poids    : plus il est grand, plus l'événement tombe souvent
--   Recharge : temps minimum avant que le même événement revienne
---------------------------------------------------------------------------
Config.Evenements = {
    colis = {
        Actif = true,
        Poids = 3,
        Duree = 20,
        Recharge = 30,
        MinJoueurs = 3,
        RayonZone = 200.0,    -- taille du cercle affiché sur la carte
        Ecart = 120.0,        -- le colis est caché jusqu'à cette distance du lieu
        DureeOuverture = 5,   -- secondes pour ouvrir le colis
        Modele = 'prop_cs_cardbox_01',
        -- Une récompense est tirée au sort (les objets doivent exister dans ox_inventory)
        Recompenses = {
            { poids = 6, argent = { 500, 1500 } },
            { poids = 2, objet = 'lockpick', quantite = 3 },
            { poids = 2, objet = 'armour', quantite = 1 },
            -- Rares : pour préparer les gros braquages
            { poids = 1, objet = 'carte_acces', quantite = 1 },
            { poids = 1, objet = 'telephone_jetable', quantite = 1 },
        },
    },

    accident = {
        Actif = true,
        Poids = 2,
        Duree = 25,
        Recharge = 40,
        MinJoueurs = 4,
        MinSecours = 1,       -- au moins 1 policier, ambulancier ou mécano en service
        Victimes = { 1, 3 },  -- nombre de blessés (minimum, maximum)
        Vehicules = { 'blista', 'asea', 'premier', 'sultan', 'bison', 'minivan' },
        ModelesVictimes = { 'a_m_y_business_01', 'a_f_y_tourist_01', 'a_m_m_farmer_01', 'a_f_m_bevhills_01' },
        DureeSoin = 8,        -- secondes
        DureeDegagement = 10, -- secondes
        Primes = { soin = 300, degagement = 250, police = 150 },
        -- Sans ambulancier en service, les civils peuvent faire les premiers secours
        SoinsCivilsSansEms = true,
        PrimeCivile = 100,
    },

    convoi = {
        Actif = true,
        Poids = 1,
        Duree = 30,
        Recharge = 120,
        MinJoueurs = 6,
        MinPolice = 3,            -- pas de convoi sans assez de policiers pour le défendre
        DistanceMin = 1500.0,     -- distance minimum entre le départ et l'arrivée (mètres)
        DistanceMax = 4500.0,
        DistanceArrivee = 60.0,
        Vehicule = 'stockade',
        ModeleGarde = 's_m_m_armoured_01',
        Arme = 'WEAPON_PISTOL',
        -- ObjetCharge = 'thermite', -- décommenter pour exiger un objet pour faire sauter les portes
        DureeCharge = 8,          -- secondes pour poser la charge
        DelaiExplosion = 30,      -- secondes avant que les portes sautent
        Sacs = 4,
        DureeSac = 6,             -- secondes pour prendre un sac
        ArgentParSac = { 2500, 4000 },
        ObjetArgent = 'black_money', -- argent sale (si l'objet n'existe pas, c'est du liquide)
    },

    largage = {
        Actif = true,
        Poids = 1,
        Duree = 20,
        Recharge = 60,
        MinJoueurs = 4,
        MinPolice = 1,
        RayonZone = 250.0,
        Ecart = 250.0,          -- la caisse tombe jusqu'à cette distance du lieu choisi
        DureeOuverture = 10,
        PrimeSaisie = 500,      -- prime du policier qui saisit la caisse
        Modele = 'prop_box_wood02a_pu',
        -- Coins de campagne où l'avion largue sa cargaison
        Lieux = {
            { nom = 'Sandy Shores', coords = vector3(1839.44, 3672.71, 34.28) },
            { nom = 'Grapeseed', coords = vector3(1697.87, 4922.96, 42.06) },
            { nom = 'Harmony', coords = vector3(549.13, 2670.85, 42.16) },
            { nom = 'la Route 68', coords = vector3(1165.17, 2710.88, 38.16) },
            { nom = 'la Senora Freeway', coords = vector3(2677.47, 3279.76, 55.24) },
            { nom = 'Paleto Bay', coords = vector3(-247.76, 6331.23, 32.43) },
        },
        -- quantite = { min, max } pour un nombre au hasard
        Recompenses = {
            { poids = 5, objet = 'black_money', quantite = { 4000, 9000 } },
            { poids = 2, objet = 'thermite', quantite = 1 },
            { poids = 1, objet = 'carte_acces', quantite = 1 },
            { poids = 2, objet = 'telephone_jetable', quantite = 1 },
        },
    },

    marchand = {
        Actif = true,
        Poids = 1,
        Duree = 15,
        Recharge = 90,
        MinJoueurs = 4,
        Ecart = 80.0,
        Modele = 's_m_y_dealer_01',
        Paiement = 'black_money', -- il ne prend que l'argent sale
        Articles = {
            { Objet = 'carte_acces', Label = 'Carte d\'accès', Prix = 15000, Stock = 1, Icone = 'id-card' },
            { Objet = 'telephone_jetable', Label = 'Téléphone jetable', Prix = 3000, Stock = 2, Icone = 'mobile-screen' },
            { Objet = 'thermite', Label = 'Thermite', Prix = 5000, Stock = 2, Icone = 'fire' },
            { Objet = 'lockpick', Label = 'Crochet', Prix = 300, Stock = 10, Icone = 'key' },
        },
    },

    bonus = {
        Actif = true,
        Poids = 1,
        Duree = 30,
        Recharge = 120,
        MinJoueurs = 5,
        -- Un bonus est tiré au sort. genre = 'deal' (vente de rue) ou 'recolte' (plantations)
        Genres = {
            { genre = 'deal', multiplicateur = 1.5, titre = 'Soirée chaude', texte = 'Ce soir, la rue paie 50 % de plus pour la marchandise. Ça dure 30 minutes.' },
            { genre = 'recolte', multiplicateur = 1.5, titre = 'Récolte abondante', texte = 'Pendant 30 minutes, les plants donnent 50 % de récolte en plus.' },
        },
    },

    incendie = {
        Actif = true,
        Poids = 1,
        Duree = 25,
        Recharge = 90,
        MinJoueurs = 4,
        MinPolice = 1,          -- ce sont les policiers qui éteignent les feux
        FoyersDepart = 5,
        FoyersMax = 12,         -- le feu se propage jusqu'à ce nombre de foyers
        Propagation = 90,       -- secondes entre deux nouveaux foyers si on ne fait rien
        RayonFeu = 35.0,
        DureeExtinction = 6,    -- secondes pour éteindre un foyer
        Prime = 200,            -- par foyer éteint, pour le policier
        CivilsSansPolice = true, -- s'il n'y a plus de policier en service, les civils peuvent aider
        -- Zones boisées (le feu est posé au sol automatiquement, à vérifier en jeu)
        Lieux = {
            { nom = 'la forêt de Paleto', coords = vector3(-560.0, 5450.0, 60.0) },
            { nom = 'Raton Canyon', coords = vector3(-950.0, 4350.0, 150.0) },
            { nom = 'les collines de Tongva', coords = vector3(-1650.0, 1900.0, 150.0) },
            { nom = 'le Grand Senora', coords = vector3(1600.0, 2900.0, 50.0) },
            { nom = 'les pentes du mont Chiliad', coords = vector3(450.0, 5550.0, 650.0) },
        },
    },

    panne = {
        Actif = true,
        Poids = 1,
        Duree = 6,
        Recharge = 60,
        MinJoueurs = 5,
    },

    tempete = {
        Actif = true,
        Poids = 1,
        Duree = 20,
        Recharge = 90,
        MinJoueurs = 1,
        Meteo = 'THUNDER',       -- météo pendant la tempête
        MeteoApres = 'CLEARING', -- météo quand elle s'éloigne
        ChancePanne = 35,        -- % de chance que la foudre provoque une panne de courant
        BonusAccident = 3,       -- les accidents tombent 3 fois plus souvent pendant la tempête
    },
}

-- Événements annoncés par le staff (/eventstaff) : durée d'affichage sur la carte, en minutes
Config.EvenementStaff = { Duree = 120 }
