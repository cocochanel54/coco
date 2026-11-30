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

---------------------------------------------------------------------------
-- Gros braquages : il faut tout préparer
--   Reperage  : objet acheté à l'indic, utilisé pour lancer le braquage
--   Piratage  : carte d'accès (volée) + mini-jeu. Raté = carte grillée
--   Porte     : thermite sur la porte du coffre, puis attente (banque)
--   Outil     : objet à avoir sur soi pour piller (perceuse pour les casiers)
--   Equipe    : braqueurs présents sur place au lancement (policiers non comptés)
--   Butins    : nombre de vitrines / casiers à vider, chacun rapporte ArgentButin
--   DureeMax  : minutes avant que le braquage se termine tout seul
---------------------------------------------------------------------------
Config.GrosBraquages = {
    bijouterie = {
        Label = 'la bijouterie',
        Limite = 1,
        Periode = 24,      -- 1 par jour
        MinPolice = 4,
        Equipe = 3,
        Reperage = 'infos_bijouterie',
        Piratage = { Objet = 'carte_acces', Difficulte = { 'easy', 'medium', 'medium', 'hard' } },
        Butins = 12,
        DureeButin = 6,
        ArgentButin = { 1500, 3000 },
        TexteButin = 'Casser une vitrine',
        AnimButin = { dict = 'missheist_jewel', clip = 'smash_case' },
        DureeMax = 12,
        Lieux = {
            { Nom = 'la bijouterie Vangelico de Rockford Hills', Centre = vector3(-622.0, -231.0, 38.06), Rayon = 10.0 },
        },
    },

    banque = {
        Label = 'une banque',
        Limite = 1,
        Periode = 168,     -- 1 par semaine (toutes les banques Fleeca ensemble)
        MinPolice = 5,
        Equipe = 4,
        Reperage = 'infos_banque',
        Piratage = { Objet = 'carte_acces', Difficulte = { 'medium', 'medium', 'hard', 'hard' } },
        Porte = { Objet = 'thermite', Delai = 30, Modele = 'v_ilev_gb_vauldr' },
        Outil = 'perceuse',
        Butins = 6,
        DureeButin = 15,
        ArgentButin = { 8000, 14000 },
        TexteButin = 'Percer un casier',
        AnimButin = { dict = 'anim@heists@fleeca_bank@drilling', clip = 'drill_straight_idle' },
        DureeMax = 15,
        -- Centre = le boîtier à côté de la porte du coffre (positions reprises des configs communautaires, à vérifier)
        Lieux = {
            { Nom = 'la Fleeca de Legion Square', Centre = vector3(146.92, -1046.11, 29.36), Rayon = 8.0 },
            { Nom = 'la Fleeca de Hawick Avenue', Centre = vector3(311.15, -284.49, 54.16), Rayon = 8.0 },
            { Nom = 'la Fleeca de Burton', Centre = vector3(-353.82, -55.37, 49.03), Rayon = 8.0 },
            { Nom = 'la Fleeca de Rockford Hills', Centre = vector3(-1210.77, -336.57, 37.78), Rayon = 8.0 },
            { Nom = 'la Fleeca de la Great Ocean Highway', Centre = vector3(-2956.55, 481.74, 15.69), Rayon = 8.0 },
            { Nom = 'la Fleeca de la Route 68', Centre = vector3(1176.86, 2711.91, 38.09), Rayon = 8.0 },
        },
    },
}

-- Descente au commissariat : libérer les gardés à vue, récupérer une partie des saisies
--   TableButin : ce qu'on trouve dans la salle des saisies (au lieu de l'argent)
--   Cellules   : où forcer les cellules de garde à vue
--   PrevenirStaff : le staff est prévenu pour surveiller que ça reste RP
Config.GrosBraquages.commissariat = {
    Label = 'le commissariat',
    Limite = 1,
    Periode = 720,     -- 1 par mois (30 jours)
    MinPolice = 6,
    Equipe = 4,
    Reperage = 'plan_commissariat',
    Piratage = { Objet = 'carte_acces', Difficulte = { 'medium', 'hard', 'hard', 'hard' } },
    Butins = 3,        -- dans la limite du raisonnable
    DureeButin = 12,
    TableButin = {
        { poids = 3, objet = 'cannabis', quantite = { 5, 10 } },
        { poids = 2, objet = 'cristal', quantite = { 2, 5 } },
        { poids = 2, objet = 'WEAPON_PISTOL', quantite = 1 },
        { poids = 3, objet = 'black_money', quantite = { 3000, 6000 } },
    },
    TexteButin = 'Fouiller la salle des saisies',
    AnimButin = { dict = 'mini@repair', clip = 'fixing_a_ped' },
    Cellules = vector3(459.53, -998.01, 24.91),
    DureeCellules = 20,
    PrevenirStaff = true,
    DureeMax = 10,
    Lieux = {
        -- Centre = la salle des saisies (à vérifier en jeu, à corriger avec /braquage_pos)
        { Nom = 'le commissariat de Mission Row', Centre = vector3(452.0, -984.0, 30.69), Rayon = 30.0 },
    },
}

---------------------------------------------------------------------------
-- L'indic : on le contacte avec un téléphone jetable (objet à utiliser).
-- Il vend le repérage et le matériel, contre de l'argent sale.
-- La carte d'accès, elle, ne s'achète pas : il faut la trouver (colis mystère…).
---------------------------------------------------------------------------
Config.Indic = {
    Telephone = 'telephone_jetable',
    Paiement = 'black_money',
    Articles = {
        { Objet = 'infos_bijouterie', Activite = 'bijouterie', Label = 'Repérage de la bijouterie', Prix = 8000, Icone = 'gem' },
        { Objet = 'infos_banque', Activite = 'banque', Label = 'Repérage d\'une banque Fleeca', Prix = 20000, Icone = 'building-columns' },
        { Objet = 'thermite', Label = 'Thermite', Prix = 6000, Icone = 'fire' },
        { Objet = 'perceuse', Label = 'Perceuse industrielle', Prix = 10000, Icone = 'screwdriver-wrench' },
        -- Labos cachés (vox_labos)
        { Objet = 'cle_labo', Activite = 'labo', Label = 'Adresse et clé du labo de synthèse', Prix = 15000, Icone = 'flask' },
        { Objet = 'cle_ferme', Label = 'Adresse et clé de la ferme cachée', Prix = 10000, Icone = 'cannabis' },
        { Objet = 'base_chimique', Label = 'Base chimique', Prix = 800, Icone = 'vial' },
        { Objet = 'reactif', Label = 'Réactif', Prix = 1200, Icone = 'vials' },
        -- Trafic d'armes (vox_armes) et descente au commissariat
        { Objet = 'cle_atelier', Activite = 'armes', Label = 'Adresse et clé de l\'atelier d\'armes', Prix = 20000, Icone = 'screwdriver-wrench' },
        { Objet = 'plan_commissariat', Activite = 'commissariat', Label = 'Plan du commissariat et horaires des patrouilles', Prix = 30000, Icone = 'map' },
    },
}
