Config = {}

-- Qui peut mettre en garde à vue (policiers en service)
Config.Police = { types = { 'leo' }, noms = { 'police', 'sheriff' } }

-- Qui peut condamner à la prison (après un jugement) : policiers en service et juges
Config.Juges = { types = { 'leo' }, noms = { 'police', 'sheriff', 'judge' } }

-- Distance maximum (mètres) entre l'agent et la personne au moment de la sanction
Config.DistanceSanction = 15.0

---------------------------------------------------------------------------
-- Garde à vue : pour les petits délits, quelques minutes en cellule au commissariat
---------------------------------------------------------------------------
Config.GardeAVue = {
    MaxMinutes = 20,
    -- Cellules du commissariat de Mission Row (à vérifier en jeu, à corriger avec /justice_pos)
    Cellules = {
        vector4(460.08, -994.12, 24.91, 270.0),
        vector4(459.53, -998.01, 24.91, 270.0),
        vector4(459.53, -1001.66, 24.91, 270.0),
    },
    RayonCellule = 4.0,  -- au-delà, on est ramené dans la cellule (pas d'évasion en garde à vue)
    Sortie = vector4(434.12, -981.82, 30.71, 90.0),
}

---------------------------------------------------------------------------
-- Prison de Bolingbroke : pour les faits graves, après un jugement
---------------------------------------------------------------------------
Config.Prison = {
    MinutesParMois = 1,  -- 1 mois de prison en RP = 1 minute réelle
    MaxMois = 120,
    Arrivee = {
        vector4(1661.05, 2524.68, 45.56, 260.55),
        vector4(1650.81, 2540.58, 45.56, 230.44),
        vector4(1673.08, 2519.82, 45.56, 229.54),
        vector4(1697.11, 2525.56, 45.56, 187.21),
    },
    Centre = vector3(1690.0, 2560.0, 45.5),
    Rayon = 190.0,        -- sortir de cette zone = évasion
    Evasion = true,       -- false = on est ramené dans la cour si on sort
    Sortie = vector4(1848.13, 2586.05, 45.67, 269.5),
    -- Corvées : chaque corvée réduit la peine
    Travaux = {
        vector3(1761.46, 2540.41, 45.56),
        vector3(1718.54, 2527.80, 45.56),
        vector3(1700.20, 2474.81, 45.56),
        vector3(1664.83, 2501.58, 45.56),
        vector3(1621.62, 2509.30, 45.56),
        vector3(1627.94, 2538.39, 45.56),
        vector3(1625.10, 2575.99, 45.56),
    },
    DureeTravail = 10,     -- secondes
    ReductionTravail = 1,  -- minutes de peine en moins par corvée
    RechargeTravail = 30,  -- secondes entre deux corvées
}
