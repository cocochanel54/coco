Config = {}

Config.Police = { types = { 'leo' }, noms = { 'police', 'sheriff' } }

---------------------------------------------------------------------------
-- Les labos cachés. Ils utilisent les intérieurs secrets de GTA (mise à jour Bikers),
-- chargés par la ressource bob74_ipl.
--   Entree    : la porte discrète en ville. POSITIONS D'EXEMPLE : mets-les où tu veux
--               (place-toi et tape /labo_pos), dans une ruelle, un garage, un égout…
--   Interieur : où on arrive dans le labo (et où est la sortie)
--   Cle       : objet nécessaire pour entrer (la police en service entre toujours : perquisition)
--   Groupe    : à la place de la clé, seuls les membres de ce gang / métier entrent
--   Poste     : la table de synthèse (labos de type « synthese »)
---------------------------------------------------------------------------
Config.Labos = {
    {
        Nom = 'le labo de synthèse',
        Type = 'synthese',
        Entree = vector4(1849.0, 3683.5, 34.27, 210.0), -- exemple à déplacer
        Interieur = vector4(997.24, -3200.90, -38.99, 270.0),
        Poste = vector3(1005.80, -3200.40, -38.52),
        Cle = 'cle_labo',
    },
    {
        Nom = 'la ferme de cannabis',
        Type = 'cannabis',
        Entree = vector4(-240.0, 6320.0, 31.45, 45.0), -- exemple à déplacer
        Interieur = vector4(1066.30, -3183.40, -39.16, 90.0),
        Cle = 'cle_ferme',
    },
    {
        Nom = 'l\'atelier d\'armes',
        Type = 'atelier',                               -- l'établi est géré par vox_armes
        Entree = vector4(1160.0, -330.0, 69.0, 0.0),    -- exemple à déplacer
        Interieur = vector4(1165.00, -3196.60, -39.01, 90.0),
        Cle = 'cle_atelier',
    },
    {
        Nom = 'la blanchisserie',
        Type = 'blanchiment',                           -- la machine est gérée par vox_economie
        Entree = vector4(1137.0, -980.0, 46.4, 0.0),    -- exemple à déplacer (devant la société écran du groupe)
        Interieur = vector4(1121.90, -3195.34, -40.40, 0.0),
        Groupe = 'cartel',                              -- même groupe que dans vox_economie
    },
}

---------------------------------------------------------------------------
-- Synthèse : produits et étapes INVENTÉS (pas de vraie recette)
---------------------------------------------------------------------------
Config.Synthese = {
    Ingredients = {
        { Objet = 'base_chimique', Label = 'Base chimique', Quantite = 2 },
        { Objet = 'reactif', Label = 'Réactif', Quantite = 1 },
    },
    Produit = 'cristal',
    QuantiteMax = 10,          -- avec une qualité de 100 %
    Refroidissement = 30,      -- secondes d'attente obligatoire
    -- Mini-jeux (difficulté) de chaque étape
    Melange = { 'easy', 'easy' },
    Chauffe = { 'medium', 'medium', 'hard' },
    PerteParErreur = 20,       -- % de qualité perdue par erreur
    ChanceFumees = 35,         -- % de chance de fumées toxiques à chaque erreur de chauffe
    ChanceExplosion = 10,      -- % de chance d'explosion à chaque erreur de chauffe
    RechargeApresExplosion = 30, -- minutes avant de pouvoir recuisiner dans ce labo
    ChanceOdeur = 25,          -- % de chance que l'odeur alerte la police (près de l'entrée)
    DureeMax = 10,             -- minutes maximum pour finir une cuisson
}
