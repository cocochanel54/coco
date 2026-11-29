Config = {}

-- Les types de braquage et leurs règles
--   Limite / Periode : nombre de braquages maximum sur tout le serveur pendant la période (en heures)
--   MinPolice        : policiers en service nécessaires
--   Duree            : secondes à tenir sur place pendant que le commerçant vide la caisse
--   RechargeMagasin  : minutes avant qu'un même magasin puisse être rebraqué
--   Butin            : argent sale gagné (minimum, maximum)
Config.Types = {
    superette = {
        Label = 'supérette',
        Limite = 3,
        Periode = 24,
        MinPolice = 2,
        Duree = 45,
        RechargeMagasin = 240,
        Butin = { 1500, 3500 },
    },
    -- Bientôt : bijouterie (1 par jour, préparation), banque (1 par semaine, préparation)
}

-- Distance maximum (mètres) : si le braqueur s'éloigne avant la fin, le braquage échoue
Config.RayonMax = 12.0

-- Objet donné en butin (argent sale). S'il n'existe pas, le joueur reçoit du liquide.
Config.Paiement = 'black_money'

Config.Police = { types = { 'leo' }, noms = { 'police', 'sheriff' } }

Config.ModeleCommercant = 'mp_m_shopkeep_01'

-- Commerçants (position derrière le comptoir). Positions reprises des configs de magasins
-- les plus utilisées par la communauté : à vérifier en jeu, et à corriger avec /braquage_pos.
Config.Magasins = {
    { Nom = '24/7 d\'Innocence Boulevard', Type = 'superette', Coords = vector4(24.47, -1346.62, 29.5, 271.66) },
    { Nom = '24/7 de Banham Canyon', Type = 'superette', Coords = vector4(-3039.54, 584.38, 7.91, 17.27) },
    { Nom = '24/7 de Chumash', Type = 'superette', Coords = vector4(-3242.97, 1000.01, 12.83, 357.57) },
    { Nom = '24/7 de la route de Paleto', Type = 'superette', Coords = vector4(1728.07, 6415.63, 35.04, 242.95) },
    { Nom = '24/7 de Sandy Shores', Type = 'superette', Coords = vector4(1959.82, 3740.48, 32.34, 301.57) },
    { Nom = '24/7 d\'Harmony', Type = 'superette', Coords = vector4(549.13, 2670.85, 42.16, 99.39) },
    { Nom = '24/7 de la Senora Freeway', Type = 'superette', Coords = vector4(2677.47, 3279.76, 55.24, 335.08) },
    { Nom = '24/7 de la Palomino Freeway', Type = 'superette', Coords = vector4(2556.66, 380.84, 108.62, 356.67) },
    { Nom = '24/7 de Clinton Avenue', Type = 'superette', Coords = vector4(372.66, 326.98, 103.57, 253.73) },
    { Nom = 'LTD de Grove Street', Type = 'superette', Coords = vector4(-47.02, -1758.23, 29.42, 45.05) },
    { Nom = 'LTD de Little Seoul', Type = 'superette', Coords = vector4(-706.06, -913.97, 19.22, 88.04) },
    { Nom = 'LTD de Richman Glen', Type = 'superette', Coords = vector4(-1820.02, 794.03, 138.09, 135.45) },
    { Nom = 'LTD de Mirror Park', Type = 'superette', Coords = vector4(1164.71, -322.94, 69.21, 101.72) },
    { Nom = 'LTD de Grapeseed', Type = 'superette', Coords = vector4(1697.87, 4922.96, 42.06, 324.71) },
    { Nom = 'Rob\'s Liquor de Vespucci', Type = 'superette', Coords = vector4(-1221.58, -908.15, 12.33, 35.49) },
    { Nom = 'Rob\'s Liquor de Morningwood', Type = 'superette', Coords = vector4(-1486.59, -377.68, 40.16, 139.51) },
    { Nom = 'Rob\'s Liquor de la Great Ocean Highway', Type = 'superette', Coords = vector4(-2966.39, 391.42, 15.04, 87.48) },
    { Nom = 'Rob\'s Liquor de la Route 68', Type = 'superette', Coords = vector4(1165.17, 2710.88, 38.16, 179.43) },
    { Nom = 'Rob\'s Liquor d\'El Rancho', Type = 'superette', Coords = vector4(1134.2, -982.91, 46.42, 277.24) },
}
